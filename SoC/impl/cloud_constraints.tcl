# The shell and clock wizard checkpoints are linked as netlists. Restore the
# template's clock and scoped IP exceptions before placement and routing.
set shell_cell design_1_i/cg_fpga_0/inst
set ip_sources [file join $template ip design_1_cg_fpga_0_0 src]
set fclk [get_pins [format {%s/processing_system7_0/inst/PS7_i/FCLKCLK[0]} $shell_cell]]
create_clock -name clk_fpga_0 -period 10.000 $fclk
set_input_jitter [get_clocks clk_fpga_0] 0.3

foreach {instance ip} {
    cg_axi_uartlite_0 cg_fpga_full_cg_axi_uartlite_0_0
    cg_fpga_axi_gpio_i1 cg_fpga_full_cg_fpga_axi_gpio_i1_0
    cg_fpga_axi_gpio_i2 cg_fpga_full_cg_fpga_axi_gpio_i2_0
    cg_axi_vdma_0 cg_fpga_full_axi_vdma_0_0
    rst_ps7_0_100M cg_fpga_full_rst_ps7_0_100M_0
} {
    read_xdc -cells [list $shell_cell/$instance] [file join $ip_sources $ip ${ip}.xdc]
}

# Vivado derives the 50 MHz clock from the MMCM and its 100 MHz input.
set cpu_clocks [get_clocks -of_objects [get_pins design_1_i/clk_wiz_0/clk_out1]]
if {[llength $cpu_clocks] != 1 || abs([get_property PERIOD $cpu_clocks] - 20.0) > 0.001} {
    error "Expected one derived 50 MHz CPU clock. Found: $cpu_clocks"
}