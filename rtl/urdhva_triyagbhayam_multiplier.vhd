----------------------------------------------------------------------------------
-- Urdhva Triyagbhayam Multiplier (Vedic Algorithm)
-- Ancient Vedic Sutra: "Vertically and Crosswise"
-- 24x24 pipelined implementation adapted to project interface
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity urdhva_triyagbhayam_multiplier is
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
end urdhva_triyagbhayam_multiplier;

architecture Behavioral of urdhva_triyagbhayam_multiplier is
    -- Stage 1 products (12x12 each => 24 bits)
    signal p00, p01, p10, p11 : unsigned(23 downto 0) := (others => '0');

    -- Stage 2 registers
    signal mid_sum_reg : unsigned(24 downto 0) := (others => '0');
    signal p00_delayed : unsigned(23 downto 0) := (others => '0');
    signal p11_delayed : unsigned(23 downto 0) := (others => '0');

    -- Stage 3 product register (native 24x24 output)
    signal prod_48_reg : unsigned(47 downto 0) := (others => '0');

    -- Valid pipeline for done pulse
    signal valid_s1, valid_s2, valid_s3 : STD_LOGIC := '0';

    signal done_reg : STD_LOGIC := '0';
    signal prod_reg : STD_LOGIC_VECTOR(2*WIDTH-1 downto 0) := (others => '0');
begin
    done <= done_reg;
    product <= prod_reg;

    -- This core multiplies only the lower 24 bits of a and b.
    assert WIDTH >= 24
        report "urdhva_triyagbhayam_multiplier requires WIDTH >= 24"
        severity FAILURE;

    process(clk, reset)
    begin
        if reset = '1' then
            p00 <= (others => '0');
            p01 <= (others => '0');
            p10 <= (others => '0');
            p11 <= (others => '0');

            mid_sum_reg <= (others => '0');
            p00_delayed <= (others => '0');
            p11_delayed <= (others => '0');

            prod_48_reg <= (others => '0');
            valid_s1 <= '0';
            valid_s2 <= '0';
            valid_s3 <= '0';

            done_reg <= '0';
            prod_reg <= (others => '0');
        elsif rising_edge(clk) then
            -- Stage 1: partial products
            if start = '1' then
                p00 <= unsigned(a(11 downto 0)) * unsigned(b(11 downto 0));
                p01 <= unsigned(a(11 downto 0)) * unsigned(b(23 downto 12));
                p10 <= unsigned(a(23 downto 12)) * unsigned(b(11 downto 0));
                p11 <= unsigned(a(23 downto 12)) * unsigned(b(23 downto 12));
                valid_s1 <= '1';
            else
                valid_s1 <= '0';
            end if;

            -- Stage 2: cross-term add + delay vertical terms
            mid_sum_reg <= resize(p01, 25) + resize(p10, 25);
            p00_delayed <= p00;
            p11_delayed <= p11;
            valid_s2 <= valid_s1;

            -- Stage 3: align and accumulate
            prod_48_reg <=
                resize(p00_delayed, 48) +
                (resize(mid_sum_reg, 48) sll 12) +
                (resize(p11_delayed, 48) sll 24);
            valid_s3 <= valid_s2;

            -- Output mapping to project product width
            prod_reg <= (others => '0');
            prod_reg(47 downto 0) <= std_logic_vector(prod_48_reg);

            -- done is a one-cycle pulse when output is valid
            done_reg <= valid_s3;
        end if;
    end process;

end Behavioral;
