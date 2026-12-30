// Pin-compatible distributed memory models for batch XSim runs.
// Use the same COE files as the IPs, including whitespace-separated words.
module coe_image #(parameter IMAGE = "inst.coe") ();
    logic [31:0] words [0:16383];
    integer fd, count, status;
    reg [1023:0] header;
    initial begin
        fd = $fopen(IMAGE, "r");
        if (!fd) $fatal(1, "Missing %s", IMAGE);
        status = $fgets(header, fd);
        status = $fgets(header, fd);
        for (int i = 0; i < 16384; i++) words[i] = 0;
        count = 0;
        while (!$feof(fd)) begin
            logic [31:0] value;
            status = $fscanf(fd, "%h", value);
            if (status == 1) begin
                if (count >= 16384) $fatal(1, "Image too large");
                words[count] = value;
                count++;
            end else if (!$feof(fd)) $fatal(1, "Invalid COE word");
        end
        if (count == 0) $fatal(1, "Empty image");
        $fclose(fd);
    end
endmodule

module inst_rom(input logic [13:0] a, output logic [31:0] spo);
    coe_image image();
    assign spo = image.words[a];
endmodule

module data_ram(input logic clk, we, input logic [13:0] a,
                input logic [31:0] d, output logic [31:0] spo);
    coe_image #(.IMAGE("data.coe")) image();
    assign spo = image.words[a];
    always @(posedge clk) if (we) image.words[a] <= d;
endmodule