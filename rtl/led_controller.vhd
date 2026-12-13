----------------------------------------------------------------------------------
-- LED Controller Module
-- Controls LED blinking patterns:
-- - Data received: 3 blinks
-- - Operations done: 4 blinks
-- - Data transmitted: 3 blinks
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity led_controller is
    Generic (
        BLINK_PERIOD : integer := 50000000;  -- 0.5 seconds at 100MHz
        BLINK_ON_TIME : integer := 25000000  -- 0.25 seconds ON
    );
    Port (
        clk             : in  STD_LOGIC;
        reset           : in  STD_LOGIC;
        trigger_rx      : in  STD_LOGIC;  -- Data received trigger (3 blinks)
        trigger_done    : in  STD_LOGIC;  -- Operations done trigger (4 blinks)
        trigger_tx      : in  STD_LOGIC;  -- Data transmitted trigger (3 blinks)
        led_rx          : out STD_LOGIC;  -- LED for RX
        led_done        : out STD_LOGIC;  -- LED for operations done
        led_tx          : out STD_LOGIC   -- LED for TX
    );
end led_controller;

architecture Behavioral of led_controller is
    -- Counter for timing
    signal timer_count : integer range 0 to BLINK_PERIOD := 0;
    
    -- Blink counters for each LED
    signal rx_blink_count : integer range 0 to 3 := 0;
    signal done_blink_count : integer range 0 to 4 := 0;
    signal tx_blink_count : integer range 0 to 3 := 0;
    
    -- States for each LED
    signal rx_active : STD_LOGIC := '0';
    signal done_active : STD_LOGIC := '0';
    signal tx_active : STD_LOGIC := '0';
    
    signal led_rx_reg : STD_LOGIC := '0';
    signal led_done_reg : STD_LOGIC := '0';
    signal led_tx_reg : STD_LOGIC := '0';
    
begin
    
    led_rx <= led_rx_reg;
    led_done <= led_done_reg;
    led_tx <= led_tx_reg;
    
    process(clk, reset)
    begin
        if reset = '1' then
            timer_count <= 0;
            rx_blink_count <= 0;
            done_blink_count <= 0;
            tx_blink_count <= 0;
            rx_active <= '0';
            done_active <= '0';
            tx_active <= '0';
            led_rx_reg <= '0';
            led_done_reg <= '0';
            led_tx_reg <= '0';
            
        elsif rising_edge(clk) then
            -- Check for triggers
            if trigger_rx = '1' and rx_active = '0' then
                rx_active <= '1';
                rx_blink_count <= 0;
                timer_count <= 0;
            end if;
            
            if trigger_done = '1' and done_active = '0' then
                done_active <= '1';
                done_blink_count <= 0;
                timer_count <= 0;
            end if;
            
            if trigger_tx = '1' and tx_active = '0' then
                tx_active <= '1';
                tx_blink_count <= 0;
                timer_count <= 0;
            end if;
            
            -- Timer for blinking
            if timer_count < BLINK_PERIOD - 1 then
                timer_count <= timer_count + 1;
            else
                timer_count <= 0;
            end if;
            
            -- RX LED blinking (3 blinks)
            if rx_active = '1' then
                if timer_count < BLINK_ON_TIME then
                    led_rx_reg <= '1';
                else
                    led_rx_reg <= '0';
                end if;
                
                if timer_count = BLINK_PERIOD - 1 then
                    rx_blink_count <= rx_blink_count + 1;
                    if rx_blink_count = 2 then  -- After 3 blinks (0,1,2)
                        rx_active <= '0';
                        rx_blink_count <= 0;
                        led_rx_reg <= '0';
                    end if;
                end if;
            else
                led_rx_reg <= '0';
            end if;
            
            -- DONE LED blinking (4 blinks)
            if done_active = '1' then
                if timer_count < BLINK_ON_TIME then
                    led_done_reg <= '1';
                else
                    led_done_reg <= '0';
                end if;
                
                if timer_count = BLINK_PERIOD - 1 then
                    done_blink_count <= done_blink_count + 1;
                    if done_blink_count = 3 then  -- After 4 blinks (0,1,2,3)
                        done_active <= '0';
                        done_blink_count <= 0;
                        led_done_reg <= '0';
                    end if;
                end if;
            else
                led_done_reg <= '0';
            end if;
            
            -- TX LED blinking (3 blinks)
            if tx_active = '1' then
                if timer_count < BLINK_ON_TIME then
                    led_tx_reg <= '1';
                else
                    led_tx_reg <= '0';
                end if;
                
                if timer_count = BLINK_PERIOD - 1 then
                    tx_blink_count <= tx_blink_count + 1;
                    if tx_blink_count = 2 then  -- After 3 blinks (0,1,2)
                        tx_active <= '0';
                        tx_blink_count <= 0;
                        led_tx_reg <= '0';
                    end if;
                end if;
            else
                led_tx_reg <= '0';
            end if;
            
        end if;
    end process;
    
end Behavioral;
