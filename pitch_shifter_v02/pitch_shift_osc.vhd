library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pitch_shift_osc is
  port
  (
    clk                   : in  std_logic;
    reset                 : in  std_logic;
    bypass                : in  std_logic;

    dbg_abs_dout          : out std_logic_vector(255 downto 0);
    dbg_abs_dout_valid    : out std_logic;
    dbg_abs_dout_ready    : out std_logic;

    dbg_stft_dout         : out std_logic_vector(255 downto 0);
    dbg_stft_dout_valid   : out std_logic;
    dbg_stft_dout_ready   : out std_logic;

    freq_mult             : in  std_logic_vector(15 downto 0);

    prog_window_din       : in  std_logic_vector(15 downto 0);
    prog_window_din_valid : in  std_logic;
    prog_window_din_ready : out std_logic;
    prog_window_din_done  : out std_logic;

    s_axis_tdata          : in  std_logic_vector(23 downto 0);
    s_axis_tvalid         : in  std_logic;
    s_axis_tready         : out std_logic;

    m_axis_tdata          : out std_logic_vector(23 downto 0);
    m_axis_tvalid         : out std_logic;
    m_axis_tready         : in  std_logic
  );
end entity;

architecture rtl of pitch_shift_osc is

  signal stft_din         : std_logic_vector(15 downto 0);
  signal stft_din_valid   : std_logic;
  signal stft_din_ready   : std_logic;
  signal stft_dout        : std_logic_vector(255 downto 0);
  signal stft_dout_valid  : std_logic;
  signal stft_dout_ready  : std_logic;

  signal abs_din          : std_logic_vector(255 downto 0);
  signal abs_din_valid    : std_logic;
  signal abs_din_ready    : std_logic;
  signal abs_dout         : std_logic_vector(255 downto 0);
  signal abs_dout_valid   : std_logic;
  signal abs_dout_ready   : std_logic;

  signal osc_bank_din         : std_logic_vector(127 downto 0);
  signal osc_bank_din_valid   : std_logic;
  signal osc_bank_din_ready   : std_logic;
  signal osc_bank_dout        : std_logic_vector(23 downto 0);
  signal osc_bank_dout_valid  : std_logic;
  signal osc_bank_dout_ready  : std_logic;

  constant C_SAMPS_PER_CLK    : integer := 8;
  constant C_FFT_SZ           : integer := 512;
  constant C_FFT_BINS_USED    : integer := C_FFT_SZ/4;
  signal fft_counter          : unsigned(15 downto 0);

begin

  dbg_stft_dout       <= stft_dout;
  dbg_stft_dout_valid <= stft_dout_valid;
  dbg_stft_dout_ready <= stft_dout_ready;

  dbg_abs_dout        <= abs_dout;
  dbg_abs_dout_valid  <= abs_dout_valid;
  dbg_abs_dout_ready  <= abs_dout_ready;









  stft_din        <= std_logic_vector(resize(shift_right(signed(s_axis_tdata), 8), stft_din'length));
  stft_din_valid  <= s_axis_tvalid;
  s_axis_tready   <= stft_din_ready when bypass = '0' else m_axis_tready;

  u_stft : entity work.stft
    port map
    (
      clk                   => clk,
      reset                 => reset,

      prog_window_din       => prog_window_din,
      prog_window_din_valid => prog_window_din_valid,
      prog_window_din_ready => prog_window_din_ready,
      prog_window_din_done  => prog_window_din_done,

      s_axis_tdata          => stft_din,
      s_axis_tvalid         => stft_din_valid,
      s_axis_tready         => stft_din_ready,

      m_axis_tdata          => stft_dout,
      m_axis_tvalid         => stft_dout_valid,
      m_axis_tready         => stft_dout_ready
    );

  abs_din         <= stft_dout;
  abs_din_valid   <= stft_dout_valid;
  stft_dout_ready <= abs_din_ready;


--  m_axis_tdata    <= stft_dout;
--  m_axis_tvalid   <= stft_dout_valid;
--  stft_dout_ready <= m_axis_tready;


  u_abs_val : entity work.abs_val
    port map
    (
      clk                   => clk,
      reset                 => reset,

      s_axis_tdata          => abs_din,
      s_axis_tvalid         => abs_din_valid,
      s_axis_tready         => abs_din_ready,

      m_axis_tdata          => abs_dout,
      m_axis_tvalid         => abs_dout_valid,
      m_axis_tready         => abs_dout_ready
    );

  --m_axis_tdata    <= abs_dout;
  --m_axis_tvalid   <= abs_dout_valid;
  --abs_dout_ready  <= m_axis_tready;

  process(clk)
  begin
    if rising_edge(clk) then
      if reset = '1' then
        fft_counter <= (others => '0');
      else
        if osc_bank_din_valid = '1' and osc_bank_din_ready = '1' then
          if fft_counter = C_FFT_SZ/C_SAMPS_PER_CLK-1 then
            fft_counter <= (others => '0');
          else
            fft_counter <= fft_counter + 1;
          end if;
        end if;
      end if;
    end if;
  end process;

  gen_osc_bank_din : for i in 0 to 7 generate
    osc_bank_din(16*(i+1)-1 downto 16*i) <= abs_dout(32*(i+1)-16-1 downto 32*i) when fft_counter < C_FFT_BINS_USED/C_SAMPS_PER_CLK else (others => '0');
  end generate;

  osc_bank_din_valid  <= abs_dout_valid;
  abs_dout_ready      <= osc_bank_din_ready;

  u_osc_bank : entity work.osc_bank
  generic map
  (
    G_FREQ_MULT_INT => 4,
    G_FREQ_MULT_DEC => 12,
    G_DATA_WIDTH    => 16,
    G_NUM_OSC       => C_FFT_SZ,
    G_FFT_SZ        => C_FFT_SZ
  )
  port map
  (
    clk                   => clk,
    reset                 => reset,

    freq_mult             => freq_mult,

    s_axis_tdata          => osc_bank_din,
    s_axis_tvalid         => osc_bank_din_valid,
    s_axis_tready         => osc_bank_din_ready,

    m_axis_tdata          => osc_bank_dout,
    m_axis_tvalid         => osc_bank_dout_valid,
    m_axis_tready         => osc_bank_dout_ready
  );


  m_axis_tdata        <= osc_bank_dout when bypass = '0' else s_axis_tdata;
  m_axis_tvalid       <= osc_bank_dout_valid when bypass = '0' else s_axis_tvalid;
  osc_bank_dout_ready <= m_axis_tready;









end rtl;

