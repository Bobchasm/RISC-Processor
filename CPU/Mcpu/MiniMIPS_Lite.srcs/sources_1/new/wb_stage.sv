`timescale 1ns/1ps
module wb_stage (
    input pipeline_types::writeback_stage_t wb,
    output logic retire, retire_write,
    output logic [31:0] retire_pc, retire_instr, retire_data,
    output logic [4:0] retire_rd
);
    assign retire = wb.valid;
    assign retire_pc = wb.pc;
    assign retire_instr = wb.instr;
    assign retire_rd = wb.rd;
    assign retire_data = wb.data;
    assign retire_write = wb.valid && wb.write_reg && wb.rd != 0;

endmodule
