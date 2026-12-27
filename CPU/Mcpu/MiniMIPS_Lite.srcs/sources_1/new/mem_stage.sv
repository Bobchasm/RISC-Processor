`timescale 1ns/1ps
`include "mips_ops.svh"

/** Translate byte accesses to aligned word lanes and reconstruct load results. */
module mem_stage #(parameter BIG_ENDIAN = 0) (
    input logic [4:0] op,
    input logic [31:0] address, store_data, read_word,
    output logic access, store, unaligned,
    output logic [31:0] write_word, load_value,
    output logic [3:0] write_mask
);
    // The Level1 ELF uses big-endian byte lanes. MMIO always uses bits 7:0.
    wire [1:0] lane = BIG_ENDIAN && address[31:16] != 16'hbfd0 ?
                      ~address[1:0] : address[1:0];
    logic [7:0] byte_value;
    assign access = op inside {`OP_LB, `OP_LW, `OP_SB, `OP_SW};
    assign store = op inside {`OP_SB, `OP_SW};
    assign unaligned = (op inside {`OP_LW, `OP_SW}) && address[1:0] != 0;
    assign byte_value = read_word[8 * lane +: 8];
    assign load_value = op == `OP_LB ? {{24{byte_value[7]}}, byte_value} : read_word;
    assign write_word = op == `OP_SB ? {4{store_data[7:0]}} : store_data;
    assign write_mask = op == `OP_SB ? (4'b0001 << lane) :
                        op == `OP_SW ? 4'b1111 : 4'b0000;
endmodule
