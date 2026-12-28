module reverb_wrapper_buff
#(
  parameter int G_NUM_STAGES_LOG2 = 2,
  parameter int G_STAGE_DEPTH_LOG2 = 2,
  parameter int G_DATA_WIDTH = 16,
  parameter int G_TAP_WIDTH = 16,

  localparam int G_GAIN_INTEGER_BITS = 1,
  localparam int G_GAIN_DECIMAL_BITS = 15
)
(
  input  logic                    clk,
  input  logic                    reset,
  input  logic                    enable,
  input  logic                    bypass,

  input  logic [7:0]              feedback_right_shift, // 8.0 unsigned fixed point
  input  logic [G_GAIN_INTEGER_BITS+G_GAIN_DECIMAL_BITS-1:0] feedback_gain, // 1.15 unsigned fixed point
  input  logic [G_GAIN_INTEGER_BITS+G_GAIN_DECIMAL_BITS-1:0] feedforward_gain, // 1.15 unsigned fixed point

  input  logic [G_TAP_WIDTH-1:0]  tap_din,
  input  logic                    tap_din_valid,
  output logic                    tap_din_ready,
  output logic                    tap_din_done,

  input  logic [G_DATA_WIDTH-1:0] din,
  input  logic                    din_valid,
  output logic                    din_ready,

  output logic [G_DATA_WIDTH-1:0] dout,
  output logic                    dout_valid,
  input  logic                    dout_ready
);

  logic [G_DATA_WIDTH-1:0]  buff0_dout;
  logic                     buff0_dout_valid;
  logic                     buff0_dout_ready;

  logic [G_DATA_WIDTH-1:0]  buff1_din;
  logic                     buff1_din_valid;
  logic                     buff1_din_ready;

////////////////////////////////////////////////////////////

  axis_buffer
  #(
    .G_DWIDTH   (G_DATA_WIDTH)
  )
  u_buff0
  (
    .clk         (clk),
    .reset       (reset),
    .enable      (enable),

    .din         (din),
    .din_valid   (din_valid),
    .din_ready   (din_ready),
    .din_last    (1'b0),

    .dout        (buff0_dout),
    .dout_valid  (buff0_dout_valid),
    .dout_ready  (buff0_dout_ready),
    .dout_last   ()
  );

  reverb_wrapper
  #(
    .G_NUM_STAGES_LOG2  (G_NUM_STAGES_LOG2),
    .G_STAGE_DEPTH_LOG2 (G_STAGE_DEPTH_LOG2),
    .G_DATA_WIDTH       (G_DATA_WIDTH),
    .G_TAP_WIDTH        (G_TAP_WIDTH)
  )
  u_reverb
  (
    .clk                  (clk),
    .reset                (reset),
    .enable               (enable),
    .bypass               (bypass),

    .feedback_right_shift (feedback_right_shift),
    .feedback_gain        (feedback_gain),
    .feedforward_gain     (feedforward_gain),

    .tap_din              (tap_din),
    .tap_din_valid        (tap_din_valid),
    .tap_din_ready        (tap_din_ready),
    .tap_din_done         (tap_din_done),

    .din                  (buff0_dout),
    .din_valid            (buff0_dout_valid),
    .din_ready            (buff0_dout_ready),

    .dout                 (buff1_din),
    .dout_valid           (buff1_din_valid),
    .dout_ready           (buff1_din_ready)
  );

  axis_buffer
  #(
    .G_DWIDTH   (G_DATA_WIDTH)
  )
  u_buff1
  (
    .clk         (clk),
    .reset       (reset),
    .enable      (enable),

    .din         (buff1_din),
    .din_valid   (buff1_din_valid),
    .din_ready   (buff1_din_ready),
    .din_last    (1'b0),

    .dout        (dout),
    .dout_valid  (dout_valid),
    .dout_ready  (dout_ready),
    .dout_last   ()
  );

endmodule
