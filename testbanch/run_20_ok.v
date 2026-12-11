`timescale 1ns/1ps

// Testbench: 20 measurements, no errors, echo 200 cm +/- 3 cm
// 20 measurements, normal echo 200 cm +/- 3 cm,
// measurement 0 gets a fault echo, expected display code {CODE_HEX}
module run_20_ok;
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

    localparam integer N_CYCLES  = 20;
    localparam integer ERR_CYCLE = 0;    // 0 = no fault injected
    localparam [11:0]  EXPECTED  = 12'h000;
    localparam integer FAULT_US  = 0;   // echo duration for the fault cycle, us

    integer seed = 12345;
    integer n_trig = 0;
    integer m;
    integer errors = 0;
    integer dur_us, offset_us;
    integer dec_val;
    integer t_prev = 0;

    function integer bcd2dec;
        input [11:0] b;
        begin
            bcd2dec = b[11:8]*100 + b[7:4]*10 + b[3:0];
        end
    endfunction

    initial begin
        $dumpfile("wave_20_ok.vcd");
        $dumpvars(0, run_20_ok);
        $display("=== 20 measurements, no errors, echo 200 cm +/- 3 cm ===");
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

    // Main cycle: runs on every rising edge of trig
    always @(posedge trig) begin : cycle
        integer k;
        k = n_trig;

        #100;                           // display has latched measurement k-1

        if (k >= 2) begin
            m = k - 1;
            if (m == ERR_CYCLE) begin
                if (data[11:0] == EXPECTED)
                    $display("  measurement %0d: expected %h, got %h -> OK", m, EXPECTED, data[11:0]);
                else begin
                    $display("  measurement %0d: expected %h, got %h -> ERROR", m, EXPECTED, data[11:0]);
                    errors = errors + 1;
                end
            end else if (data[11:8] == 4'hE) begin
                $display("  measurement %0d: unexpected error code %h -> ERROR", m, data[11:0]);
                errors = errors + 1;
            end else begin
                dec_val = bcd2dec(data[11:0]);
                $display("  measurement %0d: %0d cm (hex %h)", m, dec_val, data[11:0]);
            end
        end

        if (k == N_CYCLES + 1) begin
            dec_val = bcd2dec(data[11:0]);
            if (data[11:8] == 4'hE) begin
                $display("FINAL: error code %h -> ERROR", data[11:0]);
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

        // Echo for cycle k (1..N_CYCLES)
        if (k <= N_CYCLES) begin
            if (k == ERR_CYCLE) begin
                dur_us = FAULT_US;
            end else begin
                offset_us = ($random(seed) & 32'h7fffffff) % 349 - 174;   // +/-3 cm = +/-174 us
                dur_us    = 11600 + offset_us;
            end
            #(20_000 - 100);            // trig high 10 us, echo starts ~20 us after trig
            echo = 1;
            #(dur_us * 1000);
            echo = 0;
        end
    end
endmodule
