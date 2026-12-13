----------------------------------------------------------------------------------
-- UART Receiver Module
-- Baud Rate: 9600
-- Data Bits: 8
-- Stop Bits: 1
-- Parity: None
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity uart_rx is
    Generic (
        CLKS_PER_BIT : integer := 10417  -- 100MHz / 9600 baud
    );
    Port (
        clk         : in  STD_LOGIC;
        reset       : in  STD_LOGIC;
        rx_serial   : in  STD_LOGIC;
        rx_data     : out STD_LOGIC_VECTOR(7 downto 0);
        rx_done     : out STD_LOGIC
    );
end uart_rx;

architecture Behavioral of uart_rx is
    type state_type is (IDLE, START_BIT, DATA_BITS, STOP_BIT, CLEANUP);
    signal state : state_type := IDLE;
    
    signal clk_count : integer range 0 to CLKS_PER_BIT-1 := 0;
    signal bit_index : integer range 0 to 7 := 0;
    signal rx_data_reg : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal rx_done_reg : STD_LOGIC := '0';
    
begin
    
    rx_data <= rx_data_reg;
    rx_done <= rx_done_reg;
    
    process(clk, reset)
    begin
        if reset = '1' then
            state <= IDLE;
            clk_count <= 0;
            bit_index <= 0;
            rx_data_reg <= (others => '0');
            rx_done_reg <= '0';
            
        elsif rising_edge(clk) then
            rx_done_reg <= '0';
            
            case state is
                when IDLE =>
                    clk_count <= 0;
                    bit_index <= 0;
                    
                    if rx_serial = '0' then  -- Start bit detected
                        state <= START_BIT;
                    end if;
                
                when START_BIT =>
                    if clk_count = (CLKS_PER_BIT-1)/2 then
                        if rx_serial = '0' then
                            clk_count <= 0;
                            state <= DATA_BITS;
                        else
                            state <= IDLE;
                        end if;
                    else
                        clk_count <= clk_count + 1;
                    end if;
                
                when DATA_BITS =>
                    if clk_count < CLKS_PER_BIT-1 then
                        clk_count <= clk_count + 1;
                    else
                        clk_count <= 0;
                        rx_data_reg(bit_index) <= rx_serial;
                        
                        if bit_index < 7 then
                            bit_index <= bit_index + 1;
                        else
                            bit_index <= 0;
                            state <= STOP_BIT;
                        end if;
                    end if;
                
                when STOP_BIT =>
                    if clk_count < CLKS_PER_BIT-1 then
                        clk_count <= clk_count + 1;
                    else
                        clk_count <= 0;
                        rx_done_reg <= '1';
                        state <= CLEANUP;
                    end if;
                
                when CLEANUP =>
                    state <= IDLE;
                
            end case;
        end if;
    end process;
    
end Behavioral;
