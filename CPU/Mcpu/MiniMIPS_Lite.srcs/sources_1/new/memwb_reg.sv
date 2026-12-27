`timescale 1ns/1ps
module memwb_reg
    import pipeline_types::*;
    (input logic clk, rst_n, push,

    input writeback_stage_t d,
    output writeback_stage_t q);
    writeback_stage_t stage;
    assign q = stage;
    always_ff @(posedge clk) begin
        if (!rst_n) stage <= '0;
        else if (push) stage <= d;
        else stage.valid <= 0;
    end
endmodule
