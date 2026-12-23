`timescale 1ns / 1ps

module timer_control_unit (
    input clk,
    input rst,
    input timer_mode,    // sw[15]
    input sw_set_mode,   // sw[2]
    input timer_zero,    
    input btn_run_stop,  // btnR 
    input btn_left,      // btnL 
    input btn_up,        // btnU 
    input btn_down,      // btnD 
    output reg run_stop,
    output reg clear,
    output reg up_pulse,
    output reg down_pulse,
    output reg sel_front,  
    output reg hide_hi,    // 앞 2자리
    output reg hide_lo     // 뒷 2자리
);

    parameter ST_STOP  = 3'b000,
              ST_RUN   = 3'b001,
              ST_UP    = 3'b010,
              ST_DOWN  = 3'b011,
              ST_LEFT  = 3'b100,
              ST_RIGHT = 3'b101,
              ST_CLEAR = 3'b110;

    reg [2:0] c_state, n_state;

    // 점멸
    parameter BLINK_COUNT = 25_000_000;
    reg [$clog2(BLINK_COUNT)-1:0] blink_cnt;
    reg blink_phase;

    always @(posedge clk, posedge rst) begin
        if (rst) begin
            blink_cnt   <= 0;
            blink_phase <= 1'b0;
        end else begin
            if (blink_cnt == BLINK_COUNT - 1) begin
                blink_cnt   <= 0;
                blink_phase <= ~blink_phase;
            end else begin
                blink_cnt <= blink_cnt + 1;
            end
        end
    end


    // State Register
    always @(posedge clk, posedge rst) begin
        if (rst) begin
            c_state   <= ST_STOP;
            sel_front <= 1'b0;  
        end else begin
            c_state <= n_state;
            if (!timer_mode)              sel_front <= 1'b0; 
            else if (c_state == ST_LEFT)  sel_front <= 1'b1;
            else if (c_state == ST_RIGHT) sel_front <= 1'b0;
        end
    end

    // Next State & Output Combinational Logic
    always @(*) begin
        n_state    = c_state;
        run_stop   = 1'b0;
        clear      = 1'b0;
        up_pulse   = 1'b0;
        down_pulse = 1'b0;


        if (!timer_mode) begin
            n_state = ST_STOP;
            clear   = 1'b1;
        end else begin
            case (c_state)
                ST_STOP: begin
                    if (!sw_set_mode) begin
                        // 타이머 동작 모드
                        if (btn_run_stop == 1'b1 && timer_zero == 1'b0) begin
                            n_state = ST_RUN;
                        end else if (btn_left == 1'b1) begin
                            n_state = ST_CLEAR;
                        end
                    end else begin
                        // 시간 설정 모드
                        if (btn_left == 1'b1) begin
                            n_state = ST_LEFT;  // 앞 2자리
                        end else if (btn_run_stop == 1'b1) begin
                            n_state = ST_RIGHT;  // 뒷 2자리
                        end else if (btn_up == 1'b1) begin
                            n_state = ST_UP;
                        end else if (btn_down == 1'b1) begin
                            n_state = ST_DOWN;
                        end
                    end
                end

                ST_RUN: begin
                    run_stop = 1'b1;
                    if (btn_run_stop == 1'b1 || sw_set_mode == 1'b1 || timer_zero == 1'b1) begin
                        n_state = ST_STOP;
                    end
                end

                ST_CLEAR: begin
                    clear   = 1'b1;
                    n_state = ST_STOP;  
                end

                ST_UP: begin
                    up_pulse = 1'b1;
                    n_state  = ST_STOP;  
                end

                ST_DOWN: begin
                    down_pulse = 1'b1;
                    n_state    = ST_STOP;  
                end

                ST_LEFT: begin
                    n_state = ST_STOP;
                end

                ST_RIGHT: begin
                    n_state = ST_STOP;
                end

                default: n_state = ST_STOP;
            endcase
        end
    end

    // 설정 모드: 선택된 자리가 깜빡임
    always @(*) begin
        hide_hi = 1'b0;
        hide_lo = 1'b0;
        if (timer_mode && sw_set_mode) begin
            if (sel_front) hide_hi = blink_phase;
            else           hide_lo = blink_phase;
        end
    end

endmodule
