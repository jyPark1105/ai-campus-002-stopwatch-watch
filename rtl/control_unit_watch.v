`timescale 1ns / 1ps

// ============================================================
// control_unit_watch
//  - set_mode (sw[2]) == 1 일 때만 버튼 동작
//      btn_right : 하위 2자리 선택 (sel_pos = 0)
//      btn_left  : 상위 2자리 선택 (sel_pos = 1)
//      btn_up    : 선택된 자리 +1 pulse
//      btn_down  : 선택된 자리 -1 pulse
//  - 어떤 값을 바꿀지는 "현재 화면 + 선택 위치"로 결정
//      watch는 sw[1] == 0 이 hour/min 화면 → page = ~sw_display_mode
//
//      target = {page, sel_pos}
//        2'b00 : msec (sec/msec 화면, 하위)
//        2'b01 : sec  (sec/msec 화면, 상위)
//        2'b10 : min  (hour/min 화면, 하위)
//        2'b11 : hour (hour/min 화면, 상위)
// ============================================================
module control_unit_watch (
    input clk,
    input rst,
    input sw_display_mode,  // sw[1]
    input sw_set_mode,      // sw[2]
    input btn_right,
    input btn_left,
    input btn_up,
    input btn_down,
    output sel_pos,
    output reg [3:0] inc,   // one-hot {hour, min, sec, msec}
    output reg [3:0] dec    // one-hot {hour, min, sec, msec}
);

    // 선택 위치 State
    parameter LOWER = 1'b0, UPPER = 1'b1;
    reg sel_reg, sel_next;

    assign sel_pos = sel_reg;

    // 현재 화면(page) + 선택 위치 → 수정 대상
    wire [1:0] w_target = {sw_display_mode, sel_reg};

    // SL
    always @(posedge clk, posedge rst) begin
        if (rst) begin
            sel_reg <= LOWER;  // 초기: 하위 2자리 선택
        end else begin
            sel_reg <= sel_next;
        end
    end

    // next / output CL
    always @(*) begin
        // 초기값 설정
        sel_next = sel_reg;  // 전상태 유지
        inc      = 4'b0000;
        dec      = 4'b0000;

        // 시간 설정 모드일 때만 버튼 반영
        if (sw_set_mode) begin
            if (btn_right) begin
                sel_next = LOWER;
            end else if (btn_left) begin
                sel_next = UPPER;
            end else if (btn_up) begin
                inc = 4'b0001 << w_target;
            end else if (btn_down) begin
                dec = 4'b0001 << w_target;
            end
        end
    end

endmodule
