`timescale 1ns / 1ps

module stopwatch (
    input clk,
    input rst,
    input btnR,
    input btnL,
    input btnU,
    input btnD,           
    input sw_stopwatch,     // sw[0]: stopwatch_watch
    input sw_display_mode,  // sw[1]: sec_msec, hour_min
    input sw_set_mode,      // sw[2]: timer set
    input sw_timer,         // sw[15]: 1 = 타이머 (sw[0]=1 일 때)
    output [3:0] fnd_com,
    output [7:0] fnd_font
);

    // parameter
    parameter MSEC_BIT_WIDTH = 7;
    parameter SEC_BIT_WIDTH  = 6;
    parameter MIN_BIT_WIDTH  = 6;
    parameter HOUR_BIT_WIDTH = 5;

    //  stopwatch 값
    wire [MSEC_BIT_WIDTH-1:0] w_msec;
    wire [SEC_BIT_WIDTH-1:0] w_sec;
    wire [MIN_BIT_WIDTH-1:0] w_min;
    wire [HOUR_BIT_WIDTH-1:0] w_hour;

    // timer 값
    wire [MSEC_BIT_WIDTH-1:0] w_timer_msec;
    wire [SEC_BIT_WIDTH-1:0]  w_timer_sec;
    wire [MIN_BIT_WIDTH-1:0]  w_timer_min;
    wire [HOUR_BIT_WIDTH-1:0] w_timer_hour;

    // debounce 된 버튼
    wire w_btn_right, w_btn_left, w_btn_up, w_btn_down;

    
    wire w_run_stop, w_clear, w_mode;

    // timer_control_unit <-> timer_datapath
    wire w_timer_run_stop;     
    wire w_timer_clear;        
    wire w_timer_up_pulse;     
    wire w_timer_down_pulse;   
    wire w_timer_sel_front;    
    wire w_timer_zero;        

    
    wire w_timer_hide_hi;      
    wire w_timer_hide_lo;      

    wire w_timer_mode = sw_stopwatch & sw_timer;   // 타이머 모드 (sw[0] & sw[15])

    
    wire w_stopwatch_btn_run_stop = w_btn_right & ~w_timer_mode;
    wire w_stopwatch_btn_clear    = w_btn_left  & ~w_timer_mode;
    wire w_stopwatch_btn_mode     = w_btn_up    & ~w_timer_mode;

    // 표시 데이터 선택 (타이머 모드면 타이머 값, 아니면 stopwatch 값)
    wire [MSEC_BIT_WIDTH-1:0] w_disp_msec = w_timer_mode ? w_timer_msec : w_msec;
    wire [SEC_BIT_WIDTH-1:0]  w_disp_sec  = w_timer_mode ? w_timer_sec  : w_sec;
    wire [MIN_BIT_WIDTH-1:0]  w_disp_min  = w_timer_mode ? w_timer_min  : w_min;
    wire [HOUR_BIT_WIDTH-1:0] w_disp_hour = w_timer_mode ? w_timer_hour : w_hour;

    btn_debounce U_BD_RUN_STOP (
        // input
        .clk  (clk),
        .rst(rst),
        .i_btn(btnR),
        // output
        .o_btn(w_btn_right)
    );
    btn_debounce U_BD_CLEAR (
        // input
        .clk  (clk),
        .rst(rst),
        .i_btn(btnL),
        // output
        .o_btn(w_btn_left)
    );
    btn_debounce U_BD_MODE (
        // input
        .clk  (clk),
        .rst(rst),
        .i_btn(btnU),
        // output
        .o_btn(w_btn_up)
    );
    btn_debounce U_BD_DOWN (
        // input
        .clk  (clk),
        .rst(rst),
        .i_btn(btnD),
        // output
        .o_btn(w_btn_down)
    );

    // control unit (stopwatch)
    control_unit U_STOPWATCH_CONTROL_UNIT (
        // input
        .clk(clk),
        .rst(rst),
        .btn_run_stop(w_stopwatch_btn_run_stop),  // btnR
        .btn_clear(w_stopwatch_btn_clear),         // btnL
        .btn_mode(w_stopwatch_btn_mode),           // btnU
        // output
        .run_stop(w_run_stop),
        .clear(w_clear),
        .mode(w_mode)
    );
    // control unit (timer)
    timer_control_unit U_TIMER_CONTROL_UNIT (
        // input
        .clk         (clk),
        .rst         (rst),
        .timer_mode  (w_timer_mode),
        .sw_set_mode (sw_set_mode),
        .timer_zero  (w_timer_zero),
        .btn_run_stop(w_btn_right),  // btnR
        .btn_left    (w_btn_left),   // btnL
        .btn_up      (w_btn_up),     // btnU
        .btn_down    (w_btn_down),   // btnD
        // output
        .run_stop    (w_timer_run_stop),
        .clear       (w_timer_clear),
        .up_pulse    (w_timer_up_pulse),
        .down_pulse  (w_timer_down_pulse),
        .sel_front   (w_timer_sel_front),
        .hide_hi     (w_timer_hide_hi),
        .hide_lo     (w_timer_hide_lo)
    );

    // timer datapath
    timer_datapath U_TIMER_DATAPATH (
        // input
        .clk            (clk),
        .rst            (rst),
        .run_stop       (w_timer_run_stop),
        .clear          (w_timer_clear),
        .up_pulse       (w_timer_up_pulse),
        .down_pulse     (w_timer_down_pulse),
        .sel_front      (w_timer_sel_front),
        .sw_display_mode(sw_display_mode),
        // output
        .msec           (w_timer_msec),
        .sec            (w_timer_sec),
        .min            (w_timer_min),
        .hour           (w_timer_hour),
        .timer_zero     (w_timer_zero)
    );

    // stopwatch datapath
    stopwatch_datapath U_STOPWATCH_DATAPATH (
        // input
        .clk     (clk),
        .rst     (rst),
        .run_stop(w_run_stop),
        .clear   (w_clear),
        .mode    (w_mode),
        // output
        .msec    (w_msec),
        .sec     (w_sec),
        .min     (w_min),
        .hour    (w_hour)
    );

    // fnd display controller
    fnd_controller_shared U_FND_CTRL(
        // input
        .clk(clk),
        .rst(rst),
        .sw_stopwatch(sw_stopwatch),
        .sw_display_mode(sw_display_mode),  // switch: msec_sec, min_hour
        .sw_set_mode(sw_set_mode),
        .sel_pos(1'b0), // don't use
        .msec(w_disp_msec),
        .sec(w_disp_sec),
        .min(w_disp_min),
        .hour(w_disp_hour),
        // output
        .hide_hi(w_timer_hide_hi),
        .hide_lo(w_timer_hide_lo),
        .fnd_com(fnd_com),
        .fnd_font(fnd_font)
    );

endmodule

module stopwatch_datapath #(
    parameter MSEC_BIT_WIDTH = 7,
    parameter SEC_BIT_WIDTH  = 6,
    parameter MIN_BIT_WIDTH  = 6,
    parameter HOUR_BIT_WIDTH = 5

) (
    input clk,
    input rst,
    input run_stop,
    input clear,
    input mode,
    output [MSEC_BIT_WIDTH-1:0] msec,
    output [SEC_BIT_WIDTH-1:0] sec,
    output [MIN_BIT_WIDTH-1:0] min,
    output [HOUR_BIT_WIDTH-1:0] hour
);
    wire w_tick_10ms, w_tick_sec, w_tick_min, w_tick_hour;

    tick_counter #(
        .TIMES(24),
        .BIT_WIDTH(HOUR_BIT_WIDTH)
    ) U_HOUR_COUNTER (
        // input
        .clk(clk),
        .rst(rst),
        .i_tick(w_tick_hour),
        .clear(clear),
        .mode(mode),
        .time_count(hour),
        .o_tick()
    );

    tick_counter #(
        .TIMES(60),
        .BIT_WIDTH(MIN_BIT_WIDTH)
    ) U_MIN_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_min),
        .clear     (clear),
        .mode      (mode),
        .time_count(min),
        .o_tick    (w_tick_hour)
    );

    tick_counter #(
        .TIMES(60),
        .BIT_WIDTH(SEC_BIT_WIDTH)
    ) U_SEC_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_sec),
        .clear     (clear),
        .mode      (mode),
        .time_count(sec),
        .o_tick    (w_tick_min)
    );

    tick_counter #(
        .TIMES(100),
        .BIT_WIDTH(MSEC_BIT_WIDTH)
    ) U_MSEC_COUNTER (
        // input
        .clk       (clk),
        .rst       (rst),
        .i_tick    (w_tick_10ms),
        .clear     (clear),
        .mode      (mode),
        .time_count(msec),
        .o_tick    (w_tick_sec)
    );

    tick_gen_100hz_shared U_TICK_GEN_100HZ (
        // input
        .clk     (clk),
        .rst     (rst),
        .run_stop(run_stop),
        .clear   (clear),
        // output
        .o_tick  (w_tick_10ms)  //100hz tick
    );
endmodule


module tick_counter #(
    parameter TIMES = 100,
    BIT_WIDTH = 7
) (
    input                      clk,
    input                      rst,
    input                      i_tick,
    input                      clear,
    input                      mode,
    output     [BIT_WIDTH-1:0] time_count,
    output reg                 o_tick
);

    reg [$clog2(TIMES)-1:0] counter_reg;

    assign time_count = counter_reg;

    always @(posedge clk, posedge rst) begin
        if (rst | clear) begin
            counter_reg <= 0;
            o_tick      <= 1'b0;
        end else begin
            if (mode) begin
                // down count
                if (i_tick) begin
                    counter_reg <= counter_reg - 1;
                    if (counter_reg == 0) begin
                        counter_reg <= TIMES - 1;
                        o_tick      <= 1'b1;
                    end
                end else begin
                    o_tick <= 1'b0;
                end
            end else begin
                //up count
                if (i_tick) begin
                    counter_reg <= counter_reg + 1;
                    if (counter_reg == TIMES - 1) begin
                        counter_reg <= 0;
                        o_tick      <= 1'b1;
                    end
                end else begin
                    o_tick <= 1'b0;
                end
            end
        end
    end


endmodule


