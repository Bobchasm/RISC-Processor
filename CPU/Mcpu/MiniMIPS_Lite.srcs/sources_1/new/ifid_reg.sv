`timescale 1ns/1ps
// Keep the successor with its delay slot across a stalled decode stage.
module ifid_reg (
    input logic clk, rst_n, consume, discard, rsp_fire, pending_stale, rsp_error,
    input logic [31:0] pending_pc, pending_next, rsp_data,
    output logic valid, error,
    output logic [31:0] pc, instr, successor
);
    always_ff @(posedge clk) begin
        if (!rst_n) valid <= 0;
        else begin
            if (consume || discard) valid <= 0;
            if (rsp_fire && !pending_stale && !discard) begin
                valid <= 1;
                pc <= pending_pc;
                instr <= rsp_data;
                successor <= pending_next;
                error <= rsp_error;
            end
        end
    end
endmodule
