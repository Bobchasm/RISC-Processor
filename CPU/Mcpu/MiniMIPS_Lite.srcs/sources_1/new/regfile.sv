`timescale 1ns/1ps
/** Two asynchronous reads with write-through for a same-cycle WB/ID dependency. */
module regfile (
    input logic clk, rst_n, write_en,
    input logic [4:0] rs, rt, rd,
    input logic [31:0] write_data,
    output logic [31:0] rs_data, rt_data
);
    logic [31:0] regs [1:31];

    always_ff @(posedge clk) begin
        if (!rst_n)
            for (int i = 1; i <= 31; i++) regs[i] <= 0;
        else if (write_en && rd != 0)
            regs[rd] <= write_data;
    end

    assign rs_data = rs == 0 ? 32'b0 : write_en && rs == rd ? write_data : regs[rs];
    assign rt_data = rt == 0 ? 32'b0 : write_en && rt == rd ? write_data : regs[rt];
endmodule
