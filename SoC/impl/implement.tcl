# Implement the SoC with virtual I/O to measure logic utilization and CPU timing.
set root [file normalize [file join [file dirname [info script]] ../..]]
set soc [file join $root SoC]
set images [file normalize [lindex $argv 0]]
set predict [lindex $argv 1]
source [file join $soc impl sources.tcl]
read_xdc [file join $soc impl core_clock.xdc]
synth_design -top mips_soc -part xc7z020clg400-1 -mode out_of_context -include_dirs $rtl \
    -verilog_define $defines -generic [list BIG_ENDIAN=$big PREDICT=$predict]
write_checkpoint -force synth.dcp
write_verilog -force -mode funcsim synth_funcsim.v
report_utilization -file synth-utilization.rpt
opt_design
place_design
route_design
write_checkpoint -force routed.dcp
report_utilization -file routed-utilization.rpt
report_timing_summary -file timing.rpt
report_drc -file drc.rpt