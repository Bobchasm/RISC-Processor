`timescale 1ns/1ps
`include "mips_ops.svh"

/** Decode instruction fields and identify the register operands consumed in EX. */
module id_stage #(parameter TEST_MODE = 0) (
    input  logic [31:0] id_inst_i,
    output logic [31:0] instr,
    output logic [4:0] rs, rt, rd,
    output logic uses_rs, uses_rt, write_reg,
    output logic [4:0] op,
    output logic [31:0] immediate
);
    // The lowest byte address occupies the first octet of a COE word.
    assign instr = {id_inst_i[7:0], id_inst_i[15:8], id_inst_i[23:16], id_inst_i[31:24]};
    always_comb begin
        rs = instr[25:21];
        rt = instr[20:16];
        rd = instr[15:11];
        immediate = {{16{instr[15]}}, instr[15:0]};
        op = `OP_BAD;
        if (instr[31:26] == 0) begin
            case (instr[5:0])
                6'h00: op = `OP_SLL;
                6'h06: op = `OP_SRLV;
                6'h09: op = `OP_JALR;
                6'h20: op = `OP_ADD;
                6'h21: op = `OP_ADDU;
                6'h24: op = `OP_AND;
                6'h25: op = `OP_OR;
                6'h26: op = `OP_XOR;
                default: op = `OP_BAD;
            endcase
        end else begin
            rd = rt;
            case (instr[31:26])
                6'h04: op = `OP_BEQ;
                6'h05: op = `OP_BNE;
                6'h09: op = `OP_ADDIU;
                6'h0c: op = `OP_ANDI;
                6'h0d: op = `OP_ORI;
                6'h0f: op = `OP_LUI;
                6'h20: op = `OP_LB;
                6'h23: op = `OP_LW;
                6'h28: op = `OP_SB;
                6'h2b: op = `OP_SW;
                default: if (TEST_MODE && instr == 32'h4a000000) op = `OP_STOP;
            endcase
        end
        uses_rs = !(op inside {`OP_BAD, `OP_STOP, `OP_LUI, `OP_SLL});
        uses_rt = op inside {`OP_SLL, `OP_SRLV, `OP_ADD, `OP_ADDU, `OP_OR,
                             `OP_AND, `OP_XOR, `OP_BEQ, `OP_BNE, `OP_SB, `OP_SW};
        write_reg = !(op inside {`OP_BAD, `OP_STOP, `OP_BEQ, `OP_BNE, `OP_SB, `OP_SW});
        if (op inside {`OP_ANDI, `OP_ORI}) immediate = {16'b0, instr[15:0]};
    end
endmodule
