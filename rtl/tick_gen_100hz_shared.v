`timescale 1ns / 1ps

module tick_gen_100hz_shared (
    input      clk,
    input      rst,
    input      run_stop,
    input      clear,
    output reg o_tick     //100hz tick
);

    //100Mhz -> 100hz
    parameter F_COUNT = 100_000_000 / 100;
    reg [$clog2(F_COUNT)-1:0] counter_reg;

    always @(posedge clk, posedge rst) begin
        if (rst | clear) begin
            counter_reg <= 0;
            o_tick      <= 1'b0;
        end else begin
            if (run_stop) begin
                counter_reg <= counter_reg + 1;
                if (counter_reg == (F_COUNT - 1)) begin
                    counter_reg <= 0;
                    o_tick      <= 1'b1;
                end else begin
                    o_tick <= 1'b0;
                end
            end else begin
                // run_stop이 1이고, o_tick이 1일때 run_stop이 0으로 바뀌면,
                // 계속 o_tick이 1로 남는 경우를 해결하기 위함
                o_tick <= 1'b0;
            end
        end
    end

endmodule