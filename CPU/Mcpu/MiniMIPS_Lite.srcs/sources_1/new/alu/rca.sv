`timescale 1ns/1ps
module rca(
    input [31 : 0] A,
    input [31 : 0] B,
    input C_in,
    output [31 : 0] S,
    output C_out
    );

    logic [32:0] C;
    assign C[0] = C_in;

    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : gen_fa
            fulladder adder(
                .A(A[i]),
                .B(B[i]),
                .C_in(C[i]),
                .C_out(C[i+1]),
                .S(S[i])
            );
        end
    endgenerate

    assign C_out = C[32];

endmodule
