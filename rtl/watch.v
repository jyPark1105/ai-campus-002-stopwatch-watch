`timescale 1ns / 1ps

// ============================================================
// watch : 시계 top module
//  - rst 시 12:00:00.00 (오후 12시, 24h 기준 hour = 12)에서 시작
//  - sw_display_mode (sw[1]) : 0 → hour/min, 1 → sec/msec (stopwatch와 반대)
//  - sw_set_mode     (sw[2]) : 1 → 시간 정지 + 버튼으로 시간 설정
//                              0 → 설정된 값부터 다시 시간 흐름
//  - 설정 모드 버튼
//      btnR : 하위 2자리 선택 (min 또는 msec)
//      btnL : 상위 2자리 선택 (hour 또는 sec)
//      btnU : 선택된 2자리 +1
//      btnD : 선택된 2자리 -1
//
// ※ btn_debounce, tick_gen_100hz는 기존 파일(btn_debounce.v, stopwatch.v)의
//   모듈을 그대로 재사용합니다. (같은 프로젝트에 있어야 함)
// ============================================================
module watch (
    input        clk,
    input        rst,
    input        btnR,
    input        btnL,
    input        btnU,
    input        btnD,
    input        sw_stopwatch,     // sw[0]
    input        sw_display_mode,  // sw[1]
    input        sw_set_mode,      // sw[2]
    output [3:0] fnd_com,
    output [7:0] fnd_font
);

    // parameter
    parameter MSEC_BIT_WIDTH = 7;
    parameter SEC_BIT_WIDTH = 6;
    parameter MIN_BIT_WIDTH = 6;
    parameter HOUR_BIT_WIDTH = 5;

    wire [MSEC_BIT_WIDTH-1:0] w_msec;
    wire [ SEC_BIT_WIDTH-1:0] w_sec;
    wire [ MIN_BIT_WIDTH-1:0] w_min;
    wire [HOUR_BIT_WIDTH-1:0] w_hour;

    wire w_btn_right, w_btn_left, w_btn_up, w_btn_down;

    wire w_sel_pos;  // 0: 하위 2자리, 1: 상위 2자리
    wire [3:0] w_inc, w_dec;  // one-hot {hour, min, sec, msec}

    // btnR
    btn_debounce U_BD_RIGHT (
        // input
        .clk  (clk),
        .rst  (rst),
        .i_btn(btnR),
        // output
        .o_btn(w_btn_right)
    );

    // btnL
    btn_debounce U_BD_LEFT (
        // input
        .clk  (clk),
        .rst  (rst),
        .i_btn(btnL),
        // output
        .o_btn(w_btn_left)
    );

    // btnU
    btn_debounce U_BD_UP (
        // input
        .clk  (clk),
        .rst  (rst),
        .i_btn(btnU),
        // output
        .o_btn(w_btn_up)
    );

    // btnD
    btn_debounce U_BD_DOWN (
        // input
        .clk  (clk),
        .rst  (rst),
        .i_btn(btnD),
        // output
        .o_btn(w_btn_down)
    );

    control_unit_watch U_WATCH_CONTROL (
        // input
        .clk            (clk),
        .rst            (rst),
        .sw_display_mode(sw_display_mode),
        .sw_set_mode    (sw_set_mode),
        .btn_right      (w_btn_right),
        .btn_left       (w_btn_left),
        .btn_up         (w_btn_up),
        .btn_down       (w_btn_down),
        // output
        .sel_pos        (w_sel_pos),
        .inc            (w_inc),
        .dec            (w_dec)
    );

    watch_datapath U_WATCH_DATAPATH (
        // input
        .clk        (clk),
        .rst        (rst),
        .sw_set_mode(sw_set_mode),
        .inc        (w_inc),
        .dec        (w_dec),
        // output
        .msec       (w_msec),
        .sec        (w_sec),
        .min        (w_min),
        .hour       (w_hour)
    );

    fnd_controller_shared U_FND_CTRL (
        // input
        .clk            (clk),
        .rst            (rst),
        .sw_stopwatch   (sw_stopwatch),
        .sw_display_mode(sw_display_mode),
        .sw_set_mode    (sw_set_mode),
        .sel_pos        (w_sel_pos),
        .msec           (w_msec),
        .sec            (w_sec),
        .min            (w_min),
        .hour           (w_hour),
        .hide_hi        (1'b0),                 // don't use
        .hide_lo        (1'b0),                 // don't use
        // output
        .fnd_com        (fnd_com),
        .fnd_font       (fnd_font)
    );

endmodule

module watch_datapath #(
    parameter MSEC_BIT_WIDTH = 7,
    parameter SEC_BIT_WIDTH  = 6,
    parameter MIN_BIT_WIDTH  = 6,
    parameter HOUR_BIT_WIDTH = 5
) (
    input clk,
    input rst,
    input sw_set_mode,
    input [3:0] inc,  // {hour, min, sec, msec}
    input [3:0] dec,  // {hour, min, sec, msec}
    output [MSEC_BIT_WIDTH-1:0] msec,
    output [SEC_BIT_WIDTH-1:0] sec,
    output [MIN_BIT_WIDTH-1:0] min,
    output [HOUR_BIT_WIDTH-1:0] hour
);

    wire w_tick_10msec, w_tick_sec, w_tick_min, w_tick_hour;

    // hour : 시작값 12 (오후 12시)
    watch_tick_counter #(
        .TIMES    (24),
        .BIT_WIDTH(HOUR_BIT_WIDTH),
        .INIT_VAL (12)
    ) U_HOUR_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_hour),
        .inc       (inc[3]),
        .dec       (dec[3]),
        // output
        .time_count(hour),
        .o_tick    ()
    );

    // min
    watch_tick_counter #(
        .TIMES    (60),
        .BIT_WIDTH(MIN_BIT_WIDTH),
        .INIT_VAL (0)
    ) U_MIN_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_min),
        .inc       (inc[2]),
        .dec       (dec[2]),
        // output
        .time_count(min),
        .o_tick    (w_tick_hour)
    );

    // sec
    watch_tick_counter #(
        .TIMES    (60),
        .BIT_WIDTH(SEC_BIT_WIDTH),
        .INIT_VAL (0)
    ) U_SEC_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_sec),
        .inc       (inc[1]),
        .dec       (dec[1]),
        // output
        .time_count(sec),
        .o_tick    (w_tick_min)
    );

    // msec (10ms 단위)
    watch_tick_counter #(
        .TIMES    (100),
        .BIT_WIDTH(MSEC_BIT_WIDTH),
        .INIT_VAL (0)
    ) U_10MSEC_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_10msec),
        .inc       (inc[0]),
        .dec       (dec[0]),
        // output
        .time_count(msec),
        .o_tick    (w_tick_sec)
    );

    // 설정 모드 동안에는 tick 정지 → 설정이 끝나면(sw[2] = 0) 그 값부터 다시 흐름
    // (stopwatch.v의 tick_gen_100hz 재사용, clear 포트는 내부에서 사용하지 않음)
    tick_gen_100hz_shared U_TICK_GEN_100HZ (
        // input
        .clk     (clk),
        .rst     (rst),
        .run_stop(~sw_set_mode),
        .clear   (1'b0),
        // output
        .o_tick  (w_tick_10msec)
    );

endmodule

// 시간 흐름(up count) + 설정용 inc/dec
// inc/dec는 해당 자리만 wrap-around (상위 자리로 carry/borrow 없음)
module watch_tick_counter #(
    parameter TIMES     = 100,
    parameter BIT_WIDTH = 7,
    parameter INIT_VAL  = 0
) (
    input clk,
    input rst,
    input i_tick,
    input inc,
    input dec,
    output [BIT_WIDTH-1:0] time_count,
    output reg o_tick
);

    reg [BIT_WIDTH-1:0] counter_reg;

    assign time_count = counter_reg;

    always @(posedge clk, posedge rst) begin
        if (rst) begin
            counter_reg <= INIT_VAL;
            o_tick      <= 1'b0;
        end else begin
            o_tick <= 1'b0;  // 기본값: tick 없음

            if (inc) begin
                // +1 : 최댓값(23 / 59 / 99)에서 +1 → 0
                if (counter_reg == TIMES - 1) begin
                    counter_reg <= 0;
                end else begin
                    counter_reg <= counter_reg + 1;
                end
            end else if (dec) begin
                // -1 : 0에서 -1 → 최댓값(23 / 59 / 99)
                if (counter_reg == 0) begin
                    counter_reg <= TIMES - 1;
                end else begin
                    counter_reg <= counter_reg - 1;
                end
            end else if (i_tick) begin
                // 평상시 시간 흐름
                if (counter_reg == TIMES - 1) begin
                    counter_reg <= 0;
                    o_tick      <= 1'b1;  // 상위 자리로 carry
                end else begin
                    counter_reg <= counter_reg + 1;
                end
            end
        end
    end

endmodule