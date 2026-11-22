module distance #(
    parameter multiplier = 18079,
    parameter shift = 20,
    parameter max_threshold = 400,
    parameter min_threshold = 3
) (
    input wire clk_1MHz,
    input wire reset,
    input wire [14:0] actual_measurement,
    input wire new_meas,
    output wire [11:0] distance,
    output reg [3:0] err_num
);
    reg [29:0] distance_1;
    reg [9:0] distance_2;

    reg [9:0] dist_buf [0:7];


    reg [1:0]  new_dly;
    reg [2:0]  idx;
    reg [12:0] sum_slide;
    reg [9:0]  distance_avg;


    integer i;

    always @(posedge clk_1MHz or posedge reset) begin
        if (reset) begin 
            distance_1 <= 30'd0;
            distance_2 <= 10'd0;
            err_num <= 4'b0;


            new_dly      <= 2'd0;
            idx          <= 3'd0;
            sum_slide    <= 13'd0;
            distance_avg <= 10'd0;
            for (i = 0; i < 8; i = i + 1)
                dist_buf[i] <= 10'd0;
        end else begin

            new_dly    <= {new_dly[0], new_meas};

            distance_1 <= actual_measurement * multiplier;
            distance_2 <= distance_1 >> shift;

            if (distance_2 > max_threshold) begin
                err_num <= 4'd3;
            end else if (distance_2 < min_threshold) begin
                err_num <= 4'd4;
            end else begin
                err_num <= 4'b0; 
            end

            if (new_dly[1]) begin
                sum_slide <= sum_slide - dist_buf[idx] + distance_2;
                dist_buf[idx] <= distance_2; 
                idx <= idx + 3'd1;
            end
            distance_avg <= sum_slide >> 3; 
        end
    end
    
    reg [11:0] BCD_distance;
    reg [9:0] bin;

    always @(*) begin
        BCD_distance = 12'd0;
        bin = (err_num != 4'd0) ? 10'd0 : distance_avg;   
        
        for (i = 0; i < 10; i = i + 1) begin
            if (BCD_distance[3:0] >= 5) begin
                BCD_distance[3:0] = BCD_distance[3:0] + 3;
            end
            if (BCD_distance[7:4] >= 5) begin
                BCD_distance[7:4] = BCD_distance[7:4] + 3;
            end
            if (BCD_distance[11:8] >= 5) begin
                BCD_distance[11:8] = BCD_distance[11:8] + 3;
            end

            BCD_distance = {BCD_distance[10:0], bin[9]};
            bin = {bin[8:0], 1'b0};
        end
    end

    assign distance = BCD_distance;

endmodule