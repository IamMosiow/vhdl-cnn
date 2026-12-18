
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity sliding_window is
    generic(
        DATA_WIDTH  : positive := 8;
        IMG_WIDTH   : positive := 5;
        IMG_HEIGHT  : positive := 5
    );

    port(
        clk             : in std_logic;
        rst             : in std_logic;

        -- Loading interface --
        load            : in std_logic;
        data_valid      : in std_logic;
        data_in         : in signed(DATA_WIDTH-1 downto 0);

        -- Processing Control --
        start           : in std_logic;
        window_ready    : in std_logic;

        -- Current 3x3 window --
        X0, X1, X2      : out signed(DATA_WIDTH-1 downto 0);
        X3, X4, X5      : out signed(DATA_WIDTH-1 downto 0);
        X6, X7, X8      : out signed(DATA_WIDTH-1 downto 0);

        -- Status --
        window_valid    : out std_logic;
        done            : out std_logic
    );

end entity sliding_window;


architecture Behavioral of sliding_window is

    type pixel_array_t is array
        (0 to IMG_WIDTH * IMG_HEIGHT - 1)
        of signed(DATA_WIDTH-1 downto 0);

    type state_type is(
        LOAD_DATA,
        WAIT_START,
        GENERATE_WINDOW,
        DONE_S
    );

    signal feature_map : pixel_array_t :=
        (others => (others => '0'));

    signal load_count : integer range
        0 to IMG_WIDTH * IMG_HEIGHT := 0;

    signal window_row : integer range
        0 to IMG_HEIGHT-3 := 0;

    signal window_col : integer range
        0 to IMG_WIDTH-3 := 0;

    signal state : state_type := LOAD_DATA;

begin

    --------------------------------------------------
    -- PROCESS 1: FEATURE MAP LOADING
    --------------------------------------------------

    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then

                load_count <= 0;
                feature_map <= (others => (others => '0'));

            else

                if load = '1' and data_valid = '1' then

                    if load_count < IMG_WIDTH * IMG_HEIGHT then

                        feature_map(load_count) <= data_in;
                        load_count <= load_count + 1;

                    end if;

                end if;

            end if;
        end if;
    end process;


    --------------------------------------------------
    -- PROCESS 2: FINITE STATE MACHINE
    --------------------------------------------------

    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then

                state <= LOAD_DATA;
                window_row <= 0;
                window_col <= 0;

            else

                case state is

                    ----------------------------------
                    when LOAD_DATA =>

                        if load_count = IMG_WIDTH * IMG_HEIGHT then
                            state <= WAIT_START;
                        end if;


                    ----------------------------------
                    when WAIT_START =>

                        if start = '1' then
                            window_row <= 0;
                            window_col <= 0;
                            state <= GENERATE_WINDOW;
                        end if;


                    ----------------------------------
                    when GENERATE_WINDOW =>

                        if window_ready = '1' then

                            if window_col = IMG_WIDTH-3 then

                                window_col <= 0;

                                if window_row = IMG_HEIGHT-3 then
                                    state <= DONE_S;
                                else
                                    window_row <= window_row + 1;
                                end if;

                            else

                                window_col <= window_col + 1;

                            end if;

                        end if;


                    ----------------------------------
                    when DONE_S =>

                        state <= DONE_S;


                end case;

            end if;
        end if;
    end process;


    --------------------------------------------------
    -- PROCESS 3: WINDOW OUTPUT CONNECTIONS
    --------------------------------------------------

    X0 <= feature_map(window_row * IMG_WIDTH + window_col);
    X1 <= feature_map(window_row * IMG_WIDTH + window_col + 1);
    X2 <= feature_map(window_row * IMG_WIDTH + window_col + 2);

    X3 <= feature_map((window_row + 1) * IMG_WIDTH + window_col);
    X4 <= feature_map((window_row + 1) * IMG_WIDTH + window_col + 1);
    X5 <= feature_map((window_row + 1) * IMG_WIDTH + window_col + 2);

    X6 <= feature_map((window_row + 2) * IMG_WIDTH + window_col);
    X7 <= feature_map((window_row + 2) * IMG_WIDTH + window_col + 1);
    X8 <= feature_map((window_row + 2) * IMG_WIDTH + window_col + 2);


    --------------------------------------------------
    -- STATUS OUTPUTS
    --------------------------------------------------

    window_valid <= '1' when state = GENERATE_WINDOW else '0';

    done <= '1' when state = DONE_S else '0';


end architecture;
