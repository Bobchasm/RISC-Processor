`timescale 1ns/1ps
/** UART and GPIO registers. Side effects occur once, on request acceptance. */
module mips_io #(parameter CLK_HZ = 50000000, BAUD = 9600) (
    input logic clk, rst_n, rxd,
    output logic txd,
    input logic [31:0] switches,
    output logic [31:0] led,
    input logic req_valid,
    output logic req_ready,
    input logic [31:0] req_addr, req_data,
    input logic [3:0] req_mask,
    input logic req_write,
    output logic rsp_valid,
    input logic rsp_ready,
    output logic [31:0] rsp_data,
    output logic rsp_error
);
    localparam UART_DATA   = 32'hbfd003f8;
    localparam UART_STATUS = 32'hbfd003fc;
    localparam LED_WORD    = 32'hbfd00400;
    localparam SWITCH_WORD = 32'hbfd00404;
    logic [31:0] address, switch_meta, switch_sync;
    logic [7:0] rx_data, rx_buffer;
    logic rx_ready, rx_full, read_rx, tx_busy, tx_start, fire;
    logic tx_write;

    assign address = {req_addr[31:2], 2'b00};
    assign tx_write = req_write && address == UART_DATA && req_mask[0];
    assign req_ready = (!rsp_valid || rsp_ready) && (!tx_write || !tx_busy);
    assign fire = req_valid && req_ready;
    assign tx_start = rst_n && fire && tx_write;
    assign read_rx = fire && !req_write && req_addr == UART_DATA;

    async_transmitter #(.ClkFrequency(CLK_HZ), .Baud(BAUD)) tx (
        .clk(clk), .rst_n(rst_n), .TxD_start(tx_start), .TxD_data(req_data[7:0]),
        .TxD(txd), .TxD_busy(tx_busy)
    );
    async_receiver #(.ClkFrequency(CLK_HZ), .Baud(BAUD)) rx (
        .clk(clk), .rst_n(rst_n), .RxD(rxd), .RxD_data_ready(rx_ready),
        .RxD_clear(rx_ready), .RxD_data(rx_data)
    );

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            switch_meta <= 0;
            switch_sync <= 0;
            led <= 0;
            rsp_valid <= 0;
            rx_full <= 0;
            rx_buffer <= 0;
        end else begin
            switch_meta <= switches;
            switch_sync <= switch_meta;
            if (read_rx) rx_full <= 0;
            if (rx_ready && (!rx_full || read_rx)) begin
                rx_buffer <= rx_data;
                rx_full <= 1;
            end
            if (rsp_ready) rsp_valid <= 0;
            if (fire) begin
                rsp_valid <= 1;
                rsp_error <= 0;
                rsp_data <= 0;
                case (address)
                    UART_DATA: rsp_data <= {24'b0, rx_buffer};
                    UART_STATUS: begin
                        rsp_data <= {30'b0, rx_full, !tx_busy};
                        rsp_error <= req_write;
                    end
                    LED_WORD: begin
                        rsp_data <= led;
                        for (int lane = 0; lane < 4; lane++)
                            if (req_write && req_mask[lane])
                                led[8*lane +: 8] <= req_data[8*lane +: 8];
                    end
                    SWITCH_WORD: begin
                        rsp_data <= switch_sync;
                        rsp_error <= req_write;
                    end
                    default: rsp_error <= 1;
                endcase
            end
        end
    end
endmodule