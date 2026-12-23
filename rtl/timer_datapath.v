`timescale 1ns / 1ps

// 2'b00 : msec, 2'b01 : sec, 2'b10 : min, 2'b11 : hour
module timer_datapath #(
    parameter MSEC_BIT_WIDTH = 7,
    parameter SEC_BIT_WIDTH  = 6,
    parameter MIN_BIT_WIDTH  = 6,
    parameter HOUR_BIT_WIDTH = 5
) (
    input clk,
    input rst,
    input run_stop,
    input clear,
    input up_pulse,
    input down_pulse,
    input sel_front,
    input sw_display_mode,
    output [MSEC_BIT_WIDTH-1:0] msec,
    output [SEC_BIT_WIDTH-1:0] sec,
    output [MIN_BIT_WIDTH-1:0] min,
    output [HOUR_BIT_WIDTH-1:0] hour,
    output timer_zero
);

    wire w_tick_10ms, w_tick_sec, w_tick_min, w_tick_hour;

    // 화면(page) + 앞/뒤 선택
    wire [1:0] w_target_digit = {sw_display_mode, sel_front};
    wire [3:0] w_up_digit     = up_pulse   ? (4'b0001 << w_target_digit) : 4'b0000;
    wire [3:0] w_down_digit   = down_pulse ? (4'b0001 << w_target_digit) : 4'b0000;

    // 00:00:00:00
    assign timer_zero = (hour == 0) && (min == 0) && (sec == 0) && (msec == 0);

    timer_tick_counter #(
        .TIMES(24),
        .BIT_WIDTH(HOUR_BIT_WIDTH)
    ) U_HOUR_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_hour),
        .clear     (clear),
        .up_pulse  (w_up_digit[3]),
        .down_pulse(w_down_digit[3]),
        // output
        .time_count(hour),
        .o_tick    ()
    );

    timer_tick_counter #(
        .TIMES(60),
        .BIT_WIDTH(MIN_BIT_WIDTH)
    ) U_MIN_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_min),
        .clear     (clear),
        .up_pulse  (w_up_digit[2]),
        .down_pulse(w_down_digit[2]),
        // output
        .time_count(min),
        .o_tick    (w_tick_hour)
    );

    timer_tick_counter #(
        .TIMES(60),
        .BIT_WIDTH(SEC_BIT_WIDTH)
    ) U_SEC_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_sec),
        .clear     (clear),
        .up_pulse  (w_up_digit[1]),
        .down_pulse(w_down_digit[1]),
        // output
        .time_count(sec),
        .o_tick    (w_tick_min)
    );

    timer_tick_counter #(
        .TIMES(100),
        .BIT_WIDTH(MSEC_BIT_WIDTH)
    ) U_MSEC_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_10ms & ~timer_zero),
        .clear     (clear),
        .up_pulse  (w_up_digit[0]),
        .down_pulse(w_down_digit[0]),
        // output
        .time_count(msec),
        .o_tick    (w_tick_sec)
    );

    tick_gen_100hz_shared U_TICK_GEN_100HZ (
        .clk     (clk),
        .rst     (rst),
        .run_stop(run_stop),
        .clear   (clear),
        .o_tick  (w_tick_10ms)
    );

endmodule



module timer_tick_counter #(
    parameter TIMES     = 100,
    parameter BIT_WIDTH = 7
) (
    input clk,
    input rst,
    input i_tick,
    input clear,
    input up_pulse,
    input down_pulse,
    output [BIT_WIDTH-1:0] time_count,
    output reg o_tick
);

    reg [BIT_WIDTH-1:0] counter_reg;

    assign time_count = counter_reg;

    always @(posedge clk, posedge rst) begin
        if (rst | clear) begin
            counter_reg <= 0;
            o_tick      <= 1'b0;
        end else begin
            o_tick <= 1'b0; 

            if (up_pulse) begin

                if (counter_reg == TIMES - 1) counter_reg <= 0;
                else counter_reg <= counter_reg + 1;
            end else if (down_pulse) begin
                if (counter_reg == 0) counter_reg <= TIMES - 1;
                else counter_reg <= counter_reg - 1;
            end else if (i_tick) begin
                // 타이머 카운트 다운
                if (counter_reg == 0) begin
                    counter_reg <= TIMES - 1;
                    o_tick      <= 1'b1;                     // 상위 자리로 borrow
                end else begin
                    counter_reg <= counter_reg - 1;
                end
            end
        end
    end

endmodule
