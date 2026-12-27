`timescale 1ns/1ps
// Clock and debug boundary shared by top.v and the XSim testbench.
module MiniMIPS32_Lite_FullSyS #(parameter TEST_MODE = 0, PREDICT = 1) (
    input logic clk, locked, rxd,
    output logic txd
);
    logic cpu_clk, cpu_rst_n, clock_locked;
    (* ASYNC_REG = "TRUE" *) logic [1:0] reset_sync = 0;
    clkdiv clocking0 (
        .clk_out(cpu_clk), .resetn(locked), .locked(clock_locked), .clk_in(clk)
    );
    always_ff @(posedge cpu_clk or negedge clock_locked) begin
        if (!clock_locked) reset_sync <= 0;
        else reset_sync <= {reset_sync[0], 1'b1};
    end
    assign cpu_rst_n = reset_sync[1];
    assign txd = 1'b1;

    logic i_req_valid, i_req_ready, i_rsp_valid, i_rsp_ready, i_rsp_error;
    logic d_req_valid, d_req_ready, d_req_write, d_rsp_valid, d_rsp_ready, d_rsp_error;
    logic [31:0] i_req_addr, i_rsp_data, d_req_addr, d_req_data, d_rsp_data;
    logic [3:0] d_req_mask;
    logic retire, debug_wb_rf_wen, halted, fault;
    logic [31:0] debug_wb_pc, retire_instr, debug_wb_rf_wdata;
    logic [4:0] debug_wb_rf_wnum;

    MiniMIPS32_Lite #(.TEST_MODE(TEST_MODE), .PREDICT(PREDICT)) MiniMIPS32_Lite0 (
        .clk(cpu_clk), .rst_n(cpu_rst_n),
        .retire_pc(debug_wb_pc), .retire_write(debug_wb_rf_wen),
        .retire_rd(debug_wb_rf_wnum), .retire_data(debug_wb_rf_wdata), .*
    );
    mips_memory memory (.clk(cpu_clk), .rst_n(cpu_rst_n), .*);
endmodule
