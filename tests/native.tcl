# Run from the repository root with Vivado batch mode. Work on a disposable
# project copy so generated IP products never overwrite checked-in templates.
set root [pwd]
set name [lindex $argv 0]
if {$name eq ""} {set name mixed_integration}
set images [file join $root TEMU mips_sc test_output]
set dir [file join $root out native $name]
file mkdir $dir
set project [file join $root CPU Mcpu MiniMIPS_Lite]
file copy -force $project.xpr $dir/MiniMIPS_Lite.xpr
foreach folder {sources_1/new sim_1/new} {
    file mkdir $dir/MiniMIPS_Lite.srcs/$folder
    foreach item [glob $project.srcs/$folder/*] {
        file copy -force $item $dir/MiniMIPS_Lite.srcs/$folder/
    }
}
foreach ip {clkdiv inst_rom data_ram} {
    set sub sources_1/ip/$ip
    file mkdir $dir/MiniMIPS_Lite.srcs/$sub
    file copy -force $project.srcs/$sub/$ip.xci $dir/MiniMIPS_Lite.srcs/$sub/
}
cd $dir
open_project MiniMIPS_Lite.xpr
foreach {ip segment} {inst_rom inst data_ram data} {
    set_property CONFIG.coefficient_file [file join $images ${name}_$segment.coe] [get_ips $ip]
}
set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
launch_simulation
run all
close_sim
set fd [open MiniMIPS_Lite.sim/sim_1/behav/xsim/simulate.log r]
set log [read $fd]
close $fd
if {![regexp {TEMU trap at} $log]} {error "Program did not reach TEMU trap"}
set actual {}
foreach line [split $log "\n"] {
    if {[regexp {^reference: (.*)$} $line -> record]} {lappend actual $record}
}
set fd [open [file join $images ${name}_golden_trace.txt] r]
set golden [string trim [read $fd]]
close $fd
if {[join $actual "\n"] ne $golden} {error "Writeback mismatch: $name"}
puts "PASS $name [llength $actual] writes"
close_project
