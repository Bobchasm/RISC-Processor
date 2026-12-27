`timescale 1ns/1ps
/** Direct-mapped branch target table with two-bit saturating direction counters. */
module mips_predictor (
    input logic clk, rst_n,
    input logic [31:0] lookup_pc,
    output logic predict_taken,
    output logic [31:0] predict_target,
    input logic train, train_taken,
    input logic [31:0] train_pc, train_target
);
    logic valid [0:31];
    logic [24:0] tags [0:31];
    logic [31:0] targets [0:31];
    logic [1:0] counters [0:31];
    logic [4:0] read_index, write_index;

    assign read_index = lookup_pc[6:2];
    assign write_index = train_pc[6:2];
    assign predict_taken = valid[read_index] && tags[read_index] == lookup_pc[31:7] &&
                           counters[read_index][1];
    assign predict_target = targets[read_index];

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            for (int i = 0; i < 32; i++) valid[i] <= 0;
        end else if (train) begin
            if (!valid[write_index] || tags[write_index] != train_pc[31:7]) begin
                valid[write_index] <= 1;
                tags[write_index] <= train_pc[31:7];
                counters[write_index] <= train_taken ? 2'b10 : 2'b01;
            end else if (train_taken && counters[write_index] != 2'b11) begin
                counters[write_index] <= counters[write_index] + 1'b1;
            end else if (!train_taken && counters[write_index] != 2'b00) begin
                counters[write_index] <= counters[write_index] - 1'b1;
            end
            targets[write_index] <= train_target;
        end
    end
endmodule
