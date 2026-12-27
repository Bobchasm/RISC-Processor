`timescale 1ns/1ps
package pipeline_types;
    typedef struct packed {
        logic valid, error, write_reg;
        logic [4:0] op, rs, rt, rd;
        logic [31:0] pc, instr, immediate, a, b;
    } execute_stage_t;
    typedef struct packed {
        logic valid, error, write_reg;
        logic [4:0] op, rd;
        logic [31:0] pc, instr, result, store_data;
    } memory_stage_t;
    typedef struct packed {
        logic valid, write_reg;
        logic [4:0] rd;
        logic [31:0] pc, instr, data;
    } writeback_stage_t;
endpackage
