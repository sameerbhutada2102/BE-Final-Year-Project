----------------------------------------------------------------------------------
-- UART Transceiver Top Level Module (FIXED VERSION)
-- Receives two numbers via UART, performs arithmetic operations,
-- and sends results back when button is pressed
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity uart_transceiver is
    Port (
        clk         : in  STD_LOGIC;
        reset       : in  STD_LOGIC;
        rx_serial   : in  STD_LOGIC;
        tx_serial   : out STD_LOGIC;
        send_btn    : in  STD_LOGIC;
        led         : out STD_LOGIC_VECTOR(2 downto 0);
        lcd_data    : out STD_LOGIC_VECTOR(7 downto 0);
        lcd_rs      : out STD_LOGIC;
        lcd_rw      : out STD_LOGIC;
        lcd_e       : out STD_LOGIC;
        sw          : in  STD_LOGIC_VECTOR(3 downto 0)  -- Algorithm selection switches (4 algorithms: Urdhva/Nikhilam/Array/Booth)
    );
end uart_transceiver;

architecture Behavioral of uart_transceiver is
    
    component uart_rx is
        Generic (CLKS_PER_BIT : integer := 10417);
        Port (clk : in STD_LOGIC; reset : in STD_LOGIC; rx_serial : in STD_LOGIC;
              rx_data : out STD_LOGIC_VECTOR(7 downto 0); rx_done : out STD_LOGIC);
    end component;
    
    component uart_tx is
        Generic (CLKS_PER_BIT : integer := 10417);
        Port (clk : in STD_LOGIC; reset : in STD_LOGIC; tx_start : in STD_LOGIC;
              tx_data : in STD_LOGIC_VECTOR(7 downto 0); tx_serial : out STD_LOGIC;
              tx_done : out STD_LOGIC; tx_busy : out STD_LOGIC);
    end component;
    
    component arithmetic_unit is
        Port (clk : in STD_LOGIC; reset : in STD_LOGIC; start : in STD_LOGIC;
              operand_a : in STD_LOGIC_VECTOR(31 downto 0); operand_b : in STD_LOGIC_VECTOR(31 downto 0);
              result_mul : out STD_LOGIC_VECTOR(31 downto 0);
              done : out STD_LOGIC);
    end component;
    
    component combined_multiplier is
        Generic (WIDTH : integer := 32; CLK_HZ : integer := 100000000);
        Port (
            clk         : in  STD_LOGIC;
            reset       : in  STD_LOGIC;
            mode        : in  STD_LOGIC;
            sw          : in  STD_LOGIC_VECTOR(3 downto 0);
            start       : in  STD_LOGIC;
            operand_a   : in  STD_LOGIC_VECTOR(31 downto 0);
            operand_b   : in  STD_LOGIC_VECTOR(31 downto 0);
            result      : out STD_LOGIC_VECTOR(63 downto 0);
            done        : out STD_LOGIC;
            error       : out STD_LOGIC;
            algo_sel    : out STD_LOGIC_VECTOR(2 downto 0)
        );
    end component;
    
    component led_controller is
        Generic (BLINK_PERIOD : integer := 50000000; BLINK_ON_TIME : integer := 25000000);
        Port (clk : in STD_LOGIC; reset : in STD_LOGIC;
              trigger_rx : in STD_LOGIC; trigger_done : in STD_LOGIC; trigger_tx : in STD_LOGIC;
              led_rx : out STD_LOGIC; led_done : out STD_LOGIC; led_tx : out STD_LOGIC);
    end component;
    
    component debouncer is
        Generic (DEBOUNCE_TIME : integer := 10000000);
        Port (clk : in STD_LOGIC; reset : in STD_LOGIC; button_in : in STD_LOGIC; button_out : out STD_LOGIC);
    end component;

    component lcd_controller is
        Generic (CLK_HZ : integer := 100000000);
        Port (
            clk       : in  STD_LOGIC;
            reset     : in  STD_LOGIC;
            line1     : in  STD_LOGIC_VECTOR(127 downto 0);
            line2     : in  STD_LOGIC_VECTOR(127 downto 0);
            update    : in  STD_LOGIC;
            lcd_rs    : out STD_LOGIC;
            lcd_rw    : out STD_LOGIC;
            lcd_e     : out STD_LOGIC;
            lcd_data  : out STD_LOGIC_VECTOR(7 downto 0)
        );
    end component;
    
    -- State machine states (PROPER SEQUENTIAL FLOW)
    type state_type is (IDLE, RX_A0, RX_A1, RX_A2, RX_A3, RX_B0, RX_B1, RX_B2, RX_B3,
                        RX_DATA_DONE, ARITH_COMPUTE, ARITH_WAIT, ERROR_CHECK, BTN_WAIT,
                        TX_B0, TX_B1, TX_B2, TX_B3, TX_B4, TX_B5, TX_B6, TX_B7, TX_WAIT, TX_DATA_DONE,
                        RX_LCD);
    signal state : state_type := IDLE;
    
    signal rx_data : STD_LOGIC_VECTOR(7 downto 0);
    signal rx_done : STD_LOGIC;
    signal rx_done_r1, rx_done_r2 : STD_LOGIC := '0';
    signal rx_edge : STD_LOGIC;
    
    signal tx_data : STD_LOGIC_VECTOR(7 downto 0);
    signal tx_start : STD_LOGIC := '0';
    signal tx_done : STD_LOGIC;
    signal tx_done_r1, tx_done_r2 : STD_LOGIC := '0';
    signal tx_edge : STD_LOGIC;
    signal tx_busy : STD_LOGIC;
    
    signal operand_a : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
    signal operand_b : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
    signal result_mul : STD_LOGIC_VECTOR(31 downto 0);
    signal result_int : STD_LOGIC_VECTOR(63 downto 0);
    signal arith_start : STD_LOGIC := '0';
    signal arith_done : STD_LOGIC;
    signal arith_done_r1, arith_done_r2 : STD_LOGIC := '0';
    signal arith_edge : STD_LOGIC;
    signal mult_error : STD_LOGIC;
    signal selected_algo : STD_LOGIC_VECTOR(2 downto 0);
    
    signal trigger_rx : STD_LOGIC := '0';
    signal trigger_done : STD_LOGIC := '0';
    signal trigger_tx : STD_LOGIC := '0';
    signal btn : STD_LOGIC;

    constant LCD_LINE1_BOOT : STD_LOGIC_VECTOR(127 downto 0) := x"55415254205245414459202020202020";
    constant LCD_LINE2_BOOT : STD_LOGIC_VECTOR(127 downto 0) := x"57414954494E47204441544120202020";

    signal lcd_line1 : STD_LOGIC_VECTOR(127 downto 0) := (others => '0');
    signal lcd_line2 : STD_LOGIC_VECTOR(127 downto 0) := (others => '0');
    signal lcd_update : STD_LOGIC := '0';
    signal lcd_rx_index : integer range 0 to 31 := 0;
    
    -- No extra buffers needed for 4-byte result
    
begin
    
    uart_rx_inst : uart_rx generic map (CLKS_PER_BIT => 10417)
        port map (clk => clk, reset => reset, rx_serial => rx_serial, rx_data => rx_data, rx_done => rx_done);
    
    uart_tx_inst : uart_tx generic map (CLKS_PER_BIT => 10417)
        port map (clk => clk, reset => reset, tx_start => tx_start, tx_data => tx_data,
                  tx_serial => tx_serial, tx_done => tx_done, tx_busy => tx_busy);
    
    -- Combined multiplier (6 integer algorithms only)
    mult_inst : combined_multiplier
        generic map (WIDTH => 32, CLK_HZ => 100000000)
        port map (
            clk => clk, reset => reset,
            mode => '0',  -- Always integer mode (6 algorithms via sw[5:0])
            sw => sw,
            start => arith_start,
            operand_a => operand_a,
            operand_b => operand_b,
            result => result_int,
            done => arith_done,
            error => mult_error,
            algo_sel => selected_algo
        );
    
    led_ctrl_inst : led_controller generic map (BLINK_PERIOD => 50000000, BLINK_ON_TIME => 25000000)
        port map (clk => clk, reset => reset, trigger_rx => trigger_rx,
                  trigger_done => trigger_done, trigger_tx => trigger_tx,
                  led_rx => led(0), led_done => led(1), led_tx => led(2));
    
    debouncer_inst : debouncer generic map (DEBOUNCE_TIME => 10000000)
        port map (clk => clk, reset => reset, button_in => send_btn, button_out => btn);

    lcd_ctrl_inst : lcd_controller generic map (CLK_HZ => 100000000)
        port map (
            clk => clk,
            reset => reset,
            line1 => lcd_line1,
            line2 => lcd_line2,
            update => lcd_update,
            lcd_rs => lcd_rs,
            lcd_rw => lcd_rw,
            lcd_e => lcd_e,
            lcd_data => lcd_data
        );

    -- Synchronize rx_done and tx_done with edge detection
    process(clk, reset)
    begin
        if reset = '1' then
            rx_done_r1 <= '0';
            rx_done_r2 <= '0';
            tx_done_r1 <= '0';
            tx_done_r2 <= '0';
            arith_done_r1 <= '0';
            arith_done_r2 <= '0';
        elsif rising_edge(clk) then
            rx_done_r1 <= rx_done;
            rx_done_r2 <= rx_done_r1;
            tx_done_r1 <= tx_done;
            tx_done_r2 <= tx_done_r1;
            arith_done_r1 <= arith_done;
            arith_done_r2 <= arith_done_r1;
        end if;
    end process;
    
    rx_edge <= rx_done_r1 and not rx_done_r2;
    tx_edge <= tx_done_r1 and not tx_done_r2;
    arith_edge <= arith_done_r1 and not arith_done_r2;
    
    -- MAIN STATE MACHINE WITH PROPER SEQUENTIAL FLOW
    process(clk, reset)
    begin
        if reset = '1' then
            state <= IDLE;
            operand_a <= (others => '0');
            operand_b <= (others => '0');
            tx_start <= '0';
            arith_start <= '0';
            trigger_rx <= '0';
            trigger_done <= '0';
            trigger_tx <= '0';
            lcd_line1 <= LCD_LINE1_BOOT;
            lcd_line2 <= LCD_LINE2_BOOT;
            lcd_update <= '1';
            lcd_rx_index <= 0;
            lcd_update <= '0';
            
        elsif rising_edge(clk) then
            tx_start <= '0';
            arith_start <= '0';
            trigger_rx <= '0';
            trigger_done <= '0';
            trigger_tx <= '0';
            
            case state is
                -- ===== RECEIVE PHASE =====
                when IDLE =>
                    state <= RX_A0;

                when RX_A0 =>
                    if rx_edge = '1' then
                        operand_a(7 downto 0) <= rx_data;  -- LSB first (little-endian)
                        state <= RX_A1;
                    end if;

                when RX_A1 =>
                    if rx_edge = '1' then
                        operand_a(15 downto 8) <= rx_data;
                        state <= RX_A2;
                    end if;

                when RX_A2 =>
                    if rx_edge = '1' then
                        operand_a(23 downto 16) <= rx_data;
                        state <= RX_A3;
                    end if;

                when RX_A3 =>
                    if rx_edge = '1' then
                        operand_a(31 downto 24) <= rx_data;  -- MSB last
                        state <= RX_B0;
                    end if;

                when RX_B0 =>
                    if rx_edge = '1' then
                        operand_b(7 downto 0) <= rx_data;  -- LSB first (little-endian)
                        state <= RX_B1;
                    end if;

                when RX_B1 =>
                    if rx_edge = '1' then
                        operand_b(15 downto 8) <= rx_data;
                        state <= RX_B2;
                    end if;

                when RX_B2 =>
                    if rx_edge = '1' then
                        operand_b(23 downto 16) <= rx_data;
                        state <= RX_B3;
                    end if;

                when RX_B3 =>
                    if rx_edge = '1' then
                        operand_b(31 downto 24) <= rx_data;  -- MSB last
                        state <= RX_DATA_DONE;
                    end if;
                
                -- Both numbers received - trigger LED0 (3 blinks)
                when RX_DATA_DONE =>
                    trigger_rx <= '1';
                    state <= ARITH_COMPUTE;
                
                -- ===== ARITHMETIC PHASE =====
                when ARITH_COMPUTE =>
                    arith_start <= '1';
                    state <= ARITH_WAIT;
                
                when ARITH_WAIT =>
                    if arith_edge = '1' then
                        if mult_error = '1' then
                            state <= ERROR_CHECK;  -- Handle error condition
                        else
                            trigger_done <= '1';  -- Trigger LED1 (4 blinks)
                            state <= BTN_WAIT;
                        end if;
                    end if;
                
                -- ===== ERROR HANDLING =====
                when ERROR_CHECK =>
                    trigger_done <= '1';  -- Signal error via LED
                    state <= BTN_WAIT;  -- Still wait for button to transmit error code
                
                -- ===== BUTTON WAIT PHASE =====
                when BTN_WAIT =>
                    if btn = '1' then
                        state <= TX_B0;
                    end if;
                
                -- ===== TRANSMISSION PHASE (8 BYTES for 64-bit result, little-endian) =====
                when TX_B0 =>
                    if tx_busy = '0' then
                        if mult_error = '1' then
                            tx_data <= x"FF";  -- Error indicator
                        else
                            tx_data <= result_int(7 downto 0);  -- LSB first (little-endian)
                        end if;
                        tx_start <= '1';
                        state <= TX_B1;
                    end if;
                
                when TX_B1 =>
                    if tx_edge = '1' then
                        if mult_error = '1' then
                            tx_data <= x"EE";
                        else
                            tx_data <= result_int(15 downto 8);
                        end if;
                        tx_start <= '1';
                        state <= TX_B2;
                    end if;
                
                when TX_B2 =>
                    if tx_edge = '1' then
                        if mult_error = '1' then
                            tx_data <= x"DD";
                        else
                            tx_data <= result_int(23 downto 16);
                        end if;
                        tx_start <= '1';
                        state <= TX_B3;
                    end if;
                
                when TX_B3 =>
                    if tx_edge = '1' then
                        if mult_error = '1' then
                            tx_data <= x"CC";
                        else
                            tx_data <= result_int(31 downto 24);
                        end if;
                        tx_start <= '1';
                        state <= TX_B4;
                    end if;
                
                when TX_B4 =>
                    if tx_edge = '1' then
                        tx_data <= result_int(39 downto 32);
                        tx_start <= '1';
                        state <= TX_B5;
                    end if;
                
                when TX_B5 =>
                    if tx_edge = '1' then
                        tx_data <= result_int(47 downto 40);
                        tx_start <= '1';
                        state <= TX_B6;
                    end if;
                
                when TX_B6 =>
                    if tx_edge = '1' then
                        tx_data <= result_int(55 downto 48);
                        tx_start <= '1';
                        state <= TX_B7;
                    end if;
                
                when TX_B7 =>
                    if tx_edge = '1' then
                        tx_data <= result_int(63 downto 56);  -- MSB last (little-endian)
                        tx_start <= '1';
                        state <= TX_WAIT;
                    end if;
                
                when TX_WAIT =>
                    if tx_edge = '1' then
                        state <= TX_DATA_DONE;
                    end if;
                
                when TX_DATA_DONE =>
                    trigger_tx <= '1';  -- Trigger LED2 (3 blinks)
                    lcd_rx_index <= 0;
                    state <= RX_LCD;

                -- ===== LCD UPDATE PHASE (32 BYTES ASCII) =====
                when RX_LCD =>
                    if rx_edge = '1' then
                        if lcd_rx_index < 16 then
                            lcd_line1(127 - (lcd_rx_index * 8) downto 120 - (lcd_rx_index * 8)) <= rx_data;
                        else
                            lcd_line2(127 - ((lcd_rx_index - 16) * 8) downto 120 - ((lcd_rx_index - 16) * 8)) <= rx_data;
                        end if;

                        if lcd_rx_index = 31 then
                            lcd_update <= '1';
                            state <= IDLE;
                        else
                            lcd_rx_index <= lcd_rx_index + 1;
                        end if;
                    end if;
                
            end case;
        end if;
    end process;
    
end Behavioral;
