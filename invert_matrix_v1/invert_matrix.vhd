library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity invert_matrix is
  generic
  (
    G_INT_BITS      : integer range 8 to 32 := 16;
    G_DEC_BITS      : integer range 8 to 32 := 16;
    G_MATRIX_ORDER  : integer range 2 to 16 := 3
  );
  port
  (
    clk                   : in  std_logic;
    reset                 : in  std_logic;

    s_axis_tdata          : in  std_logic_vector(G_INT_BITS+G_DEC_BITS-1 downto 0);
    s_axis_tvalid         : in  std_logic;
    s_axis_tready         : out std_logic;

    m_axis_tdata          : out  std_logic_vector(G_INT_BITS+G_DEC_BITS-1 downto 0);
    m_axis_tvalid         : out std_logic;
    m_axis_tready         : in  std_logic
  );
end entity;

architecture rtl of invert_matrix is

  constant C_N  : integer := G_MATRIX_ORDER;
  constant C_NN : integer := G_MATRIX_ORDER*G_MATRIX_ORDER;

  type state_t is (
    SM_INIT,
    SM_GET_INPUT,
    SM_DETERMINANT,
    SM_DETERMINANT_SUB_ROUTINE,
    SM_WAIT,
    SM_SEND_OUTPUT
  );

  signal state          : state_t;
  signal input_counter  : unsigned(7 downto 0);

  type mat0_t is array(0 to C_N-1) of signed(G_INT_BITS+G_DEC_BITS-1 downto 0);
  type mat_t is array(0 to C_N-1) of mat0_t;
  signal b : mat_t;

begin

  p_state_machine : process(clk)
    variable v_c : unsigned(7 downto 0);
    variable v_m : unsigned(7 downto 0);
    variable v_n : unsigned(7 downto 0);
    variable v_i : unsigned(7 downto 0);
    variable v_j : unsigned(7 downto 0);
  begin
    if rising_edge(clk) then
      if reset = '1' then
        input_counter <= (others => '0');
        state         <= SM_INIT;
      else
        case state is
          when SM_INIT =>
            state <= SM_GET_INPUT;

          when SM_GET_INPUT =>
            if s_axis_tvalid = '1' and s_axis_tready = '1' then
              if input_counter = C_NN-1 then
                state <= SM_DETERMINANT;
                v_c   <= (others => '0');
                v_i   <= (others => '0');
                v_j   <= (others => '0');
                v_m   <= (others => '0');
                v_n   <= (others => '0');
              end if;
              input_counter <= input_counter + 1;

            end if;

          when SM_DETERMINANT =>
            if v_j = v_N-1 then
              if v_i = v_N-1 then
                if v_c = v_N-1 then
                  state <= SM_WAIT;
                  v_c := (others => '0');
                else
                  v_c := v_c + 1;
                end if;

                v_i := (others => '0');
              else
                v_i := v_i + 1;
              end if;

              v_j := (others => '0');
            else
              v_j := v_j + 1;
            end if;





          when others =>
            null;

        end case;
      end if;
    end if;
  end process;

end rtl;

