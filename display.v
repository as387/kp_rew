module display (
    input  wire clk_1MHz,
    input  wire reset,
    input  wire trig,
    input  wire [11:0] distance,
    input  wire [3:0]  err_num,
    output wire [11:0] finish_signal,
    output reg  [6:0]  hex0,
    output reg  [6:0]  hex1,
    output reg  [6:0]  hex2
);

    reg [11:0] complete;

    reg trig_old;
    always @(posedge clk_1MHz or posedge reset)
        if (reset) trig_old <= 1'b0;
        else       trig_old <= trig;

    wire trig_rise = trig & ~trig_old;

    always @(posedge clk_1MHz or posedge reset) begin
        if (reset) begin
            complete <= 12'd0;
        end else if (trig_rise) begin
            if (err_num != 4'b0)
                complete <= {4'b1110, 4'b0000, err_num};
            else
                complete <= distance;
        end
    end

    assign finish_signal = complete;

        function [6:0] to7seg;  // преобразование 4 бит в BCD в 7 сегментный код
        input [3:0] v;          // вход 4 бита BCD
        begin
            case (v)
                4'h0: to7seg = 7'b1000000;  // зажечь сегменты HEX0_D0 HEX0_D1 HEX0_D2 HEX0_D3 HEX0_D4 HEX0_D5
                4'h1: to7seg = 7'b1111001;  // зажечь сегменты HEX0_D1 HEX0_D2
                4'h2: to7seg = 7'b0100100; 
                4'h3: to7seg = 7'b0110000;
                4'h4: to7seg = 7'b0011001;
                4'h5: to7seg = 7'b0010010;
                4'h6: to7seg = 7'b0000010;
                4'h7: to7seg = 7'b1111000;
                4'h8: to7seg = 7'b0000000;
                4'h9: to7seg = 7'b0010000;
                4'hA: to7seg = 7'b0001000;
                4'hB: to7seg = 7'b0000011;
                4'hC: to7seg = 7'b1000110;
                4'hD: to7seg = 7'b0100001;
                4'hE: to7seg = 7'b0000110;
                4'hF: to7seg = 7'b0001110;
                default: to7seg = 7'b1111111;   // все сегменты погашены
            endcase
        end
    endfunction

    always @(*) begin
        hex0 = to7seg(complete[3:0]);    // единицы
        hex1 = to7seg(complete[7:4]);    // десятки
        hex2 = to7seg(complete[11:8]);   // сотни
    end

endmodule