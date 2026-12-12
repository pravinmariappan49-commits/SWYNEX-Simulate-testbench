// -----------------------------------------------------------------------------
// tb_digital_controller.v -- self-checking testbench, Task 03 "Simulate testbench"
//
//  Part A  practice-data.csv      : 16 vectors driven into the DUT, observed
//                                   output compared (===) with expected_output.
//  Part B  synthetic-invalid.csv  : missing / out-of-range rows. Constraint:
//                                   every field must be present and 0 or 1.
//                                   PASS = row is rejected and NOT driven.
//  Part C  directed X/Z tests     : synthetic "missing input" at signal level
//                                   (undriven = z, unknown = x).
//
//  Run from the project root (paths are relative):  see scripts/run_all.sh
//  Select DUT with  -DDUT=<module_name>  (default: digital_controller)
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
`ifndef DUT
  `define DUT digital_controller
`endif

module tb_digital_controller;
    reg  reset, enable, input_a, input_b;
    wire output_y;

    `DUT dut (.reset(reset), .enable(enable), .input_a(input_a),
              .input_b(input_b), .output_y(output_y));

    integer fd, fo, n, total;
    integer p_pass, p_fail, r_ok, r_bad, d_pass, d_fail;
    integer idnum, vr, ve, va, vb, vx;
    reg [7:0]       idch;
    reg [8*512-1:0] line;

    // ---- Part A / B: CSV-driven -------------------------------------------
    task run_file(input [8*64-1:0] path, input [8*10-1:0] tag, input integer expect_reject);
        reg valid;
        reg [8*14-1:0] why;
        begin
            fd = $fopen(path, "r");
            if (fd == 0) begin
                $display("FATAL|cannot open input file"); $finish;
            end
            n = $fgets(line, fd);                       // skip header row
            while (!$feof(fd)) begin
                n = $fgets(line, fd);
                if (n > 2) begin                        // ignore blank lines
                    n = $sscanf(line, "%c%d,%d,%d,%d,%d,%d",
                                idch, idnum, vr, ve, va, vb, vx);
                    valid = (n == 7) &&
                            (vr>=0 && vr<=1) && (ve>=0 && ve<=1) &&
                            (va>=0 && va<=1) && (vb>=0 && vb<=1) &&
                            (vx>=0 && vx<=1);
                    if (!valid) begin
                        why = (n < 7) ? "missing_field" : "out_of_range";
                        // constraint violated / field missing -> reject, never drive DUT
                        if (expect_reject) begin
                            r_ok = r_ok + 1;
                            $display("CASE|%0s|%c%02d|exp=REJECT|obs=REJECTED(%0s)|PASS",
                                     tag, idch, idnum, why);
                            $fdisplay(fo, "%0s,%c%02d,-,-,-,-,REJECT,REJECTED(%0s),PASS",
                                      tag, idch, idnum, why);
                        end else begin
                            p_fail = p_fail + 1;
                            $display("CASE|%0s|%c%02d|exp=drive|obs=REJECTED|FAIL", tag, idch, idnum);
                            $fdisplay(fo, "%0s,%c%02d,-,-,-,-,drive,REJECTED,FAIL", tag, idch, idnum);
                        end
                    end else if (expect_reject) begin
                        r_bad = r_bad + 1;
                        $display("CASE|%0s|%c%02d|exp=REJECT|obs=ACCEPTED|FAIL", tag, idch, idnum);
                        $fdisplay(fo, "%0s,%c%02d,%0d,%0d,%0d,%0d,REJECT,ACCEPTED,FAIL",
                                  tag, idch, idnum, vr, ve, va, vb);
                    end else begin
                        total = total + 1;
                        reset = vr[0]; enable = ve[0]; input_a = va[0]; input_b = vb[0];
                        #10;                            // let combinational logic settle
                        if (output_y === vx[0]) begin
                            p_pass = p_pass + 1;
                            $display("CASE|%0s|%c%02d|r=%0d e=%0d a=%0d b=%0d|exp=%0d|obs=%b|PASS",
                                     tag, idch, idnum, vr, ve, va, vb, vx, output_y);
                            $fdisplay(fo, "%0s,%c%02d,%0d,%0d,%0d,%0d,%0d,%b,PASS",
                                      tag, idch, idnum, vr, ve, va, vb, vx, output_y);
                        end else begin
                            p_fail = p_fail + 1;
                            $display("CASE|%0s|%c%02d|r=%0d e=%0d a=%0d b=%0d|exp=%0d|obs=%b|FAIL",
                                     tag, idch, idnum, vr, ve, va, vb, vx, output_y);
                            $fdisplay(fo, "%0s,%c%02d,%0d,%0d,%0d,%0d,%0d,%b,FAIL",
                                      tag, idch, idnum, vr, ve, va, vb, vx, output_y);
                        end
                    end
                end
            end
            $fclose(fd);
        end
    endtask

    // ---- Part C: directed four-state tests ---------------------------------
    task dtest(input [8*4-1:0] id, input rr, input ee, input aa, input bb, input exp_y);
        begin
            reset = rr; enable = ee; input_a = aa; input_b = bb;
            #10;
            if (output_y === exp_y) begin
                d_pass = d_pass + 1;
                $display("CASE|directed|%0s|r=%b e=%b a=%b b=%b|exp=%b|obs=%b|PASS", id, rr, ee, aa, bb, exp_y, output_y);
                $fdisplay(fo, "directed,%0s,%b,%b,%b,%b,%b,%b,PASS", id, rr, ee, aa, bb, exp_y, output_y);
            end else begin
                d_fail = d_fail + 1;
                $display("CASE|directed|%0s|r=%b e=%b a=%b b=%b|exp=%b|obs=%b|FAIL", id, rr, ee, aa, bb, exp_y, output_y);
                $fdisplay(fo, "directed,%0s,%b,%b,%b,%b,%b,%b,FAIL", id, rr, ee, aa, bb, exp_y, output_y);
            end
        end
    endtask

    initial begin
        $dumpfile("results/waves.vcd");
        $dumpvars(0, tb_digital_controller);
        fo = $fopen("results/observed_outputs.csv", "w");
        $fdisplay(fo, "source,case_id,reset,enable,input_a,input_b,expected,observed,status");
        total = 0; p_pass = 0; p_fail = 0; r_ok = 0; r_bad = 0; d_pass = 0; d_fail = 0;
        reset = 0; enable = 0; input_a = 0; input_b = 0;
        #10;

        run_file("data/practice-data.csv",     "practice", 0);
        run_file("data/synthetic-invalid.csv", "invalid",  1);

        //     id    rst  en   a    b    expected
        dtest("D01", 1'b0, 1'b1, 1'b1, 1'bz, 1'bx);  // b undriven, matters      -> x (not silently 0/1)
        dtest("D02", 1'b0, 1'b1, 1'b0, 1'bz, 1'b0);  // b undriven, a=0 masks it -> 0
        dtest("D03", 1'b1, 1'b1, 1'b1, 1'bx, 1'b0);  // reset dominates unknown  -> 0
        dtest("D04", 1'b0, 1'b0, 1'b1, 1'bx, 1'b0);  // enable=0 masks unknown   -> 0
        dtest("D05", 1'bx, 1'b1, 1'b1, 1'b1, 1'bx);  // reset unknown            -> x
        dtest("D06", 1'b1, 1'bz, 1'b1, 1'b1, 1'b0);  // reset=1 masks floating enable -> 0

        if (total != 16) begin
            p_fail = p_fail + 1;
            $display("CHECK|expected 16 practice records, simulated %0d|FAIL", total);
        end

        $display("SUMMARY|practice_pass=%0d practice_fail=%0d|invalid_rejected=%0d invalid_accepted=%0d|directed_pass=%0d directed_fail=%0d",
                 p_pass, p_fail, r_ok, r_bad, d_pass, d_fail);
        if (p_fail == 0 && r_bad == 0 && d_fail == 0 && r_ok == 4)
            $display("TB RESULT: PASS");
        else
            $display("TB RESULT: FAIL");
        $fclose(fo);
        $finish;
    end
endmodule
