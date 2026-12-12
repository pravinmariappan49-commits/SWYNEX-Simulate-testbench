// -----------------------------------------------------------------------------
// digital_controller.v  -- Device Under Test (DUT) for Task 03
// Reconstructed baseline (Task 02 output was not re-supplied; see README).
// Behaviour inferred from practice-data.csv (all 16 rows):
//   output_y = 1 only when reset=0, enable=1, input_a=1, input_b=1
//   reset has priority: reset=1 forces output_y=0.
// Purely combinational: practice-data.csv has no clock column.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module digital_controller (
    input  wire reset,
    input  wire enable,
    input  wire input_a,
    input  wire input_b,
    output wire output_y
);
    assign output_y = (~reset) & enable & input_a & input_b;
endmodule
