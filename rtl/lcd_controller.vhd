----------------------------------------------------------------------------------
-- LCD Controller for Pmod CLP (Legacy) 16x2 LCD (HD44780 compatible)
-- Writes two 16-character lines in 8-bit mode, write-only (RW tied low)
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd_controller is
    Generic (
        CLK_HZ : integer := 100000000
    );
    Port (
        clk       : in  STD_LOGIC;
        reset     : in  STD_LOGIC;
        line1     : in  STD_LOGIC_VECTOR(127 downto 0); -- 16 chars, [127:120] is char0
        line2     : in  STD_LOGIC_VECTOR(127 downto 0); -- 16 chars, [127:120] is char0
        update    : in  STD_LOGIC;
        lcd_rs    : out STD_LOGIC;
        lcd_rw    : out STD_LOGIC;
        lcd_e     : out STD_LOGIC;
        lcd_data  : out STD_LOGIC_VECTOR(7 downto 0)
    );
end lcd_controller;

architecture Behavioral of lcd_controller is
    constant US_TICKS : integer := CLK_HZ / 1000000;

    type state_type is (
        INIT_WAIT,
        OP_FUNC_SET,
        OP_DISP_ON,
        OP_CLEAR,
        OP_ENTRY,
        OP_SET_LINE1,
        OP_WRITE_LINE1,
        OP_SET_LINE2,
        OP_WRITE_LINE2,
        PULSE_HIGH,
        PULSE_LOW,
        WAIT_EXEC,
        IDLE
    );

    signal state : state_type := INIT_WAIT;
    signal return_state : state_type := INIT_WAIT;

    signal us_count : integer range 0 to US_TICKS - 1 := 0;
    signal us_tick  : STD_LOGIC := '0';

    signal delay_count : integer := 0;
    signal exec_delay_us : integer := 40;

    signal cmd_data : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal cmd_rs   : STD_LOGIC := '0';

    signal lcd_rs_reg   : STD_LOGIC := '0';
    signal lcd_e_reg    : STD_LOGIC := '0';
    signal lcd_data_reg : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');

    signal char_index : integer range 0 to 15 := 0;
    signal update_pending : STD_LOGIC := '0';

    function get_char(line : STD_LOGIC_VECTOR(127 downto 0); index : integer)
        return STD_LOGIC_VECTOR is
        variable hi : integer;
        variable res : STD_LOGIC_VECTOR(7 downto 0);
    begin
        hi := 127 - (index * 8);
        res := line(hi downto hi - 7);
        return res;
    end function;

begin
    lcd_rs <= lcd_rs_reg;
    lcd_rw <= '0';
    lcd_e <= lcd_e_reg;
    lcd_data <= lcd_data_reg;

    -- Microsecond tick generator
    process(clk, reset)
    begin
        if reset = '1' then
            us_count <= 0;
            us_tick <= '0';
        elsif rising_edge(clk) then
            if us_count = US_TICKS - 1 then
                us_count <= 0;
                us_tick <= '1';
            else
                us_count <= us_count + 1;
                us_tick <= '0';
            end if;
        end if;
    end process;

    -- PWM generator process removed (backlight no longer used)

    process(clk, reset)
    begin
        if reset = '1' then
            state <= INIT_WAIT;
            return_state <= INIT_WAIT;
            delay_count <= 0;
            exec_delay_us <= 40;
            cmd_data <= (others => '0');
            cmd_rs <= '0';
            lcd_rs_reg <= '0';
            lcd_e_reg <= '0';
            lcd_data_reg <= (others => '0');
            char_index <= 0;
            update_pending <= '1';
        elsif rising_edge(clk) then
            if update = '1' then
                update_pending <= '1';
            end if;

            if us_tick = '1' then
                case state is
                    when INIT_WAIT =>
                        lcd_e_reg <= '0';
                        if delay_count >= 40000 then
                            delay_count <= 0;
                            state <= OP_FUNC_SET;
                        else
                            delay_count <= delay_count + 1;
                        end if;

                    when OP_FUNC_SET =>
                        cmd_rs <= '0';
                        cmd_data <= x"38"; -- 8-bit, 2-line, 5x8
                        exec_delay_us <= 40;
                        return_state <= OP_DISP_ON;
                        state <= PULSE_HIGH;
                        delay_count <= 0;

                    when OP_DISP_ON =>
                        cmd_rs <= '0';
                        cmd_data <= x"0C"; -- display on, cursor off
                        exec_delay_us <= 40;
                        return_state <= OP_CLEAR;
                        state <= PULSE_HIGH;
                        delay_count <= 0;

                    when OP_CLEAR =>
                        cmd_rs <= '0';
                        cmd_data <= x"01"; -- clear display
                        exec_delay_us <= 1600;
                        return_state <= OP_ENTRY;
                        state <= PULSE_HIGH;
                        delay_count <= 0;

                    when OP_ENTRY =>
                        cmd_rs <= '0';
                        cmd_data <= x"06"; -- entry mode
                        exec_delay_us <= 40;
                        return_state <= IDLE;
                        state <= PULSE_HIGH;
                        delay_count <= 0;

                    when OP_SET_LINE1 =>
                        cmd_rs <= '0';
                        cmd_data <= x"80"; -- line1 address
                        exec_delay_us <= 40;
                        return_state <= OP_WRITE_LINE1;
                        char_index <= 0;
                        state <= PULSE_HIGH;
                        delay_count <= 0;

                    when OP_WRITE_LINE1 =>
                        cmd_rs <= '1';
                        cmd_data <= get_char(line1, char_index);
                        exec_delay_us <= 40;
                        if char_index < 15 then
                            char_index <= char_index + 1;
                            return_state <= OP_WRITE_LINE1;
                        else
                            char_index <= 0;
                            return_state <= OP_SET_LINE2;
                        end if;
                        state <= PULSE_HIGH;
                        delay_count <= 0;

                    when OP_SET_LINE2 =>
                        cmd_rs <= '0';
                        cmd_data <= x"C0"; -- line2 address
                        exec_delay_us <= 40;
                        return_state <= OP_WRITE_LINE2;
                        char_index <= 0;
                        state <= PULSE_HIGH;
                        delay_count <= 0;

                    when OP_WRITE_LINE2 =>
                        cmd_rs <= '1';
                        cmd_data <= get_char(line2, char_index);
                        exec_delay_us <= 40;
                        if char_index < 15 then
                            char_index <= char_index + 1;
                            return_state <= OP_WRITE_LINE2;
                        else
                            return_state <= IDLE;
                        end if;
                        state <= PULSE_HIGH;
                        delay_count <= 0;

                    when PULSE_HIGH =>
                        lcd_rs_reg <= cmd_rs;
                        lcd_data_reg <= cmd_data;
                        lcd_e_reg <= '1';
                        if delay_count >= 1 then
                            delay_count <= 0;
                            state <= PULSE_LOW;
                        else
                            delay_count <= delay_count + 1;
                        end if;

                    when PULSE_LOW =>
                        lcd_e_reg <= '0';
                        if delay_count >= 1 then
                            delay_count <= 0;
                            state <= WAIT_EXEC;
                        else
                            delay_count <= delay_count + 1;
                        end if;

                    when WAIT_EXEC =>
                        if delay_count >= exec_delay_us then
                            delay_count <= 0;
                            state <= return_state;
                        else
                            delay_count <= delay_count + 1;
                        end if;

                    when IDLE =>
                        lcd_e_reg <= '0';
                        if update_pending = '1' then
                            update_pending <= '0';
                            state <= OP_SET_LINE1;
                            delay_count <= 0;
                        end if;
                end case;
            end if;
        end if;
    end process;

end Behavioral;
