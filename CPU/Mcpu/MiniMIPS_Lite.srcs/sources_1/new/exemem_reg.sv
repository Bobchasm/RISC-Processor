`timescale 1ns/1ps
module exemem_reg
    import pipeline_types::*;
    (input logic clk, rst_n, push,
    input logic pop, accepted, output logic sent,
    input memory_stage_t d,
    output memory_stage_t q);
    memory_stage_t stage;
    assign q = stage;
    always_ff @(posedge clk) begin
        if (!rst_n) stage <= '0;
        else if (push) stage <= d;
        else if (pop) stage.valid <= 0;

        // A completed transfer can be replaced in the same cycle.
        if (!rst_n || push || pop) sent <= 0;
        else if (accepted) sent <= 1;
    end
endmodule
