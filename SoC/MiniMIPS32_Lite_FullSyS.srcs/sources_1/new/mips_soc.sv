`timescale 1ns/1ps
/** Connect the Harvard core to registered memory ports and mapped peripherals. */
module mips_soc #(
    parameter CLK_HZ = 50000000,
    parameter BAUD = 9600,
    parameter TEST_MODE = 0,
    parameter BIG_ENDIAN = 0, parameter PREDICT = 0
) (
    input logic clk, rst_n, rxd,
    output logic txd,
    input logic [31:0] switches,
    output logic [31:0] led,
    output logic halted, fault
);
    logic i_req_valid, i_req_ready, i_rsp_valid, i_rsp_ready, i_rsp_error;
    logic d_req_valid, d_req_ready, d_req_write, d_rsp_valid, d_rsp_ready, d_rsp_error;
    logic [31:0] i_req_addr, i_rsp_data, d_req_addr, d_req_data, d_rsp_data;
    logic [3:0] d_req_mask;
    logic retire, retire_write;
    logic [31:0] retire_pc, retire_instr, retire_data;
    logic [4:0] retire_rd;

    logic route_io, selected_io, io_req_ready, mem_req_ready;
    logic io_rsp_valid, io_rsp_error, mem_rsp_valid, mem_rsp_error;
    logic [31:0] io_rsp_data, mem_rsp_data;
    assign route_io = d_req_addr[31:12] == 20'hbfd00;
    assign d_req_ready = route_io ? io_req_ready : mem_req_ready;
    assign d_rsp_valid = selected_io ? io_rsp_valid : mem_rsp_valid;
    assign d_rsp_data = selected_io ? io_rsp_data : mem_rsp_data;
    assign d_rsp_error = selected_io ? io_rsp_error : mem_rsp_error;

    always_ff @(posedge clk) begin
        if (!rst_n) selected_io <= 0;
        else if (d_req_valid && d_req_ready) selected_io <= route_io;
    end

    MiniMIPS32_Lite #(.TEST_MODE(TEST_MODE), .BIG_ENDIAN(BIG_ENDIAN), .PREDICT(PREDICT)) core (.*);
    mips_memory memory (
        .clk(clk), .rst_n(rst_n),
        .i_req_valid(i_req_valid), .i_req_ready(i_req_ready), .i_req_addr(i_req_addr),
        .i_rsp_valid(i_rsp_valid), .i_rsp_ready(i_rsp_ready), .i_rsp_data(i_rsp_data),
        .i_rsp_error(i_rsp_error),
        .d_req_valid(d_req_valid && !route_io), .d_req_ready(mem_req_ready),
        .d_req_addr(d_req_addr), .d_req_data(d_req_data), .d_req_mask(d_req_mask),
        .d_req_write(d_req_write), .d_rsp_valid(mem_rsp_valid),
        .d_rsp_ready(d_rsp_ready && !selected_io), .d_rsp_data(mem_rsp_data),
        .d_rsp_error(mem_rsp_error)
    );
    mips_io #(.CLK_HZ(CLK_HZ), .BAUD(BAUD)) peripherals (
        .clk(clk), .rst_n(rst_n), .rxd(rxd), .txd(txd), .switches(switches), .led(led),
        .req_valid(d_req_valid && route_io), .req_ready(io_req_ready),
        .req_addr(d_req_addr), .req_data(d_req_data), .req_mask(d_req_mask),
        .req_write(d_req_write), .rsp_valid(io_rsp_valid),
        .rsp_ready(d_rsp_ready && selected_io), .rsp_data(io_rsp_data), .rsp_error(io_rsp_error)
    );
endmodule