library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.ENV.STOP;

entity tb_sliding_window is
end entity;

architecture Behavioral of tb_sliding_window is

    constant DATA_WIDTH : positive := 8;
    constant IMG_WIDTH  : positive := 5;
    constant IMG_HEIGHT : positive := 5;

    signal clk          : std_logic := '0';
    signal rst          : std_logic := '0';

    signal load         : std_logic := '0';
    signal data_valid   : std_logic := '0';
    signal data_in      : signed(DATA_WIDTH-1 downto 0) := (others => '0');

    signal start        : std_logic := '0';
    signal window_ready : std_logic := '0';

    signal X0, X1, X2   : signed(DATA_WIDTH-1 downto 0);
    signal X3, X4, X5   : signed(DATA_WIDTH-1 downto 0);
    signal X6, X7, X8   : signed(DATA_WIDTH-1 downto 0);

    signal window_valid : std_logic;
    signal done         : std_logic;

begin

    DUT: entity work.sliding_window
        generic map(
            DATA_WIDTH => DATA_WIDTH,
            IMG_WIDTH  => IMG_WIDTH,
            IMG_HEIGHT => IMG_HEIGHT
        )
        port map(
            clk          => clk,
            rst          => rst,
            load         => load,
            data_valid   => data_valid,
            data_in      => data_in,
            start        => start,
            window_ready => window_ready,
            X0 => X0, X1 => X1, X2 => X2,
            X3 => X3, X4 => X4, X5 => X5,
            X6 => X6, X7 => X7, X8 => X8,
            window_valid => window_valid,
            done         => done
        );

    -- 10 ns clock period
    clk <= not clk after 5 ns;

    stimulus: process

        variable expected : integer;
        variable accepted_windows : integer := 0;

    begin

        -- 1. Reset
        rst <= '1';
        wait for 20 ns;
        rst <= '0';
        wait until rising_edge(clk);

        -- 2. Load pixels 1 to 25
        load <= '1';
        data_valid <= '1';

        for i in 0 to IMG_WIDTH * IMG_HEIGHT - 1 loop
            data_in <= to_signed(i + 1, DATA_WIDTH);
            wait until rising_edge(clk);
        end loop;

        load <= '0';
        data_valid <= '0';

        -- Allow the FSM to detect that loading is complete
        wait until rising_edge(clk);
        wait until rising_edge(clk);

        -- 3. Start window generation
        start <= '1';
        wait until rising_edge(clk);
        start <= '0';

        wait for 1 ns;

        assert window_valid = '1'
            report "ERROR: window_valid was not asserted"
            severity failure;

        -- 4. Check all nine windows
        for r in 0 to IMG_HEIGHT - 3 loop

            for c in 0 to IMG_WIDTH - 3 loop

                -- Expected values for the current 3x3 window
                expected := r * IMG_WIDTH + c + 1;
                assert X0 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X0 mismatch"
                    severity failure;

                expected := r * IMG_WIDTH + c + 2;
                assert X1 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X1 mismatch"
                    severity failure;

                expected := r * IMG_WIDTH + c + 3;
                assert X2 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X2 mismatch"
                    severity failure;

                expected := (r + 1) * IMG_WIDTH + c + 1;
                assert X3 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X3 mismatch"
                    severity failure;

                expected := (r + 1) * IMG_WIDTH + c + 2;
                assert X4 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X4 mismatch"
                    severity failure;

                expected := (r + 1) * IMG_WIDTH + c + 3;
                assert X5 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X5 mismatch"
                    severity failure;

                expected := (r + 2) * IMG_WIDTH + c + 1;
                assert X6 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X6 mismatch"
                    severity failure;

                expected := (r + 2) * IMG_WIDTH + c + 2;
                assert X7 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X7 mismatch"
                    severity failure;

                expected := (r + 2) * IMG_WIDTH + c + 3;
                assert X8 = to_signed(expected, DATA_WIDTH)
                    report "ERROR: X8 mismatch"
                    severity failure;

                -- 5. Check that the window remains stable when not ready
                window_ready <= '0';

                wait until rising_edge(clk);
                wait until rising_edge(clk);
                wait for 1 ns;

                assert window_valid = '1'
                    report "ERROR: window_valid dropped while waiting"
                    severity failure;

                assert X0 = to_signed(r * IMG_WIDTH + c + 1, DATA_WIDTH)
                    report "ERROR: X0 changed while waiting"
                    severity failure;

                assert X8 = to_signed((r + 2) * IMG_WIDTH + c + 3, DATA_WIDTH)
                    report "ERROR: X8 changed while waiting"
                    severity failure;

                -- 6. Accept the current window
                window_ready <= '1';

                wait until rising_edge(clk);
                wait for 1 ns;

                window_ready <= '0';

                accepted_windows := accepted_windows + 1;

            end loop;

        end loop;

        -- 7. Check completion
        assert accepted_windows = 9
            report "ERROR: Incorrect number of accepted windows"
            severity failure;

        assert done = '1'
            report "ERROR: done was not asserted"
            severity failure;

        assert window_valid = '0'
            report "ERROR: window_valid should be low after completion"
            severity failure;

        report "SUCCESS: Sliding window test completed successfully."
            severity note;

        stop;
        wait;

    end process;

end architecture;