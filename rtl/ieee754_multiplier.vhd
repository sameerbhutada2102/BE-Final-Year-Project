library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ieee754_multiplier is
    Port (
        clk     : in  STD_LOGIC;
        reset   : in  STD_LOGIC;
        start   : in  STD_LOGIC;
        a       : in  STD_LOGIC_VECTOR(31 downto 0);
        b       : in  STD_LOGIC_VECTOR(31 downto 0);
        product : out STD_LOGIC_VECTOR(63 downto 0);
        done    : out STD_LOGIC
    );
end ieee754_multiplier;

architecture Behavioral of ieee754_multiplier is
    type state_type is (IDLE, COMPUTE, DONE_STATE);
    signal state : state_type;
    signal result_reg : STD_LOGIC_VECTOR(63 downto 0);
    signal done_reg : STD_LOGIC;
    
begin
    state_machine : process(clk, reset)
        variable sign_a, sign_b : STD_LOGIC;
        variable exp_a, exp_b : unsigned(8 downto 0);
        variable mant_a, mant_b : STD_LOGIC_VECTOR(23 downto 0);
        variable mant_product : unsigned(47 downto 0);
        variable exp_sum : unsigned(17 downto 0);
        variable exp_adjusted : unsigned(17 downto 0);
        variable exp_result : STD_LOGIC_VECTOR(10 downto 0);
        variable mant_result : STD_LOGIC_VECTOR(51 downto 0);
    begin
        if reset = '1' then
            state <= IDLE;
            result_reg <= (others => '0');
            done_reg <= '0';
        elsif rising_edge(clk) then
            case state is
                when IDLE =>
                    done_reg <= '0';
                    if start = '1' then
                        state <= COMPUTE;
                    end if;
                
                when COMPUTE =>
                    -- Extract sign bits
                    sign_a := a(31);
                    sign_b := b(31);
                    
                    -- Extract mantissa with implicit leading 1
                    mant_a := '1' & a(22 downto 0);
                    mant_b := '1' & b(22 downto 0);
                    
                    -- Extract exponents as 9-bits (prevents truncation)
                    exp_a := '0' & unsigned(a(30 downto 23));
                    exp_b := '0' & unsigned(b(30 downto 23));
                    
                    -- Multiply mantissas (24 * 24 = 48 bits)
                    mant_product := unsigned(mant_a) * unsigned(mant_b);
                    
                    -- Add exponents (18-bit sum to prevent overflow)
                    -- exp_a and exp_b are biased by 127 each, sum has bias 254
                    -- We need to convert to double precision bias 1023
                    -- Adjustment: result = sum - 254 + 1023 = sum + 769
                    exp_sum := resize(exp_a, 18) + resize(exp_b, 18);
                    
                    -- Adjust for IEEE 754 double precision bias
                    -- Add 769 to convert from single bias (127+127=254) to double bias 1023
                    exp_adjusted := exp_sum + 769;
                    
                    -- Normalize mantissa: check if leading 1 is at bit 47 or 46
                    if mant_product(47) = '1' then
                        -- Product >= 2.0: leading 1 at bit 47
                        -- Extract bits [46:0] and increment exponent
                        mant_result := std_logic_vector(mant_product(46 downto 0)) & "00000";
                        exp_adjusted := exp_adjusted + 1;
                        if exp_adjusted >= 2047 then
                            exp_result := "11111111111";
                        elsif exp_adjusted = 0 then
                            exp_result := (others => '0');
                        else
                            exp_result := std_logic_vector(exp_adjusted(10 downto 0));
                        end if;
                    else
                        -- Product < 2.0: leading 1 at bit 46 (already normalized)
                        -- Extract bits [45:0] and keep exponent as-is
                        mant_result := std_logic_vector(mant_product(45 downto 0)) & "000000";
                        if exp_adjusted >= 2047 then
                            exp_result := "11111111111";
                        elsif exp_adjusted = 0 then
                            exp_result := (others => '0');
                        else
                            exp_result := std_logic_vector(exp_adjusted(10 downto 0));
                        end if;
                    end if;
                    
                    -- Assemble result: sign (1) + exponent (11) + mantissa (52)
                    result_reg <= (sign_a xor sign_b) & exp_result & mant_result;
                    state <= DONE_STATE;
                
                when DONE_STATE =>
                    done_reg <= '1';
                    state <= IDLE;
            end case;
        end if;
    end process;
    
    product <= result_reg;
    done <= done_reg;

end Behavioral;
