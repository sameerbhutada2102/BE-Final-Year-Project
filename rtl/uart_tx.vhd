----------------------------------------------------------------------------------
-- UART Transmitter Module
-- Baud Rate: 9600
-- Data Bits: 8
-- Stop Bits: 1
-- Parity: None
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity uart_tx is
    Generic (
        CLKS_PER_BIT : integer := 10417  -- 100MHz / 9600 baud
    );
    Port (
        clk         : in  STD_LOGIC;
        reset       : in  STD_LOGIC;
        tx_start    : in  STD_LOGIC;
        tx_data     : in  STD_LOGIC_VECTOR(7 downto 0);
        tx_serial   : out STD_LOGIC;
        tx_done     : out STD_LOGIC;
        tx_busy     : out STD_LOGIC
    );
end uart_tx;

architecture Behavioral of uart_tx is
    type state_type is (IDLE, START_BIT, DATA_BITS, STOP_BIT, CLEANUP);
    signal state : state_type := IDLE;
    
    signal clk_count : integer range 0 to CLKS_PER_BIT-1 := 0;
    signal bit_index : integer range 0 to 7 := 0;
    signal tx_data_reg : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal tx_done_reg : STD_LOGIC := '0';
    signal tx_serial_reg : STD_LOGIC := '1';
    
begin
    
    tx_serial <= tx_serial_reg;
    tx_done <= tx_done_reg;
    tx_busy <= '0' when state = IDLE else '1';
    
    process(clk, reset)
    begin
        if reset = '1' then
            state <= IDLE;
            clk_count <= 0;
            bit_index <= 0;
            tx_data_reg <= (others => '0');
            tx_done_reg <= '0';
            tx_serial_reg <= '1';
            
        elsif rising_edge(clk) then
            tx_done_reg <= '0';
            
            case state is
                when IDLE =>
                    tx_serial_reg <= '1';  -- Idle high
                    clk_count <= 0;
                    bit_index <= 0;
                    
                    if tx_start = '1' then
                        tx_data_reg <= tx_data;
                        state <= START_BIT;
                    end if;
                
                when START_BIT =>
                    tx_serial_reg <= '0';  -- Start bit is low
                    
                    if clk_count < CLKS_PER_BIT-1 then
                        clk_count <= clk_count + 1;
                    else
                        clk_count <= 0;
                        state <= DATA_BITS;
                    end if;
                
                when DATA_BITS =>
                    tx_serial_reg <= tx_data_reg(bit_index);
                    
                    if clk_count < CLKS_PER_BIT-1 then
                        clk_count <= clk_count + 1;
                    else
                        clk_count <= 0;
                        
                        if bit_index < 7 then
                            bit_index <= bit_index + 1;
                        else
                            bit_index <= 0;
                            state <= STOP_BIT;
                        end if;
                    end if;
                
                when STOP_BIT =>
                    tx_serial_reg <= '1';  -- Stop bit is high
                    
                    if clk_count < CLKS_PER_BIT-1 then
                        clk_count <= clk_count + 1;
                    else
                        clk_count <= 0;
                        tx_done_reg <= '1';
                        state <= CLEANUP;
                    end if;
                
                when CLEANUP =>
                    state <= IDLE;
                
            end case;
        end if;
    end process;
    
end Behavioral;
