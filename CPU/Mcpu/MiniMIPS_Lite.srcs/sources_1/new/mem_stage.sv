`include "mips_ops.svh"

/** Translate byte accesses to aligned word lanes and reconstruct load results. */
module mem_stage (
    input logic [4:0] op,
    input logic [31:0] address, store_data, read_word,
    output logic access, store, unaligned,
    output logic [31:0] write_word, load_value,
    output logic [3:0] write_mask
);
    logic [7:0] byte_value;
    assign access = op inside {`OP_LB, `OP_LW, `OP_SB, `OP_SW};
    assign store = op inside {`OP_SB, `OP_SW};
    assign unaligned = (op inside {`OP_LW, `OP_SW}) && address[1:0] != 0;
    assign byte_value = read_word[8 * address[1:0] +: 8];
    assign load_value = op == `OP_LB ? {{24{byte_value[7]}}, byte_value} : read_word;
    assign write_word = op == `OP_SB ? {4{store_data[7:0]}} : store_data;
    assign write_mask = op == `OP_SB ? (4'b0001 << address[1:0]) :
                        op == `OP_SW ? 4'b1111 : 4'b0000;
endmodule
