----------------------------------------------------------------------------------
-- Button Debouncer Module
-- Debounces mechanical button presses
-- Provides clean single-pulse output
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity debouncer is
    Generic (
        DEBOUNCE_TIME : integer := 10000000  -- 100ms at 100MHz
    );
    Port (
        clk         : in  STD_LOGIC;
        reset       : in  STD_LOGIC;
        button_in   : in  STD_LOGIC;
        button_out  : out STD_LOGIC
    );
end debouncer;

architecture Behavioral of debouncer is
    signal counter : integer range 0 to DEBOUNCE_TIME := 0;
    signal button_sync : STD_LOGIC_VECTOR(1 downto 0) := "00";
    signal button_state : STD_LOGIC := '0';
    signal button_prev : STD_LOGIC := '0';
    
begin
    
    process(clk, reset)
    begin
        if reset = '1' then
            counter <= 0;
            button_sync <= "00";
            button_state <= '0';
            button_prev <= '0';
            button_out <= '0';
            
        elsif rising_edge(clk) then
            -- Synchronize input to prevent metastability
            button_sync <= button_sync(0) & button_in;
            
            -- Debounce logic
            if button_sync(1) /= button_state then
                counter <= counter + 1;
                if counter >= DEBOUNCE_TIME then
                    button_state <= button_sync(1);
                    counter <= 0;
                end if;
            else
                counter <= 0;
            end if;
            
            -- Generate single pulse on rising edge
            button_prev <= button_state;
            if button_state = '1' and button_prev = '0' then
                button_out <= '1';
            else
                button_out <= '0';
            end if;
            
        end if;
    end process;
    
end Behavioral;
