----------------------------------------------------------------------------------
-- Arithmetic Unit
-- Performs IEEE-754 single-precision multiplication
-- on two 32-bit floating-point numbers
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity arithmetic_unit is
    Port (
        clk         : in  STD_LOGIC;
        reset       : in  STD_LOGIC;
        start       : in  STD_LOGIC;
        operand_a   : in  STD_LOGIC_VECTOR(31 downto 0);
        operand_b   : in  STD_LOGIC_VECTOR(31 downto 0);
        result_mul  : out STD_LOGIC_VECTOR(31 downto 0);
        done        : out STD_LOGIC
    );
end arithmetic_unit;

architecture Behavioral of arithmetic_unit is
    signal done_reg : STD_LOGIC := '0';
    constant ZERO_FRAC : std_logic_vector(22 downto 0) := (others => '0');
    constant QNAN_VAL  : std_logic_vector(31 downto 0) := x"7FC00000";

    function or_reduce(slv : std_logic_vector) return std_logic is
        variable res : std_logic := '0';
    begin
        for i in slv'range loop
            res := res or slv(i);
        end loop;
        return res;
    end function;
begin
    done <= done_reg;

    process(clk, reset)
        variable sign_a : std_logic;
        variable sign_b : std_logic;
        variable sign_res : std_logic;
        variable exp_a : unsigned(7 downto 0);
        variable exp_b : unsigned(7 downto 0);
        variable frac_a : unsigned(22 downto 0);
        variable frac_b : unsigned(22 downto 0);
        variable mant_a : unsigned(23 downto 0);
        variable mant_b : unsigned(23 downto 0);
        variable mant_prod : unsigned(47 downto 0);
        variable exp_a_unbias : integer;
        variable exp_b_unbias : integer;
        variable exp_sum : integer;
        variable exp_norm : integer;
        variable mant_24 : unsigned(23 downto 0);
        variable guard_bit : std_logic;
        variable round_bit : std_logic;
        variable sticky_bit : std_logic;
        variable mant_rounded : unsigned(24 downto 0);
        variable exp_res : unsigned(7 downto 0);
        variable frac_res : unsigned(22 downto 0);
        variable is_nan_a : boolean;
        variable is_nan_b : boolean;
        variable is_inf_a : boolean;
        variable is_inf_b : boolean;
        variable is_zero_a : boolean;
        variable is_zero_b : boolean;
        variable shift_amt : integer;
        variable extended : unsigned(24 downto 0);
        variable mant_shift : unsigned(24 downto 0);
        variable sub_guard : std_logic;
        variable sub_round : std_logic;
        variable sub_sticky : std_logic;
    begin
        if reset = '1' then
            done_reg <= '0';
            result_mul <= (others => '0');
        elsif rising_edge(clk) then
            done_reg <= '0';

            if start = '1' then
                sign_a := operand_a(31);
                sign_b := operand_b(31);
                exp_a := unsigned(operand_a(30 downto 23));
                exp_b := unsigned(operand_b(30 downto 23));
                frac_a := unsigned(operand_a(22 downto 0));
                frac_b := unsigned(operand_b(22 downto 0));

                is_nan_a := (exp_a = x"FF") and (frac_a /= 0);
                is_nan_b := (exp_b = x"FF") and (frac_b /= 0);
                is_inf_a := (exp_a = x"FF") and (frac_a = 0);
                is_inf_b := (exp_b = x"FF") and (frac_b = 0);
                is_zero_a := (exp_a = 0) and (frac_a = 0);
                is_zero_b := (exp_b = 0) and (frac_b = 0);

                sign_res := sign_a xor sign_b;

                if is_nan_a or is_nan_b or ((is_inf_a or is_inf_b) and (is_zero_a or is_zero_b)) then
                    result_mul <= QNAN_VAL;
                elsif is_inf_a or is_inf_b then
                    result_mul <= sign_res & x"FF" & ZERO_FRAC;
                elsif is_zero_a or is_zero_b then
                    result_mul <= sign_res & x"00" & ZERO_FRAC;
                else
                    if exp_a = 0 then
                        exp_a_unbias := -126;
                        mant_a := "0" & frac_a;
                    else
                        exp_a_unbias := to_integer(exp_a) - 127;
                        mant_a := "1" & frac_a;
                    end if;

                    if exp_b = 0 then
                        exp_b_unbias := -126;
                        mant_b := "0" & frac_b;
                    else
                        exp_b_unbias := to_integer(exp_b) - 127;
                        mant_b := "1" & frac_b;
                    end if;

                    mant_prod := mant_a * mant_b;
                    exp_sum := exp_a_unbias + exp_b_unbias + 127;

                    if mant_prod(47) = '1' then
                        mant_24 := mant_prod(47 downto 24);
                        guard_bit := mant_prod(23);
                        round_bit := mant_prod(22);
                        sticky_bit := or_reduce(std_logic_vector(mant_prod(21 downto 0)));
                        exp_norm := exp_sum + 1;
                    else
                        mant_24 := mant_prod(46 downto 23);
                        guard_bit := mant_prod(22);
                        round_bit := mant_prod(21);
                        sticky_bit := or_reduce(std_logic_vector(mant_prod(20 downto 0)));
                        exp_norm := exp_sum;
                    end if;

                    mant_rounded := "0" & mant_24;
                    if guard_bit = '1' and (round_bit = '1' or sticky_bit = '1' or mant_24(0) = '1') then
                        mant_rounded := mant_rounded + 1;
                    end if;

                    if mant_rounded(24) = '1' then
                        mant_rounded := shift_right(mant_rounded, 1);
                        exp_norm := exp_norm + 1;
                    end if;

                    if exp_norm >= 255 then
                        result_mul <= sign_res & x"FF" & ZERO_FRAC;
                    elsif exp_norm <= 0 then
                        shift_amt := 1 - exp_norm;
                        extended := mant_rounded;

                        if shift_amt >= 25 then
                            result_mul <= sign_res & x"00" & ZERO_FRAC;
                        else
                            mant_shift := shift_right(extended, shift_amt);

                            if shift_amt >= 1 then
                                sub_guard := extended(shift_amt - 1);
                            else
                                sub_guard := '0';
                            end if;

                            if shift_amt >= 2 then
                                sub_round := extended(shift_amt - 2);
                            else
                                sub_round := '0';
                            end if;

                            if shift_amt >= 3 then
                                sub_sticky := or_reduce(std_logic_vector(extended(shift_amt - 3 downto 0)));
                            else
                                sub_sticky := '0';
                            end if;

                            if sub_guard = '1' and (sub_round = '1' or sub_sticky = '1' or mant_shift(0) = '1') then
                                mant_shift := mant_shift + 1;
                            end if;

                            if mant_shift(24) = '1' then
                                result_mul <= sign_res & x"01" & ZERO_FRAC;
                            else
                                frac_res := mant_shift(22 downto 0);
                                result_mul <= sign_res & x"00" & std_logic_vector(frac_res);
                            end if;
                        end if;
                    else
                        exp_res := to_unsigned(exp_norm, 8);
                        frac_res := mant_rounded(22 downto 0);
                        result_mul <= sign_res & std_logic_vector(exp_res) & std_logic_vector(frac_res);
                    end if;
                end if;

                done_reg <= '1';
            end if;
        end if;
    end process;

end Behavioral;
