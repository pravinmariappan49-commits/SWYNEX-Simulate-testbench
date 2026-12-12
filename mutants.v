// Deliberately BROKEN copies of the DUT. Used only to prove the testbench can
// detect faults (mutation check). Never synthesise these.
`timescale 1ns/1ps
module mut1_ignore_reset (input wire reset, enable, input_a, input_b, output wire output_y);
    assign output_y = enable & input_a & input_b;          // reset ignored
endmodule
module mut2_or_inputs (input wire reset, enable, input_a, input_b, output wire output_y);
    assign output_y = (~reset) & enable & (input_a | input_b); // OR instead of AND
endmodule
module mut3_ignore_enable (input wire reset, enable, input_a, input_b, output wire output_y);
    assign output_y = (~reset) & input_a & input_b;        // enable ignored
endmodule
