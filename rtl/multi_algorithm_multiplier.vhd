----------------------------------------------------------------------------------
-- Multi-Algorithm IEEE 754 Floating Point Multiplier
-- Multiplies two IEEE 754 32-bit floats using IEEE 754 standards
-- Result is 64-bit IEEE 754 double precision
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity multi_algorithm_multiplier is
    Generic (
        WIDTH : integer := 32;
        CLK_HZ : integer := 100000000
    );
    Port (
        clk         : in  STD_LOGIC;
        reset       : in  STD_LOGIC;
        sw          : in  STD_LOGIC_VECTOR(5 downto 0);  -- Algorithm selection switches [3:0] used
        start       : in  STD_LOGIC;
        operand_a   : in  STD_LOGIC_VECTOR(WIDTH-1 downto 0);  -- IEEE 754 32-bit float
        operand_b   : in  STD_LOGIC_VECTOR(WIDTH-1 downto 0);  -- IEEE 754 32-bit float
        result      : out STD_LOGIC_VECTOR(63 downto 0);  -- IEEE 754 64-bit result
        done        : out STD_LOGIC;
        error       : out STD_LOGIC;  -- Asserted when multiple switches are ON
        algo_sel    : out STD_LOGIC_VECTOR(2 downto 0)  -- Current algorithm selection
    );
end multi_algorithm_multiplier;

architecture Behavioral of multi_algorithm_multiplier is
    -- Algorithm IDs
    constant ALGO_IEEE754    : STD_LOGIC_VECTOR(2 downto 0) := "000";
    constant ALGO_NONE       : STD_LOGIC_VECTOR(2 downto 0) := "111";

    -- Result from IEEE 754 multiplier
    signal result_ieee754   : STD_LOGIC_VECTOR(63 downto 0);
    signal done_ieee754     : STD_LOGIC;
    signal start_ieee754    : STD_LOGIC;

    signal current_algo : STD_LOGIC_VECTOR(2 downto 0);
    signal switch_count : integer range 0 to 4;
    signal error_reg    : STD_LOGIC;

    function count_ones(slv : STD_LOGIC_VECTOR) return integer is
        variable count : integer := 0;
    begin
        for i in 0 to 3 loop  -- Only count first 4 bits
            if slv(i) = '1' then
                count := count + 1;
            end if;
        end loop;
        return count;
    end function;

    function get_selected_algo(switches : STD_LOGIC_VECTOR(3 downto 0)) return STD_LOGIC_VECTOR is
    begin
        -- All switches select IEEE 754 multiplier
        if switches(0) = '1' or switches(1) = '1' or switches(2) = '1' or switches(3) = '1' then
            return ALGO_IEEE754;
        else
            return ALGO_NONE;
        end if;
    end function;

begin
    algo_sel <= current_algo;
    error <= error_reg;

    -- Switch validation and algorithm selection
    process(clk, reset)
    begin
        if reset = '1' then
            current_algo <= ALGO_NONE;
            error_reg <= '0';
            start_ieee754 <= '0';
        elsif rising_edge(clk) then
            switch_count <= count_ones(sw(3 downto 0));

            -- Check for no switches ON (error condition)
            if count_ones(sw(3 downto 0)) = 0 then
                error_reg <= '1';
                current_algo <= ALGO_NONE;
                start_ieee754 <= '0';
            else
                error_reg <= '0';
                current_algo <= ALGO_IEEE754;
                -- Always route start to IEEE 754 multiplier when any switch is ON
                start_ieee754 <= start;
            end if;
        end if;
    end process;

    -- Output multiplexer (only IEEE 754 output)
    process(current_algo, result_ieee754, done_ieee754)
    begin
        case current_algo is
            when ALGO_IEEE754 =>
                result <= result_ieee754;
                done <= done_ieee754;
            when others =>
                result <= (others => '0');
                done <= '0';
        end case;
    end process;

    -- Instantiate IEEE 754 Floating Point Multiplier
    IEEE754_INST : entity work.ieee754_multiplier
        port map (
            clk => clk, reset => reset, start => start_ieee754,
            a => operand_a, b => operand_b,
            product => result_ieee754, done => done_ieee754
        );

end Behavioral;
