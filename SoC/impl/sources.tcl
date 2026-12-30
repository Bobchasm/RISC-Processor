# Keep the vendor IP configuration local to each build.
set rtl [file join $root CPU Mcpu MiniMIPS_Lite.srcs sources_1 new]
set sys [file join $soc MiniMIPS32_Lite_FullSyS.srcs sources_1 new]
set big [expr {[file tail $images] eq "course"}]
set_part xc7z020clg400-1
set storage [lindex $argv 2]
set defines [list IMAGE_BIG_ENDIAN=$big ENABLE_PREDICTION=$predict]
if {$storage eq "block"} {lappend defines BLOCK_STORAGE}
foreach {name image} {inst_rom inst.coe data_ram data.coe} {
    set ipdir [file normalize [file join ip [clock seconds] $name]]
    file mkdir $ipdir
    file copy -force [file join $sys .. ip $name $name.xci] $ipdir/
    read_ip $ipdir/$name.xci
    set_property CONFIG.coefficient_file [file join $images $image] [get_ips $name]
    set_property generate_synth_checkpoint 0 [get_files $name.xci]
    generate_target all [get_ips $name]
    if {$storage eq "block"} {
        # Pad the unused address range with the IP default value.
        set fd [open $ipdir/$name.mif r]
        set words [split [string trim [read $fd]] "\n"]
        close $fd
        if {[llength $words] > 16384} {error "Oversized image"}
        set file [expr {$name eq "inst_rom" ? "rom_init.mem" : "ram_init.mem"}]
        set fd [open $file w]
        puts $fd [join $words "\n"]
        puts -nonewline $fd [string repeat "00000000000000000000000000000000\n" [expr {16384-[llength $words]}]]
        close $fd
        remove_files [get_files $name.xci]
    }
}
set sources [list [file join $rtl pipeline_types.sv]]
foreach path [glob -directory $rtl *.sv] {
    if {[file tail $path] ni {pipeline_types.sv MiniMIPS32_Lite_FullSyS.sv}} {
        lappend sources $path
    }
}
lappend sources {*}[glob -directory [file join $rtl alu] *.sv]
lappend sources {*}[glob -directory $sys *.sv]
read_verilog -sv $sources