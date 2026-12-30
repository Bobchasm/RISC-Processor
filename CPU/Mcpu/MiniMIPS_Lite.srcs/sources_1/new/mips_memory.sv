`timescale 1ns/1ps
/** Registered access to distributed ROM and RAM with data-port priority on ROM reads. */
module mips_memory #(
    parameter WORDS = 16384
) (
    input logic clk, rst_n,
    input logic i_req_valid,
    output logic i_req_ready,
    input logic [31:0] i_req_addr,
    output logic i_rsp_valid,
    input logic i_rsp_ready,
    output logic [31:0] i_rsp_data,
    output logic i_rsp_error,
    input logic d_req_valid,
    output logic d_req_ready,
    input logic [31:0] d_req_addr, d_req_data,
    input logic [3:0] d_req_mask,
    input logic d_req_write,
    output logic d_rsp_valid,
    input logic d_rsp_ready,
    output logic [31:0] d_rsp_data,
    output logic d_rsp_error
);
    localparam INDEX_BITS = $clog2(WORDS);
    logic d_rom, d_ram, i_rom, d_fire, i_fire, d_reads_rom;
    logic [INDEX_BITS-1:0] rom_index, ram_index;
    logic [31:0] ram_q;
    logic d_from_rom;

    assign i_rom = i_req_addr[31:16] == 16'h8000 && i_req_addr[1:0] == 0 &&
                   i_req_addr[15:2] < WORDS;
    assign d_rom = d_req_addr[31:16] == 16'h8000 && d_req_addr[15:2] < WORDS;
    assign d_ram = d_req_addr[31:16] == 16'h8001 && d_req_addr[15:2] < WORDS;
    assign d_req_ready = !d_rsp_valid || d_rsp_ready;
    assign d_fire = d_req_valid && d_req_ready;
    // A held fetch response owns the shared ROM output until it is consumed.
    assign d_reads_rom = d_fire && d_rom && !d_req_write;
    assign i_req_ready = (!i_rsp_valid || i_rsp_ready) && !d_reads_rom &&
                         !(d_rsp_valid && d_from_rom && !d_rsp_ready);
    assign i_fire = i_req_valid && i_req_ready;
    assign rom_index = d_reads_rom ? d_req_addr[INDEX_BITS+1:2] : i_req_addr[INDEX_BITS+1:2];
    assign ram_index = d_req_addr[INDEX_BITS+1:2];

    // COE stores bytes in ascending address order. ID handles fetches;
    // the data port also reads ROM strings and needs a little-endian word.
    function automatic logic [31:0] swap_bytes(input logic [31:0] word);
        return {word[7:0], word[15:8], word[23:16], word[31:24]};
    endfunction

    logic [31:0] i_rom_q, d_rom_q;
    wire ram_we = rst_n && d_fire && d_ram && d_req_write;
    `ifdef BLOCK_STORAGE
    // The IP-generated MIF has identical byte order in both implementations.
    // Separate read enables retain a stalled fetch across a data-port read.
    (* rom_style = "block" *) logic [31:0] rom [0:WORDS-1];
    (* ram_style = "block" *) logic [31:0] ram [0:WORDS-1];
    initial begin
        $readmemb("rom_init.mem", rom);
        $readmemb("ram_init.mem", ram);
    end
    logic [31:0] stored_word;
    wire [31:0] write_word = swap_bytes(d_req_data);
    always_ff @(posedge clk) begin
        if (i_fire && i_rom) i_rom_q <= rom[rom_index];
        if (d_reads_rom) d_rom_q <= swap_bytes(rom[rom_index]);
        if (d_fire && d_ram) begin
            if (!d_req_write) stored_word <= ram[ram_index];
            for (int lane = 0; lane < 4; lane++)
                if (ram_we && d_req_mask[3-lane])
                    ram[ram_index][8*lane +: 8] <= write_word[8*lane +: 8];
        end
    end
    assign ram_q = swap_bytes(stored_word);
`else
    logic [31:0] rom_data, ram_data, merged;
    wire [31:0] old_word = swap_bytes(ram_data);
    for (genvar lane = 0; lane < 4; lane++) begin : merge_bytes
        assign merged[8*lane +: 8] = d_req_mask[lane] ?
            d_req_data[8*lane +: 8] : old_word[8*lane +: 8];
    end

    inst_rom inst_rom0 (.a(rom_index), .spo(rom_data));
    data_ram data_ram0 (
        .clk(clk), .we(ram_we), .a(ram_index), .d(swap_bytes(merged)), .spo(ram_data)
    );

    // Capture each response separately so MEM can use ROM while IF stalls.
    always_ff @(posedge clk) begin
        if (i_fire && i_rom) i_rom_q <= rom_data;
        if (d_reads_rom) d_rom_q <= swap_bytes(rom_data);
        if (d_fire && d_ram && !d_req_write) ram_q <= old_word;
    end
`endif
    assign i_rsp_data = i_rom_q;
    assign d_rsp_data = d_from_rom ? d_rom_q : ram_q;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            i_rsp_valid <= 0;
            d_rsp_valid <= 0;
            d_from_rom <= 0;
        end else begin
            if (i_rsp_ready) i_rsp_valid <= 0;
            if (d_rsp_ready) d_rsp_valid <= 0;
            if (i_fire) begin
                i_rsp_valid <= 1;
                i_rsp_error <= !i_rom;
            end
            if (d_fire) begin
                d_rsp_valid <= 1;
                d_rsp_error <= !(d_ram || (d_rom && !d_req_write));
                d_from_rom <= d_rom;
            end
        end
    end
endmodule
