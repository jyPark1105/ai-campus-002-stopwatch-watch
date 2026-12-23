`timescale 1ns / 1ps

module btn_debounce(
    input clk,
    input rst,
    input i_btn,
    output o_btn
);

    reg [7:0] q_reg;
    wire debounce;  // debounced signal, wire and8_out;
    reg edge_reg;   // Edge detect signal
    
    // clk div : 100MHz → 1MHz → 1kHz
    // parameter F_COUNT = 100; original
    parameter F_COUNT = 100_000;
    reg [$clog2(F_COUNT) - 1 : 0] counter_reg;
    reg clk_1mhz;

    // shift register의 clk?
    always @(posedge clk, posedge rst) begin
        if (rst) begin
            counter_reg <= 0;
            clk_1mhz <= 1'b0;
        end else begin
            counter_reg <= counter_reg + 1;
            if (counter_reg == F_COUNT - 1) begin   // 99일 때 tick 발생 (0 ~ 99)
                clk_1mhz <= 1'b1;
                counter_reg <= 0;
            end else begin
                clk_1mhz <= 1'b0;
            end
        end
    end

    // 8-bit Shift Register : SIPO
    // clk_div 없을 때: always @(posedge clk, posedge rst) begin
    always @(posedge clk_1mhz, posedge rst) begin
        if (rst) begin
            q_reg = 8'h00;
        end else begin
            // q_reg의 {MSB q_reg[7]: 입력 데이터 1-bit, q_reg[6:0]: q_reg의 나머지 bit들}
            q_reg <= {i_btn, q_reg[7:1]};
        end
    end

    // 8-input AND gate
    assign debounce = &q_reg;

    // Edge detection 진행
    always @(posedge clk, posedge rst) begin
        if (rst) begin
            edge_reg <= 1'b0;
        end else begin
            edge_reg <= debounce;
        end
    end

    assign o_btn = ~edge_reg & debounce;

endmodule
