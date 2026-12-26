`timescale 1ns/1ps
module fulladder(
    input  A,
    input  B,
    input  C_in,
    output C_out,
    output S
    );
    assign S = A ^ B ^ C_in;
    assign C_out = (A & B) | (B & C_in) | (A & C_in);
endmodule
