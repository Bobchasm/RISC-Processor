`timescale 1ns/1ps
`include "mips_ops.svh"

/** In-order five-stage core with precise retirement and a single outstanding data access. */
module MiniMIPS32_Lite #(parameter TEST_MODE = 0, parameter BIG_ENDIAN = 0, parameter PREDICT = 0) (
    input logic clk, rst_n,
    output logic i_req_valid,
    input logic i_req_ready,
    output logic [31:0] i_req_addr,
    input logic i_rsp_valid,
    output logic i_rsp_ready,
    input logic [31:0] i_rsp_data,
    input logic i_rsp_error,
    output logic d_req_valid,
    input logic d_req_ready,
    output logic [31:0] d_req_addr, d_req_data,
    output logic [3:0] d_req_mask,
    output logic d_req_write,
    input logic d_rsp_valid,
    output logic d_rsp_ready,
    input logic [31:0] d_rsp_data,
    input logic d_rsp_error,
    output logic retire, retire_write,
    output logic [31:0] retire_pc, retire_instr, retire_data,
    output logic [4:0] retire_rd,
    output logic halted, fault
);
    import pipeline_types::*;
    execute_stage_t ex;
    memory_stage_t mem;
    writeback_stage_t wb;

    logic if_valid, if_pop, if_error;
    logic [31:0] if_pc, if_instr, raw_instr, if_successor, lookup_pc;
    logic id_rs_used, id_rt_used, id_write;
    logic [4:0] id_rs, id_rt, id_rd, id_op;
    logic [31:0] id_imm, id_a, id_b;
    logic [31:0] ex_a, ex_b, ex_value, ex_target;
    logic ex_control, ex_conditional, ex_taken, ex_error, ex_advance, redirect;
    logic mem_access, mem_store, mem_unaligned, mem_sent, mem_done, mem_error;
    logic [31:0] load_value, mem_value;
    logic mem_writes, load_use, stop_fetch;

    logic predict_taken;
    logic [31:0] predict_target;
    if (PREDICT) begin : branch_prediction
        mips_predictor predictor (
            .clk(clk), .rst_n(rst_n), .lookup_pc(lookup_pc),
            .predict_taken(predict_taken), .predict_target(predict_target),
            .train(ex_advance && ex_conditional && !ex_error), .train_taken(ex_taken),
            .train_pc(ex.pc), .train_target(ex.pc + 32'd4 + (ex.immediate << 2))
        );
    end else begin : sequential_fetch
        assign predict_taken = 0;
        assign predict_target = 0;
    end

    if_stage fetch (
        .clk(clk), .rst_n(rst_n), .stop(stop_fetch), .redirect(redirect),
        .redirect_pc(ex_target), .lookup_pc(lookup_pc), .lookup_sequential(),
        .predict(predict_taken), .predict_pc(predict_target),
        .req_valid(i_req_valid), .req_ready(i_req_ready), .req_addr(i_req_addr),
        .rsp_valid(i_rsp_valid), .rsp_ready(i_rsp_ready), .rsp_data(i_rsp_data), .rsp_error(i_rsp_error),
        .valid(if_valid), .consume(if_pop), .pc(if_pc), .instr(raw_instr),
        .successor(if_successor), .error(if_error)
    );
    id_stage #(.TEST_MODE(TEST_MODE)) decode (
        .id_inst_i(raw_instr), .instr(if_instr), .rs(id_rs), .rt(id_rt), .rd(id_rd), .uses_rs(id_rs_used),
        .uses_rt(id_rt_used), .write_reg(id_write), .op(id_op), .immediate(id_imm)
    );
    regfile registers (
        .clk(clk), .rst_n(rst_n), .write_en(retire_write), .rd(wb.rd), .write_data(wb.data),
        .rs(id_rs), .rt(id_rt), .rs_data(id_a), .rt_data(id_b)
    );
    exe_stage execute (
        .op(ex.op), .pc(ex.pc), .instr(ex.instr), .rs_data(ex_a), .rt_data(ex_b),
        .immediate(ex.immediate), .result(ex_value), .target(ex_target),
        .control_flow(ex_control), .conditional(ex_conditional), .taken(ex_taken)
    );
    mem_stage #(.BIG_ENDIAN(BIG_ENDIAN)) lanes (
        .op(mem.op), .address(mem.result), .store_data(mem.store_data), .read_word(d_rsp_data),
        .access(mem_access), .store(mem_store), .unaligned(mem_unaligned),
        .write_word(d_req_data), .load_value(load_value), .write_mask(d_req_mask)
    );

    wb_stage writeback (.wb(wb), .*);

    assign d_req_valid = mem.valid && mem_access && !mem_sent && !mem.error && !mem_unaligned;
    assign d_req_addr = mem.result;
    assign d_req_write = mem_store;
    assign d_rsp_ready = mem.valid && mem_sent;
    assign mem_done = mem.valid && (!mem_access || mem.error || mem_unaligned ||
                                    (d_rsp_ready && d_rsp_valid));
    assign mem_error = mem_done && (mem.error || mem_unaligned ||
                                   (d_rsp_ready && d_rsp_valid && d_rsp_error));
    assign mem_value = mem_access ? load_value : mem.result;
    assign mem_writes = mem_done && !mem_access && !mem_error && mem.write_reg && mem.rd != 0;
    // Register a load in WB before forwarding it to EX to split the BRAM-to-ALU path.
    assign load_use = mem.valid && mem_access && !mem_store && mem.rd != 0 &&
                      (mem.rd == ex.rs || mem.rd == ex.rt);

    /** Select the newest available producer, with the held EX operand as fallback. */
    function automatic logic [31:0] forwarded(input logic [31:0] operand,
                                              input logic mem_match, wb_match,
                                              input logic [31:0] newest, older);
        if (mem_match) return newest;
        if (wb_match) return older;
        return operand;
    endfunction

    assign ex_a = forwarded(ex.a, mem_writes && mem.rd == ex.rs, retire_write && wb.rd == ex.rs,
                            mem.result, wb.data);
    assign ex_b = forwarded(ex.b, mem_writes && mem.rd == ex.rt, retire_write && wb.rd == ex.rt,
                            mem.result, wb.data);
    assign ex_error = ex.error || ex.op == `OP_BAD || (ex.op == `OP_JALR && ex_target[1:0] != 0);
    assign ex_advance = ex.valid && (!mem.valid || mem_done) && !mem_error && !load_use &&
                        (!ex_control || ex_error || if_valid);
    assign if_pop = if_valid && !halted && !stop_fetch && (!ex.valid || ex_advance) && !mem_error;
    assign redirect = ex_advance && ex_control && !ex_error && if_successor != ex_target;
    assign stop_fetch = halted || mem_error ||
                        (ex_advance && (ex_error || ex.op == `OP_STOP)) ||
                        (mem.valid && (mem.error || mem.op == `OP_STOP));

    // A held instruction must capture WB data before the producer retires.
    execute_stage_t decoded;
    memory_stage_t executed;
    writeback_stage_t completed;
    assign decoded = {1'b1, if_error, id_write, id_op, id_rs_used ? id_rs : 5'b0,
                      id_rt_used ? id_rt : 5'b0, id_rd, if_pc, if_instr, id_imm, id_a, id_b};
    assign executed = {1'b1, ex_error, ex.write_reg, ex.op, ex.rd, ex.pc, ex.instr, ex_value, ex_b};
    assign completed = {1'b1, mem.write_reg, mem.rd, mem.pc, mem.instr, mem_value};

    idexe_reg decode_pipe (
        .clk(clk), .rst_n(rst_n), .flush(mem_error), .push(if_pop), .pop(ex_advance),
        .bypass(retire_write), .rd(wb.rd), .data(wb.data), .d(decoded), .q(ex)
    );
    exemem_reg execute_pipe (
        .clk(clk), .rst_n(rst_n), .push(ex_advance), .pop(mem_done),
        .accepted(d_req_valid && d_req_ready), .sent(mem_sent), .d(executed), .q(mem)
    );
    memwb_reg memory_pipe (
        .clk(clk), .rst_n(rst_n), .push(mem_done && !mem_error), .d(completed), .q(wb)
    );

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            halted <= 0;
            fault <= 0;
        end else if (mem_done && (mem_error || mem.op == `OP_STOP)) begin
            halted <= 1;
            fault <= mem_error;
        end
    end
endmodule
