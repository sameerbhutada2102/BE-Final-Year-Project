----------------------------------------------------------------------------------
-- Nikhilam Sutra Multiplier (Vedic Algorithm)
-- Ancient Vedic Sutra: "By the Complement"
-- 24x24 pipelined implementation adapted to project interface
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity nikhilam_sutra_multiplier is
    Generic (
        WIDTH : integer := 32
    );
    Port (
        clk     : in  STD_LOGIC;
        reset   : in  STD_LOGIC;
        start   : in  STD_LOGIC;
        a       : in  STD_LOGIC_VECTOR(WIDTH-1 downto 0);
        b       : in  STD_LOGIC_VECTOR(WIDTH-1 downto 0);
        product : out STD_LOGIC_VECTOR(2*WIDTH-1 downto 0);
        done    : out STD_LOGIC
    );
end nikhilam_sutra_multiplier;

architecture Behavioral of nikhilam_sutra_multiplier is
    -- Base is 2^24 for the Nikhilam core
    constant BASE : unsigned(24 downto 0) := "1" & x"000000";

    -- Stage 1: Deficits
    signal x_reg, y_reg : unsigned(24 downto 0) := (others => '0');

    -- Stage 2: Multiply deficits and base-sum
    signal xy_prod : unsigned(49 downto 0) := (others => '0');
    signal base_minus_sum : unsigned(24 downto 0) := (others => '0');

    -- Stage 3: Final assembly
    signal final_P : unsigned(49 downto 0) := (others => '0');

    -- Valid pipeline for done pulse
    signal valid_s1, valid_s2, valid_s3 : STD_LOGIC := '0';
    signal done_reg : STD_LOGIC := '0';
    signal prod_reg : STD_LOGIC_VECTOR(2*WIDTH-1 downto 0) := (others => '0');

begin
    done <= done_reg;
    product <= prod_reg;

    assert WIDTH >= 24
        report "nikhilam_sutra_multiplier requires WIDTH >= 24"
        severity FAILURE;

    process(clk, reset)
    begin
        if reset = '1' then
            x_reg <= (others => '0');
            y_reg <= (others => '0');
            xy_prod <= (others => '0');
            base_minus_sum <= (others => '0');
            final_P <= (others => '0');
            valid_s1 <= '0';
            valid_s2 <= '0';
            valid_s3 <= '0';
            done_reg <= '0';
            prod_reg <= (others => '0');
        elsif rising_edge(clk) then
            -- Stage 1: Calculate Deficits (x = BASE - A, y = BASE - B)
            if start = '1' then
                x_reg <= BASE - resize(unsigned(a(23 downto 0)), 25);
                y_reg <= BASE - resize(unsigned(b(23 downto 0)), 25);
                valid_s1 <= '1';
            else
                valid_s1 <= '0';
            end if;

            -- Stage 2: Multiply deficits and compute base-minus-sum
            xy_prod <= x_reg * y_reg;
            base_minus_sum <= BASE - (x_reg + y_reg);
            valid_s2 <= valid_s1;

            -- Stage 3: Final assembly
            -- Result = (BASE - (x+y)) * BASE + (x*y)
            -- Shifting by 24 bits is equivalent to * BASE in this context
            final_P <= (resize(base_minus_sum, 50) sll 24) + xy_prod;
            valid_s3 <= valid_s2;

            -- Output mapping
            prod_reg <= (others => '0');
            prod_reg(47 downto 0) <= std_logic_vector(final_P(47 downto 0));

            -- done is a one-cycle pulse when output is valid
            done_reg <= valid_s3;
        end if;
    end process;

end Behavioral;
