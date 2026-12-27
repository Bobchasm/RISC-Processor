`timescale 1ns/1ps
`include "mips_ops.svh"

/** Select ALU operands and compute the architectural successor of the delay slot. */
module exe_stage (
    input logic [4:0] op,
    input logic [31:0] pc, instr, rs_data, rt_data, immediate,
    output logic [31:0] result, target,
    output logic control_flow, conditional, taken
);
    logic [31:0] a, b, alu_result;
    logic [3:0] aluop;
    always_comb begin
        a = rs_data;
        b = rt_data;
        aluop = 4'hb;
        case (op)
            `OP_ADDIU, `OP_LW, `OP_LB, `OP_SW, `OP_SB: b = immediate;
            `OP_ADD: aluop = 4'ha;
            `OP_AND: aluop = 4'h0;
            `OP_OR: aluop = 4'h1;
            `OP_XOR: aluop = 4'h2;
            `OP_ORI: begin aluop = 4'h1; b = immediate; end
            `OP_ANDI: begin aluop = 4'h0; b = immediate; end
            `OP_SLL: begin aluop = 4'h5; a = rt_data; b = {27'b0, instr[10:6]}; end
            `OP_SRLV: begin aluop = 4'h6; a = rt_data; b = rs_data; end
            default: begin end
        endcase
    end

    alu #(.ENABLE_MULTIPLY(0)) datapath_alu (
        .A(a), .B(b), .aluop(aluop), .alures(alu_result), .ZF(), .OF()
    );

    assign conditional = op == `OP_BEQ || op == `OP_BNE;
    assign taken = op == `OP_BEQ ? rs_data == rt_data : rs_data != rt_data;
    assign control_flow = conditional || op == `OP_JALR;
    assign target = op == `OP_JALR ? rs_data :
                    taken ? pc + 32'd4 + (immediate << 2) : pc + 32'd8;
    assign result = op == `OP_JALR ? pc + 32'd8 :
                    op == `OP_LUI ? {instr[15:0], 16'b0} : alu_result;
endmodule
