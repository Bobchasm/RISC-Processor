`timescale 1ns/1ps
module idexe_reg
    import pipeline_types::*;
    (input logic clk, rst_n, push,
    input logic flush, pop, bypass, input logic [4:0] rd, input logic [31:0] data,
    input execute_stage_t d,
    output execute_stage_t q);
    execute_stage_t stage;
    assign q = stage;
    always_ff @(posedge clk) begin
        if (!rst_n || flush) stage <= '0;
        else if (push) stage <= d;
        else if (pop) stage.valid <= 0;
        else if (bypass && stage.valid) begin
            if (rd == stage.rs) stage.a <= data;
            if (rd == stage.rt) stage.b <= data;
        end
    end
endmodule
