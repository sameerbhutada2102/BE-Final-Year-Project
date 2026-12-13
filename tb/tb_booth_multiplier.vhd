library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_booth_multiplier is
end tb_booth_multiplier;

architecture Behavioral of tb_booth_multiplier is
    constant WIDTH      : integer := 32;
    constant CLK_PERIOD : time := 10 ns;

    signal clk     : STD_LOGIC := '0';
    signal reset   : STD_LOGIC := '1';
    signal start   : STD_LOGIC := '0';
    signal a       : STD_LOGIC_VECTOR(WIDTH-1 downto 0) := (others => '0');
    signal b       : STD_LOGIC_VECTOR(WIDTH-1 downto 0) := (others => '0');
    signal product : STD_LOGIC_VECTOR(2*WIDTH-1 downto 0);
    signal done    : STD_LOGIC;

    type u24_array_t is array (natural range <>) of unsigned(23 downto 0);
    -- Test cases: 1) 42x81  2) 1015x17  3) 1718x15  4) 1123x2123
    constant A_VECTORS : u24_array_t := (
        x"00002A",  -- 42
        x"0003F7",  -- 1015 (1.015 scaled by 1000)
        x"0006B6",  -- 1718 (17.18 scaled by 100)
        x"000463"   -- 1123 (1.123 scaled by 1000)
    );
    constant B_VECTORS : u24_array_t := (
        x"000051",  -- 81
        x"000011",  -- 17
        x"00000F",  -- 15 (abs value)
        x"00084B"   -- 2123 (2.123 scaled by 1000, abs value)
    );

    function is_all_zero(slv : STD_LOGIC_VECTOR) return boolean is
    begin
        for i in slv'range loop
            if slv(i) /= '0' then
                return false;
            end if;
        end loop;
        return true;
    end function;
begin
    UUT : entity work.booth_multiplier
        generic map (
            WIDTH => WIDTH
        )
        port map (
            clk => clk,
            reset => reset,
            start => start,
            a => a,
            b => b,
            product => product,
            done => done
        );

    clk <= not clk after CLK_PERIOD / 2;

    stim_proc : process
        variable expected_48 : unsigned(47 downto 0);
    begin
        wait for 4 * CLK_PERIOD;
        reset <= '0';
        wait until rising_edge(clk);

        for i in A_VECTORS'range loop
            a <= std_logic_vector(resize(A_VECTORS(i), WIDTH));
            b <= std_logic_vector(resize(B_VECTORS(i), WIDTH));

            start <= '1';
            wait until rising_edge(clk);
            start <= '0';

            -- Booth's algorithm takes 24 iterations + 2 cycles for FINISH state
            wait until rising_edge(clk) and done = '1';

            expected_48 := A_VECTORS(i) * B_VECTORS(i);

            assert unsigned(product(47 downto 0)) = expected_48
                report "Mismatch at vector index " & integer'image(i) &
                       " Expected: " & integer'image(to_integer(expected_48)) &
                       " Got: " & integer'image(to_integer(unsigned(product(47 downto 0))))
                severity failure;

            assert is_all_zero(product(2*WIDTH-1 downto 48))
                report "Upper product bits are not zero at vector index " & integer'image(i)
                severity failure;

            wait until rising_edge(clk);
            assert done = '0'
                report "done should be a one-cycle pulse"
                severity failure;
        end loop;

        assert false report "tb_booth_multiplier PASSED" severity note;
        wait;
    end process;

end Behavioral;
