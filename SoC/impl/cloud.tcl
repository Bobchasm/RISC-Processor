# Reuse the cloud shell wiring and the two synthesized vendor IP checkpoints.
set root [file normalize [file join [file dirname [info script]] ../..]]

set soc [file join $root SoC]
set template [file join $soc MiniMIPS32_Lite_FullSyS.srcs sources_1 bd design_1]
set cache [file join $soc MiniMIPS32_Lite_FullSyS.cache ip 2018.3]
set images [file normalize [lindex $argv 0]]
set predict [lindex $argv 1]
if {$predict ni {0 1}} {error "Expected image directory and prediction flag (0/1)"}
foreach image {inst.coe data.coe} {
    if {![file exists [file join $images $image]]} {error "Missing $image in $images"}
}
source [file join $soc impl sources.tcl]
read_verilog [file join $sys top.v]
set shell [list [file join $template hdl design_1_wrapper.v] \
    [file join $template synth design_1.v] \
    [file join $template ip design_1_top_0_0 synth design_1_top_0_0.v]]
foreach ip {design_1_cg_fpga_0_0 design_1_clk_wiz_0_0} {
    lappend shell [file join $template ip $ip ${ip}_stub.v]
}
read_verilog $shell
synth_design -top design_1_wrapper -part xc7z020clg400-1 -flatten_hierarchy none \
    -include_dirs $rtl -verilog_define $defines
read_checkpoint -cell design_1_i/cg_fpga_0 \
    [lindex [glob -directory $cache */design_1_cg_fpga_0_0.dcp] 0]
read_checkpoint -cell design_1_i/clk_wiz_0 \
    [lindex [glob -directory $cache */design_1_clk_wiz_0_0.dcp] 0]
source [file join $soc impl cloud_constraints.tcl]
write_checkpoint -force synth.dcp
opt_design
place_design
phys_opt_design
route_design
write_checkpoint -force routed.dcp
report_utilization -file utilization.rpt
report_timing_summary -file timing.rpt
report_drc -file drc.rpt
foreach delay {max min} {
    set path [get_timing_paths -quiet -delay_type $delay -max_paths 1]
    if {[llength $path] != 1 || [get_property SLACK $path] < 0} {
        error "Cloud timing check failed ($delay). See timing.rpt."
    }
}
if {[llength [get_drc_violations -quiet -filter {NAME =~ REQP-1839*}]]} {
    error "Asynchronous control on block RAM"
}
write_bitstream -force cloud.bit