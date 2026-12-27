`timescale 1ns/1ps
/** Buffer one decoded fetch, with independent request and response flow control. */
module if_stage (
    input logic clk, rst_n, stop, redirect,
    input logic [31:0] redirect_pc,
    output logic [31:0] lookup_pc,
    output logic lookup_sequential,
    input logic predict,
    input logic [31:0] predict_pc,
    output logic req_valid,
    input logic req_ready,
    output logic [31:0] req_addr,
    input logic rsp_valid,
    output logic rsp_ready,
    input logic [31:0] rsp_data,
    input logic rsp_error,
    output logic valid,
    input logic consume,
    output logic [31:0] pc, instr, successor,
    output logic error
);
    logic [31:0] next_pc, previous_pc, offered_pc, offered_next;
    logic [31:0] pending_pc, pending_next, request_next;
    logic previous_valid, held, held_stale, pending, pending_stale;
    logic req_fire, rsp_fire, discard;

    assign lookup_pc = next_pc - 32'd4;
    assign lookup_sequential = previous_valid && previous_pc == lookup_pc;
    assign req_valid = held || (!discard && (!pending || rsp_fire));
    assign req_addr = held ? offered_pc : next_pc;
    assign request_next = held ? offered_next : predict && lookup_sequential ? predict_pc : next_pc + 32'd4;
    assign rsp_ready = pending && (!valid || consume || pending_stale || redirect || stop);
    assign req_fire = req_valid && req_ready;
    assign rsp_fire = rsp_valid && rsp_ready;
    assign discard = redirect || stop;

    ifid_reg buffer_reg (.*);

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            next_pc <= 32'h80000000;
            previous_valid <= 0;
            held <= 0;
            held_stale <= 0;
            pending <= 0;
            pending_stale <= 0;
        end else begin
            if (req_valid && !req_ready) begin
                held <= 1;
                held_stale <= discard || (held && held_stale);
                offered_pc <= req_addr;
                offered_next <= request_next;
            end
            if (rsp_fire) pending <= 0;
            if (discard && pending) pending_stale <= 1;
            if (req_fire) begin
                held <= 0;
                pending <= 1;
                pending_stale <= discard || (held && held_stale);
                pending_pc <= req_addr;
                pending_next <= request_next;
                if (!discard && !(held && held_stale)) begin
                    next_pc <= request_next;
                    previous_valid <= 1;
                    previous_pc <= req_addr;
                end
            end
            if (redirect) begin
                next_pc <= redirect_pc;
                previous_valid <= 0;
            end
        end
    end
endmodule
