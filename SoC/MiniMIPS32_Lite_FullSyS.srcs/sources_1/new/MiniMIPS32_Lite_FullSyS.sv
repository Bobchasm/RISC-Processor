`timescale 1ns/1ps
module MiniMIPS32_Lite_FullSyS #(parameter BIG_ENDIAN = 1, PREDICT = 1) (
    input logic clk, locked, rxd,
    input logic [31:0] sw_1, sw_2,
    input logic [7:0] btn,
    output logic txd,
    output logic [31:0] led,
    output logic [3:0] seg_cs,
    output logic [7:0] seg_data
);
    (* ASYNC_REG = "TRUE" *) logic [1:0] reset_sync = 0;
    always_ff @(posedge clk or negedge locked) begin
        if (!locked) reset_sync <= 0;
        else reset_sync <= {reset_sync[0], 1'b1};
    end

      // A synchronous final stage prevents asynchronous changes on RAM enables.
    logic system_ready = 0;
    always_ff @(posedge clk) system_ready <= reset_sync[1];
    mips_soc #(
        .CLK_HZ(50000000), .BIG_ENDIAN(BIG_ENDIAN), .PREDICT(PREDICT)
    ) system (
        .clk(clk), .rst_n(system_ready), .rxd(rxd), .txd(txd),
        .switches(sw_1), .led(led), .halted(), .fault()
    );

    assign seg_cs = 4'hf;
    assign seg_data = 8'hff;
endmodule