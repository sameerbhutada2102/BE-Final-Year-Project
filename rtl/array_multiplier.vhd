----------------------------------------------------------------------------------
-- Array Multiplier
-- 24x24 pipelined implementation with 3-stage partial product accumulation
-- Processes 8 bits of multiplier per stage for optimal clock frequency
-- Time Complexity: O(3) clock cycles (pipelined)
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity array_multiplier is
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
end array_multiplier;

architecture Behavioral of array_multiplier is
    -- Stage 1 accumulator (8 bits of B)
    signal stage1_sum : unsigned(47 downto 0) := (others => '0');

    -- Stage 2 accumulator (16 bits of B)
    signal stage2_sum : unsigned(47 downto 0) := (others => '0');
    signal A_reg1, B_reg1 : unsigned(23 downto 0) := (others => '0');

    -- Stage 3 accumulator (24 bits of B)
    signal final_sum : unsigned(47 downto 0) := (others => '0');
    signal A_reg2, B_reg2 : unsigned(23 downto 0) := (others => '0');

    -- Pipeline validity tracking
    signal valid_s1, valid_s2, valid_s3 : STD_LOGIC := '0';
    signal done_reg : STD_LOGIC := '0';
    signal prod_reg : STD_LOGIC_VECTOR(2*WIDTH-1 downto 0) := (others => '0');

begin
    done <= done_reg;
    product <= prod_reg;

    assert WIDTH >= 24
        report "array_multiplier requires WIDTH >= 24"
        severity FAILURE;

    process(clk, reset)
        variable v_sum1, v_sum2, v_sum3 : unsigned(47 downto 0);
    begin
        if reset = '1' then
            stage1_sum <= (others => '0');
            stage2_sum <= (others => '0');
            final_sum <= (others => '0');
            A_reg1 <= (others => '0');
            B_reg1 <= (others => '0');
            A_reg2 <= (others => '0');
            B_reg2 <= (others => '0');
            valid_s1 <= '0';
            valid_s2 <= '0';
            valid_s3 <= '0';
            done_reg <= '0';
            prod_reg <= (others => '0');
        elsif rising_edge(clk) then
            -- STAGE 1: Process first 8 bits of B (bits 0-7)
            v_sum1 := (others => '0');
            if start = '1' then
                for i in 0 to 7 loop
                    if b(i) = '1' then
                        v_sum1 := v_sum1 + (resize(unsigned(a(23 downto 0)), 48) sll i);
                    end if;
                end loop;
                valid_s1 <= '1';
            else
                valid_s1 <= '0';
            end if;
            stage1_sum <= v_sum1;
            A_reg1 <= unsigned(a(23 downto 0));
            B_reg1 <= unsigned(b(23 downto 0));

            -- STAGE 2: Process next 8 bits of B (bits 8-15)
            v_sum2 := stage1_sum;
            for i in 8 to 15 loop
                if B_reg1(i) = '1' then
                    v_sum2 := v_sum2 + (resize(A_reg1, 48) sll i);
                end if;
            end loop;
            stage2_sum <= v_sum2;
            A_reg2 <= A_reg1;
            B_reg2 <= B_reg1;
            valid_s2 <= valid_s1;

            -- STAGE 3: Process final 8 bits of B (bits 16-23)
            v_sum3 := stage2_sum;
            for i in 16 to 23 loop
                if B_reg2(i) = '1' then
                    v_sum3 := v_sum3 + (resize(A_reg2, 48) sll i);
                end if;
            end loop;
            final_sum <= v_sum3;
            valid_s3 <= valid_s2;

            -- Output mapping
            prod_reg <= (others => '0');
            prod_reg(47 downto 0) <= std_logic_vector(final_sum);

            -- done is a one-cycle pulse when output is valid
            done_reg <= valid_s3;
        end if;
    end process;

end Behavioral;
