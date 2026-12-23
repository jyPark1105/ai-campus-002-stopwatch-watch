`timescale 1ns / 1ps


module fnd_controller_shared #(
    parameter MSEC_BIT_WIDTH = 7,
    parameter SEC_BIT_WIDTH  = 6,
    parameter MIN_BIT_WIDTH  = 6,
    parameter HOUR_BIT_WIDTH = 5
) (
    input clk,
    input rst,
    input sw_stopwatch,     // sw[0]
    input sw_display_mode,  // sw[1]
    input sw_set_mode,         // sw[2]
    input sel_pos,          // 0: 하위 2자리, 1: 상위 2자리
    input [MSEC_BIT_WIDTH-1:0] msec,
    input [SEC_BIT_WIDTH-1:0] sec,
    input [MIN_BIT_WIDTH-1:0] min,
    input [HOUR_BIT_WIDTH-1:0] hour,
    input hide_hi,
    input hide_lo,
    output [3:0] fnd_com,
    output [7:0] fnd_font
);

    wire [2:0] w_ds_sel;
    wire w_clk_3200hz;
    wire w_dot_onoff;

    wire [3:0] w_msec_ds1, w_msec_ds10;
    wire [3:0] w_sec_ds1, w_sec_ds10;
    wire [3:0] w_min_ds1, w_min_ds10;
    wire [3:0] w_hour_ds1, w_hour_ds10;

    wire [3:0] w_msec_sec_mux_out, w_min_hour_mux_out, w_mux_out;
    wire [3:0] w_mux_blank;
    wire w_hide;

    clk_div_3200hz U_CLK_DIV_3200HZ (
        .clk(clk),
        .rst(rst),
        .o_clk_3200hz(w_clk_3200hz)
    );

    counter_8 U_COUNTER_8 (
        .clk(w_clk_3200hz),
        .rst(rst),
        .ds_sel(w_ds_sel)
    );

    decoder_2x4 U_DECODER_2x4 (
        .ds_sel (w_ds_sel[1:0]),
        .fnd_com(fnd_com)
    );

    // MSEC, SEC, MIN, HOUR
    digit_splitter #(
        .BIT_WIDTH(MSEC_BIT_WIDTH)
    ) U_MSEC_DIGIT_SPLITTER (
        .dsin(msec),
        .ds1 (w_msec_ds1),
        .ds10(w_msec_ds10)
    );
    digit_splitter #(
        .BIT_WIDTH(SEC_BIT_WIDTH)
    ) U_SEC_DIGIT_SPLITTER (
        .dsin(sec),
        .ds1 (w_sec_ds1),
        .ds10(w_sec_ds10)
    );
    digit_splitter #(
        .BIT_WIDTH(MIN_BIT_WIDTH)
    ) U_MIN_DIGIT_SPLITTER (
        .dsin(min),
        .ds1 (w_min_ds1),
        .ds10(w_min_ds10)
    );
    digit_splitter #(
        .BIT_WIDTH(HOUR_BIT_WIDTH)
    ) U_HOUR_DIGIT_SPLITTER (
        .dsin(hour),
        .ds1 (w_hour_ds1),
        .ds10(w_hour_ds10)
    );

    dot_comparator U_DOT_COMP (
        .msec(msec),
        .dot_onoff(w_dot_onoff)
    );

    mux_8x1 U_MSEC_SEC_MUX_8x1 (
        .sel(w_ds_sel),
        .in0(w_msec_ds1),
        .in1(w_msec_ds10),
        .in2(w_sec_ds1),
        .in3(w_sec_ds10),
        .in4(4'hf),
        .in5(4'hf),
        .in6({3'b111, w_dot_onoff}),  // dot display
        .in7(4'hf),
        .mux_out(w_msec_sec_mux_out)
    );
    mux_8x1 U_MIN_HOUR_MUX_8x1 (
        .sel(w_ds_sel),
        .in0(w_min_ds1),
        .in1(w_min_ds10),
        .in2(w_hour_ds1),
        .in3(w_hour_ds10),
        .in4(4'hf),
        .in5(4'hf),
        .in6({3'b111, w_dot_onoff}),  // dot display
        .in7(4'hf),
        .mux_out(w_min_hour_mux_out)
    );

    // stopwatch와 반대: sw[1] == 0 → hour/min, sw[1] == 1 → sec/msec
    mux_2x1 U_MUX_DISPLAY_MODE (
        .sel(sw_display_mode),
        .in0(w_msec_sec_mux_out),
        .in1(w_min_hour_mux_out),
        .mux_out(w_mux_out)
    );

    // 100MHz → 0.25s마다 toggle = 2Hz 깜빡임
    parameter BLINK_COUNT = 25_000_000;
    reg [$clog2(BLINK_COUNT)-1:0] blink_cnt_reg;
    reg blink;

    always @(posedge clk, posedge rst) begin
        if (rst) begin
            blink_cnt_reg <= 0;
            blink     <= 1'b0;
        end else begin
            if (blink_cnt_reg == BLINK_COUNT - 1) begin
                blink_cnt_reg <= 0;
                blink     <= ~blink;
            end else begin
                blink_cnt_reg <= blink_cnt_reg + 1;
            end
        end
    end

   
    assign w_hide_watch = ~w_ds_sel[2] & sw_set_mode & blink & (w_ds_sel[1] == sel_pos);
    assign w_hide_stopwatch = ~w_ds_sel[2] & (w_ds_sel[1] ? hide_hi : hide_lo);

    assign w_mux_blank = ((sw_stopwatch == 1'b0) ? w_hide_watch : w_hide_stopwatch) ? 4'hf : w_mux_out;

    bcd U_BCD (
        .bin     (w_mux_blank),
        .fnd_font(fnd_font)
    );

endmodule

// Frame rate 200Hz 그대로 사용 (800Hz)
// 8개로 바뀌면서 100Hz -> 400Hz 3200Hz
module clk_div_3200hz (
    input clk,
    input rst,
    output reg o_clk_3200hz
);

    /* 기존 800hz일 때
    // 1_000_000 → 125_000 => 62500씩 나눠갖기
    // 1MHz → 800Hz
    */

    /* 1600hz로 변경 후:
    // 1_000_000 → 62_500 => 31250씩 나눠갖기
    // 1MHz → 1600Hz
    */

    parameter F_COUNT = 15_625;

    reg [$clog2(F_COUNT)-1:0] counter_reg;


    always @(posedge clk, posedge rst) begin
        if (rst) begin
            counter_reg <= 0;
            o_clk_3200hz <= 1'b0;
        end else begin
            counter_reg <= counter_reg + 1;
            if (counter_reg == (15_625 - 1)) begin 
                counter_reg <= 0;  
                o_clk_3200hz <= ~o_clk_3200hz;  
            end
        end
    end

endmodule

module counter_8 (
    input clk,
    input rst,
    output [2:0] ds_sel
);

    reg [2:0] counter_reg;

    assign ds_sel = counter_reg;

    always @(posedge clk, posedge rst) begin  
        if (rst) begin
            counter_reg <= 3'b000;    
        end else begin
            counter_reg <= counter_reg + 1;
        end

    end

endmodule

module decoder_2x4 (
    input [1:0] ds_sel,
    output reg [3:0] fnd_com
);
    always @(ds_sel) begin
        case (ds_sel)
            2'b00: fnd_com = 4'b1110;
            2'b01: fnd_com = 4'b1101;
            2'b10: fnd_com = 4'b1011;
            2'b11: fnd_com = 4'b0111;
        endcase
    end

endmodule

module dot_comparator (
    input [6:0] msec,
    output dot_onoff
);
    // 50 ~ 99 : 1'b1 (dot off)
    //  0 ~ 49 : 1'b0  (dot on)
    assign dot_onoff = (msec >= 50) ? 1'b1 : 1'b0;

endmodule

module mux_2x1 (
    input sel,
    input [3:0] in0,
    input [3:0] in1,
    output [3:0] mux_out
);

    assign mux_out = (sel) ? in1 : in0;

endmodule


module mux_8x1 (
    input [2:0] sel,
    input [3:0] in0,
    input [3:0] in1,
    input [3:0] in2,
    input [3:0] in3,
    input [3:0] in4,
    input [3:0] in5,
    input [3:0] in6,
    input [3:0] in7,
    output reg [3:0] mux_out
);

   
    always @(*) begin  
        
        case (sel)
            3'b000: mux_out = in0;
            3'b001: mux_out = in1;
            3'b010: mux_out = in2;
            3'b011: mux_out = in3;
            3'b100: mux_out = in4;
            3'b101: mux_out = in5;
            3'b110: mux_out = in6;
            3'b111: mux_out = in7;
            default:
            mux_out = in0; 
        endcase
    end

endmodule

module bcd (
    input [3:0] bin,
    output reg [7:0] fnd_font
);

    always @(bin) begin
        case (bin)  // 감시 대상 bin
            4'b0000: fnd_font = 8'hc0;
            4'b0001: fnd_font = 8'hf9;
            4'b0010: fnd_font = 8'ha4;
            4'b0011: fnd_font = 8'hb0;
            4'b0100: fnd_font = 8'h99;
            4'b0101: fnd_font = 8'h92;
            4'b0110: fnd_font = 8'h82;
            4'b0111: fnd_font = 8'hf8;
            4'b1000: fnd_font = 8'h80;
            4'b1001: fnd_font = 8'h90;
            4'b1010: fnd_font = 8'h88;
            4'b1011: fnd_font = 8'h83;
            4'b1100: fnd_font = 8'hc6;
            4'b1101: fnd_font = 8'ha1;
            4'b1110: fnd_font = 8'h7f;  // 0111_1111: segment dot only on
            4'b1111: fnd_font = 8'hff;  // 1111_1111: segment all off
            default: fnd_font = 8'hff;
        endcase
    end

endmodule

module digit_splitter #(
    parameter BIT_WIDTH = 7

) (
    input [BIT_WIDTH-1:0] dsin,
    output [3:0] ds1,  // digit 1
    output [3:0] ds10,  // digit 10
    output [3:0] ds100,  // digit 100
    output [3:0] ds1000  // digit 1000
);

    // Modulo 연산자 %
    // 510
    assign ds1  = dsin % 10;
    assign ds10 = (dsin / 10) % 10;

endmodule