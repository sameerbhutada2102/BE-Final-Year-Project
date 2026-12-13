----------------------------------------------------------------------------------
-- Combined Multiplier - 4 INTEGER ALGORITHMS
-- All operations use integer 32-bit → 64-bit multiplication
-- Algorithm selection via switches [0:3]
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity combined_multiplier is
    Generic (
        WIDTH : integer := 32;
        CLK_HZ : integer := 100000000
    );
    Port (
        clk         : in  STD_LOGIC;
        reset       : in  STD_LOGIC;
        mode        : in  STD_LOGIC;  -- IGNORED: Always integer mode
        sw          : in  STD_LOGIC_VECTOR(3 downto 0);  -- Algorithm selection [0:3]
        start       : in  STD_LOGIC;
        operand_a   : in  STD_LOGIC_VECTOR(WIDTH-1 downto 0);
        operand_b   : in  STD_LOGIC_VECTOR(WIDTH-1 downto 0);
        result      : out STD_LOGIC_VECTOR(2*WIDTH-1 downto 0);
        done        : out STD_LOGIC;
        error       : out STD_LOGIC;  -- Multi-switch error (integer mode only)
        algo_sel    : out STD_LOGIC_VECTOR(2 downto 0)
    );
end combined_multiplier;

architecture Behavioral of combined_multiplier is
    -- Integer multiplier (4 algorithms) component  
    component multi_algorithm_multiplier is
        Generic (WIDTH : integer := 32; CLK_HZ : integer := 100000000);
        Port (
            clk         : in  STD_LOGIC;
            reset       : in  STD_LOGIC;
            sw          : in  STD_LOGIC_VECTOR(5 downto 0);
            start       : in  STD_LOGIC;
            operand_a   : in  STD_LOGIC_VECTOR(WIDTH-1 downto 0);
            operand_b   : in  STD_LOGIC_VECTOR(WIDTH-1 downto 0);
            result      : out STD_LOGIC_VECTOR(2*WIDTH-1 downto 0);
            done        : out STD_LOGIC;
            error       : out STD_LOGIC;
            algo_sel    : out STD_LOGIC_VECTOR(2 downto 0)
        );
    end component;
    
    -- Intermediate signal for padding switches to 6 bits
    signal sw_padded : STD_LOGIC_VECTOR(5 downto 0);

begin
    -- Pad 4-bit switch input to 6 bits (upper 2 bits unused)
    sw_padded <= "00" & sw;
    
    -- Integer multiplier - ALWAYS ACTIVE
    INT_MULT : multi_algorithm_multiplier
        generic map (WIDTH => WIDTH, CLK_HZ => CLK_HZ)
        port map (
            clk => clk,
            reset => reset,
            sw => sw_padded,
            start => start,
            operand_a => operand_a,
            operand_b => operand_b,
            result => result,
            done => done,
            error => error,
            algo_sel => algo_sel
        );

end Behavioral;
