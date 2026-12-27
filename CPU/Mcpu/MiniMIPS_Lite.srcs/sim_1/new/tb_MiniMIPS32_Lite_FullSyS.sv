`timescale 1ns/1ps
module tb_MiniMIPS32_Lite_FullSyS;
    logic sys_clk = 0, sys_rst_n = 0;
    always #5 sys_clk = ~sys_clk;
    initial begin
        repeat (10) @(negedge sys_clk);
        sys_rst_n = 1;
        #1000000 $fatal(1, "CPU timeout");
    end

    MiniMIPS32_Lite_FullSyS #(.TEST_MODE(1)) SoC (
        .clk(sys_clk), .locked(sys_rst_n), .rxd(1'b1), .txd()
    );

    // Sample only completed writes; TEMU omits the jalr link event.
    always @(posedge SoC.cpu_clk) if (SoC.cpu_rst_n) begin
        if (SoC.fault) $fatal(1, "CPU fault");
        if (SoC.debug_wb_rf_wen &&
            !(SoC.retire_instr[31:26] == 0 && SoC.retire_instr[5:0] == 9))
            $display("reference: PC = 0x%08x, wb_rf_wnum = 0x%02x, wb_rf_wdata = 0x%08x",
                     SoC.debug_wb_pc, SoC.debug_wb_rf_wnum, SoC.debug_wb_rf_wdata);
        if (SoC.retire && SoC.retire_instr == 32'h4a000000) begin
            $display("TEMU trap at %08x", SoC.debug_wb_pc);
            $finish;
        end
    end
endmodule
