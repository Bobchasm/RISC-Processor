module tb_core #(parameter WAIT_STATES = 0, parameter PREDICT = 0);
    logic clk = 0;
    always #5 clk = ~clk;
    logic rst_n = 0;
    logic i_req_valid, i_req_ready, i_rsp_valid, i_rsp_ready, i_rsp_error;
    logic d_req_valid, d_req_ready, d_req_write, d_rsp_valid, d_rsp_ready, d_rsp_error;
    logic [31:0] i_req_addr, i_rsp_data, d_req_addr, d_req_data, d_rsp_data;
    logic [3:0] d_req_mask;
    logic retire, retire_write, halted, fault;
    logic [31:0] retire_pc, retire_instr, retire_data;
    logic [4:0] retire_rd;
    integer trace_fd, cycles = 0, retired = 0, stores = 0;

    logic accept_i, accept_d, mem_i_ready, mem_d_ready;
    integer branches = 0, redirects = 0, contention = 0;
    assign accept_i = !WAIT_STATES || cycles % 7 >= 3;
    assign accept_d = !WAIT_STATES || cycles % 11 >= 6;
    assign i_req_ready = accept_i && mem_i_ready;
    assign d_req_ready = accept_d && mem_d_ready;
    MiniMIPS32_Lite #(.TEST_MODE(1), .PREDICT(PREDICT)) cpu (.*);
    mips_memory memory (
        .i_req_valid(i_req_valid && accept_i), .i_req_ready(mem_i_ready),
        .d_req_valid(d_req_valid && accept_d), .d_req_ready(mem_d_ready), .*
    );

    assert property (@(posedge clk) disable iff (!rst_n)
        i_req_valid && !i_req_ready |=> i_req_valid && $stable(i_req_addr))
        else $fatal(1, "Unstable fetch request under backpressure");
    assert property (@(posedge clk) disable iff (!rst_n)
        d_req_valid && !d_req_ready |=> d_req_valid &&
        $stable({d_req_addr, d_req_write, d_req_data, d_req_mask}))
        else $fatal(1, "Unstable data request under backpressure");

    initial begin
        #1;
        trace_fd = $fopen("actual.trace", "w");
        if (!trace_fd) $fatal(1, "Cannot open actual.trace");
        repeat (4) @(negedge clk);
        rst_n = 1;
    end

    always @(posedge clk) if (rst_n) begin
        if (cpu.ex_advance && cpu.ex_conditional && !cpu.ex_error) begin
            branches++;
            if (cpu.redirect) redirects++;
        end
        if (memory.d_reads_rom && i_req_valid) contention++;
        cycles++;
        if (d_req_valid && d_req_ready && d_req_write) begin
            stores++;
            $display("STORE %08x %x %08x", d_req_addr, d_req_mask, d_req_data);
        end
        if (retire) begin
            retired++;
            $display("RETIRE %08x %08x %b %02x %08x", retire_pc, retire_instr, retire_write, retire_rd, retire_data);
            if (retire_write && !(retire_instr[31:26] == 0 && retire_instr[5:0] == 9))
                $fdisplay(trace_fd, "PC = 0x%08x, wb_rf_wnum = 0x%02x, wb_rf_wdata = 0x%08x",
                          retire_pc, retire_rd, retire_data);
        end
        if (fault) $fatal(1, "CPU fault after %0d cycles, i=%08x d=%08x", cycles, i_req_addr, d_req_addr);
        if (retire && retire_instr == 32'h4a000000) begin
            $display("PASS cycles=%0d retired=%0d stores=%0d branches=%0d misses=%0d contention=%0d", cycles, retired, stores, branches, redirects, contention);
            $fclose(trace_fd);
            $finish;
        end
        if (cycles == 30000) $fatal(1, "Cycle limit exceeded");
    end
endmodule

module tb_core_wait;
    tb_core #(.WAIT_STATES(1)) test();
endmodule

module tb_core_predict;
    tb_core #(.PREDICT(1)) test();
endmodule

module tb_core_predict_wait;
    tb_core #(.WAIT_STATES(1), .PREDICT(1)) test();
endmodule