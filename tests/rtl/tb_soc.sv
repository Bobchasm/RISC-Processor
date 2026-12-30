module tb_soc #(parameter COURSE = 0, parameter BOARD_RATE = 0);
    timeunit 1ns;
    timeprecision 1ps;
`ifdef SOC_NETLIST
    localparam BIT_CLOCKS = 5208;
`else
    localparam BIT_CLOCKS = BOARD_RATE ? 5208 : 128;
`endif
    logic clk = 0;
    always #10 clk = ~clk;
    logic rst_n = 0, rxd = 1, txd;
    logic [31:0] switches = 0, led;
    logic halted, fault;
    int cycles = 0;
    byte received[$];
    byte captured;
    string transcript = "";

`ifdef SOC_NETLIST
    mips_soc dut (.*);
`else
    mips_soc #(.CLK_HZ(BOARD_RATE ? 50000000 : 1228800), .BAUD(9600), .BIG_ENDIAN(COURSE), .PREDICT(1)) dut (.*);
`endif

    always @(posedge clk) if (rst_n) begin
        cycles++;
        if (fault) $fatal(1, "Processor fault after %0d cycles", cycles);
        if (cycles == 5000000) $fatal(1, "Timeout, UART transcript: %s", transcript);
    end

    // Sample at the centers of the serial frame, independent of the UART RTL.
    initial forever begin
        @(negedge txd);
        repeat (BIT_CLOCKS + BIT_CLOCKS/2) @(negedge clk);
        for (int bit_index = 0; bit_index < 8; bit_index++) begin
            captured[bit_index] = txd;
            repeat (BIT_CLOCKS) @(negedge clk);
        end
        if (txd !== 1) $fatal(1, "Invalid TX stop bit");
        received.push_back(captured);
        transcript = {transcript, captured};
        $display("TX %02x", captured);
    end

    task automatic send_byte(input byte value);
        @(negedge clk);
        rxd = 0;
        repeat (BIT_CLOCKS) @(negedge clk);
        for (int i = 0; i < 8; i++) begin
            rxd = value[i];
            repeat (BIT_CLOCKS) @(negedge clk);
        end
        rxd = 1;
        repeat (BIT_CLOCKS) @(negedge clk);
        $display("RX injected %02x at cycle %0d", value, cycles);
    endtask

    task automatic expect_byte(input byte expected);
        byte value;
        while (received.size() == 0) @(posedge clk);
        value = received.pop_front();
        if (value !== expected) $fatal(1, "TX expected %02x, got %02x", expected, value);
    endtask

    task automatic expect_text(input string expected);
        for (int i = 0; i < expected.len(); i++) expect_byte(expected[i]);
    endtask

    task automatic wait_for_text(input string expected);
        int latest;
        do begin
            @(posedge clk);
            latest = transcript.len() - expected.len();
        end while (latest < 0 || transcript.substr(latest, transcript.len()-1) != expected);
    endtask

    initial begin
        #1;
        repeat (20) @(negedge clk);
        rst_n = 1;
`ifdef SOC_NETLIST
        expect_byte("R");
        if (led !== 0) $fatal(1, "Incorrect LED reset state %08x", led);
`else
        if (COURSE) begin
            wait_for_text("Fib Finish.");
            repeat (12*BIT_CLOCKS) @(negedge clk);
            send_byte("T");
            wait_for_text("All PASS!");
        end else begin
            expect_byte("R");
            send_byte("d"); send_byte("b"); send_byte("c"); send_byte("a");
            send_byte("A"); send_byte("0"); send_byte("z"); send_byte("9");
            expect_text("09Aabcdz:AE");
            expect_byte(10);
            if (led !== 32'h1ae) $fatal(1, "Incorrect ascending LED signature %08x", led);
            expect_byte("R");
            switches = 1;
            send_byte(8'h80); send_byte(8'h00); send_byte(8'hff); send_byte(8'h80);
            send_byte(8'h01); send_byte(8'hfe); send_byte(8'h01); send_byte(8'h00);
            expect_byte(8'hff); expect_byte(8'hfe); expect_byte(8'h80); expect_byte(8'h80);
            expect_byte(8'h01); expect_byte(8'h01); expect_byte(8'h00); expect_byte(8'h00);
            expect_text(":FF");
            expect_byte(10);
            if (led !== 32'h1ff) $fatal(1, "Incorrect descending LED signature %08x", led);
            expect_byte("R");
        end
`endif
        $display("PASS UART/GPIO cycles=%0d", cycles);
        $finish;
    end
endmodule

module tb_course;
    tb_soc #(.COURSE(1)) test();
endmodule

module tb_soc_board_rate;
    tb_soc #(.BOARD_RATE(1)) test();
endmodule

module tb_course_board_rate;
    tb_soc #(.COURSE(1), .BOARD_RATE(1)) test();
endmodule