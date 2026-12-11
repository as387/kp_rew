`timescale 1ns/1ps

// Testbench v3
// 20 measurements, echo = 200 cm +/- 3 cm (jitter), measurement 10 has no echo (E01 expected)
// Extra debug monitor prints internal signals of distance on every new_meas
module run_jitter_20_v3;
    reg  clk   = 0;
    reg  reset = 1;
    reg  echo  = 0;
    wire [15:0] data;
    wire trig;

    TopFile dut (
        .clk_50Meg(clk),
        .reset(reset),
        .data(data),
        .trig(trig),
        .echo(echo)
    );

    always #10 clk = ~clk;              // 50 MHz

    integer seed = 12345;
    integer n_trig = 0;
    integer offset_us, dur_us;
    integer t_prev = 0;
    integer dec_val;
    integer errors = 0;

    function integer bcd2dec;
        input [11:0] b;
        begin
            bcd2dec = b[11:8]*100 + b[7:4]*10 + b[3:0];
        end
    endfunction

    // Reset
    initial begin
        $dumpfile("wave_jitter_20_v3.vcd");
        $dumpvars(0, run_jitter_20_v3);
        $display("=== TEST v3: 20 measurements, 200 cm +/- 3 cm, measurement 10 without echo ===");
        reset = 1;
        #1000;
        reset = 0;
    end

    // Monitor: print every rising edge of trig
    always @(posedge trig) begin
        n_trig = n_trig + 1;
        if (n_trig == 1)
            $display("[%t] TRIG #1 (first rising edge)", $time);
        else
            $display("[%t] TRIG #%0d, interval = %0d us", $time, n_trig, ($time - t_prev) / 1000);
        t_prev = $time;
    end

    // Debug monitor: show what the distance module sees on every new measurement
    always @(posedge dut.new_meas) begin
        $display("  [%t] NEW_MEAS: actual_measurement = %0d us", $time, dut.actual_measurement);
        #3000;   // wait for the 3-stage pipeline (distance_1 -> distance_2 -> new_dly[1])
        $display("  [%t] DEBUG: distance_2 = %0d cm, new_dly = %b, err_dist = %h, err_num = %h",
                 $time, dut.dist.distance_2, dut.dist.new_dly, dut.err_dist, dut.err_num);
    end

    // Main cycle: runs on every rising edge of trig
    always @(posedge trig) begin : cycle
        integer k;
        k = n_trig;                     // current cycle number (1..21)

        #100;                           // previous result is latched in display now

        if (k >= 2) begin
            if (k == 11) begin
                if (data[11:0] == 12'hE01)
                    $display("  measurement 10: E01 -> OK");
                else begin
                    $display("  measurement 10: expected E01, got %h -> ERROR", data[11:0]);
                    errors = errors + 1;
                end
            end else if (data[11:0] == 12'hE01) begin
                $display("  measurement %0d: E01 (hex %h)", k-1, data[11:0]);
            end else begin
                dec_val = bcd2dec(data[11:0]);
                $display("  measurement %0d: %0d cm (hex %h)", k-1, dec_val, data[11:0]);
            end
        end

        if (k == 21) begin
            dec_val = bcd2dec(data[11:0]);
            if (data[11:0] == 12'hE01) begin
                $display("FINAL: E01 -> ERROR");
                errors = errors + 1;
            end else if (dec_val < 197 || dec_val > 203) begin
                $display("FINAL: %0d cm outside 197..203 -> ERROR", dec_val);
                errors = errors + 1;
            end else
                $display("FINAL: %0d cm -> OK", dec_val);

            if (errors == 0) $display("SUCCESS! All checks passed.");
            else             $display("FAIL: errors = %0d", errors);
            $finish;
        end

        // Echo for cycle k (1..20). Cycle 10 has no echo.
        if (k <= 20) begin
            if (k == 10) begin
                $display("  cycle 10: no echo (E01 expected)");
            end else begin
                offset_us = ($random(seed) & 32'h7fffffff) % 349 - 174;   // +/-3 cm = +/-174 us
                dur_us    = 11600 + offset_us;
                #(20_000 - 100);        // trig is high for 10 us; echo starts about 20 us after trig
                echo = 1;
                #(dur_us * 1000);
                echo = 0;
            end
        end
    end
endmodule
