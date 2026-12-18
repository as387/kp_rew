// для запуска iverilog + gtkwave
// function rr { cls; iverilog -o sim clock_base.v display.v distance.v echo_receiver.v TopFile.v trig_generator.v .\testbanch\main_tb_universal.v; if ($LASTEXITCODE -eq 0) { vvp sim; if (Test-Path "UZD.vcd") { gtkwave UZD.vcd } } }

`timescale 1ns / 1ns            // такт 50 МГц длится 20 нс

module main_tb_universal;

    reg clk_50Meg;
    reg reset;
    reg echo;
    wire trig;
    wire [6:0] HEX0_D, HEX1_D, HEX2_D;
    wire HEX0_DP, HEX1_DP, HEX2_DP;

TopFile uut (.clk_50Meg(clk_50Meg), .reset(reset), .trig(trig), .echo(echo), .HEX0_D(HEX0_D), .HEX1_D(HEX1_D), .HEX2_D(HEX2_D), .HEX0_DP(HEX0_DP), .HEX1_DP(HEX1_DP), .HEX2_DP(HEX2_DP));

    initial clk_50Meg = 0;                  // инициализация тактового генератора на 50 МГц
    always #10 clk_50Meg = ~clk_50Meg;      // меняется раз в 10 нс -> такт 20 нс

    function integer range2tick(input integer r);
        begin
            range2tick = r * 58 * 50 * 20 ; // расстояние в такт 1 МГц в такт 50 МГц в кол-во нс
        end
    endfunction

    task send_echo(input integer range);
        begin
            @(posedge clk_50Meg);       // синхронизация с тактовой частотой
            echo = 1;
            #(range2tick(range));       // установка echo = 1 на время в нс 
            echo = 0;
        end
    endtask

    integer rnd = 6;                     // генератор случайных чисел
    integer i;                           // цикл измерений
    integer itter = 20;                  // количество иттераций измерений
    integer target = 200;                // эталонное расстояние в см
    integer err_place = 8;               // номер иттерации, на которой будет ошибка

    integer err_flag = 1;                // ФЛАГ наличие ошибки в тесте (0 - нет, 1 - есть)
    integer err_case = 2;                // ФЛАГ вариант ошибки (0 - TTL=0, 1 - TTL=450)
    integer do_reset = 1;                // ФЛАГ ресет в начале симуляции

    integer range_err1 = 0;              // E01 — нет эха (или вообще не вызывать send_echo)
    integer range_err2 = 600;            // E02 — эхо 34.8 мс > 32.767 мс
    integer range_err3 = 450;            // E03 — расстояние 450 > 400 см (но эхо < 32.7 мс)
    integer range_err4 = 1;              // E04 — расстояние 1 см < 3 см (эхо 58 мкс есть)


    initial begin                // тело тест бенча
    $dumpfile("UZD.vcd");
    $dumpvars(0, main_tb_universal);

    $display("Simulation started");
    $display("Parameters: itter=%0d, target=%0d cm, err_flag=%0d, err_case=%0d, err_place=%0d, do_reset=%0d", itter, target, err_flag, err_case, err_place, do_reset);

        if (do_reset == 1) begin
            reset = 1;
            echo = 0;
            #1000;
            reset = 0;
        end

        for (i = 0; i < itter; i = i + 1) begin
            @(posedge trig);
            if (err_flag == 0) begin
                send_echo(target + $random % rnd);
            end
            else begin 
                if (i != err_place) begin
                    send_echo(target + $random % rnd);
                end else begin
                    case (err_case)
                        1: send_echo(range_err1);
                        2: send_echo(range_err2);
                        3: send_echo(range_err3);
                        4: send_echo(range_err4);
                    default: ;
                    endcase
                end
            end
        end

        $finish;
    end

endmodule

/*                      для запуска в квартус + модел сим
function rr_q {
    cls

    $msim = "C:\altera\90\modelsim_ase\win32aloem"   # при необходимости поправьте путь

    if (-not (Test-Path "$msim\vlib.exe")) {
        Write-Host "ModelSim-Altera не найден: $msim" -ForegroundColor Red
        return
    }

    & "$msim\vlib.exe" work

    & "$msim\vlog.exe" -work work `
        clock_base.v `
        display.v `
        distance.v `
        echo_receiver.v `
        TopFile.v `
        trig_generator.v `
        .\testbanch\main_tb_universal.v

    if ($LASTEXITCODE -eq 0) {
        & "$msim\vsim.exe" work.main_tb_universal -do "add wave -r /*; run -all"
    }
    else {
        Write-Host "Ошибка компиляции vlog (код $LASTEXITCODE)" -ForegroundColor Red
    }
}
*/