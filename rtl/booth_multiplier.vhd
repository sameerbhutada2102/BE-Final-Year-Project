----------------------------------------------------------------------------------
-- Booth's Multiplication Algorithm
-- Classic Booth recoding for efficient 24x24 multiplication
-- Processes 2 bits per cycle via combined register structure
-- Time Complexity: O(24) clock cycles = 24-bit iterations
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity booth_multiplier is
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
end booth_multiplier;

architecture rtl of booth_multiplier is
    -- Combined register: [Accumulator (24) | Multiplier (24) | Q_prev (1)] = 49 bits
    signal reg   : signed(48 downto 0);
    signal m     : signed(23 downto 0);
    signal count : integer range 0 to 24;
    
    type state_type is (IDLE, CALC, FINISH);
    signal state : state_type;
    signal done_reg : STD_LOGIC := '0';

begin
    done <= done_reg;
    product(47 downto 0) <= std_logic_vector(reg(48 downto 1));
    product(2*WIDTH-1 downto 48) <= (others => '0');

    assert WIDTH >= 24
        report "booth_multiplier requires WIDTH >= 24"
        severity FAILURE;

    process(clk, reset)
        variable temp_acc : signed(23 downto 0);
        variable current_bits : std_logic_vector(1 downto 0);
    begin
        if reset = '1' then
            reg <= (others => '0');
            m <= (others => '0');
            count <= 0;
            done_reg <= '0';
            state <= IDLE;

        elsif rising_edge(clk) then
            case state is
                when IDLE =>
                    done_reg <= '0';
                    if start = '1' then
                        -- Initialize: Acc=0, Q=B(23:0), Q_prev=0
                        reg <= signed(x"000000" & b(23 downto 0) & '0');
                        m <= signed(a(23 downto 0));
                        count <= 24;
                        state <= CALC;
                    end if;

                when CALC =>
                    if count > 0 then
                        current_bits := std_logic_vector(reg(1 downto 0));
                        temp_acc := reg(48 downto 25); -- Current Accumulator part

                        -- Step 1: Add/Subtract based on Booth encoding (Q[0], Q_prev)
                        case current_bits is
                            when "01" => -- Q(0)=0, Q_prev=1 -> Add M
                                temp_acc := temp_acc + m;
                            when "10" => -- Q(0)=1, Q_prev=0 -> Sub M
                                temp_acc := temp_acc - m;
                            when others => 
                                null;  -- 00 or 11: No operation
                        end case;

                        -- Step 2: Arithmetic Shift Right (Combined Acc and Q)
                        reg <= shift_right(temp_acc & reg(24 downto 0), 1);
                        count <= count - 1;
                    else
                        state <= FINISH;
                    end if;

                when FINISH =>
                    done_reg <= '1';
                    state <= IDLE;
            end case;
        end if;
    end process;

end rtl;
