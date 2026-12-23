`timescale 1ns / 1ps

module stopwatch_watch(
    input clk,
    input rst,
    input btnR,
    input btnL,
    input btnU,
    input btnD,
    input sw_stopwatch,         // sw[0] == 1'b1 → stopwatch 선택, 0 → watch
    input sw_display_mode,      // sw[1] == 1'b0 → hour/min
    input sw_set_mode,          // sw[2] == 1'b1 → 설정 모드
    input sw_timer,             // sw[15] → stopwatch, timer mode
    output [3:0] fnd_com,
    output [7:0] fnd_font
);
    wire w_watch_btn_R, w_watch_btn_L, w_watch_btn_U, w_watch_btn_D;
    assign w_watch_btn_R = btnR & ~sw_stopwatch,
            w_watch_btn_L = btnL & ~sw_stopwatch,
            w_watch_btn_U = btnU & ~sw_stopwatch,
            w_watch_btn_D = btnD & ~sw_stopwatch;

    wire w_stopwatch_btn_R, w_stopwatch_btn_L, w_stopwatch_btn_U, w_stopwatch_btn_D;
    assign w_stopwatch_btn_R = btnR & sw_stopwatch,
            w_stopwatch_btn_L = btnL & sw_stopwatch,
            w_stopwatch_btn_U = btnU & sw_stopwatch,
            w_stopwatch_btn_D = btnD & sw_stopwatch;

    
    wire [3:0] w_watch_fnd_com,  w_stopwatch_fnd_com;
    wire [7:0] w_watch_fnd_font, w_stopwatch_fnd_font;

    assign fnd_com  = (sw_stopwatch) ? w_stopwatch_fnd_com  : w_watch_fnd_com;
    assign fnd_font = (sw_stopwatch) ? w_stopwatch_fnd_font : w_watch_fnd_font;

    wire w_sw_display_mode = ~sw_display_mode;

    watch U_WATCH(
        // input
        .clk(clk),
        .rst(rst),
        .btnR(w_watch_btn_R),
        .btnL(w_watch_btn_L),
        .btnU(w_watch_btn_U),
        .btnD(w_watch_btn_D),
        .sw_stopwatch(sw_stopwatch),
        .sw_display_mode(w_sw_display_mode),
        .sw_set_mode(sw_set_mode & ~sw_stopwatch),  // stopwatch 모드에서 sw2를 올려도 시계는 계속 흐름
        // output
        .fnd_com(w_watch_fnd_com),
        .fnd_font(w_watch_fnd_font)
    );

    stopwatch U_STOPWATCH(
        // input
        .clk(clk),
        .rst(rst),
        .btnR(w_stopwatch_btn_R),
        .btnL(w_stopwatch_btn_L),
        .btnU(w_stopwatch_btn_U),
        .btnD(w_stopwatch_btn_D),
        .sw_stopwatch(sw_stopwatch),
        .sw_display_mode(w_sw_display_mode),
        .sw_set_mode(sw_set_mode),
        .sw_timer(sw_timer),
        // output
        .fnd_com(w_stopwatch_fnd_com),
        .fnd_font(w_stopwatch_fnd_font)
    );

endmodule