# Set lab4_view in the Vivado Tcl Console before sourcing this file.
set lab4_root [file normalize [file join [file dirname [info script]] ../..]]
set core_scope /tb_core_predict_wait/test
switch -- $lab4_view {
    hazards {
        set signals {clk cpu/load_use cpu/ex_advance d_rsp_valid retire retire_pc retire_data}
    }
    delay {
        set signals {clk cpu/if_pc cpu/ex_target cpu/redirect retire retire_pc retire_instr retire_rd retire_data}
    }
    rom_access {
        set signals {clk i_req_valid i_req_ready i_req_addr d_req_valid d_req_ready d_req_addr memory/d_reads_rom d_rsp_valid}
    }
    uart {
        set signals {clk rxd txd switches led dut/d_req_valid dut/d_req_ready dut/d_req_addr}
    }
    default {error "Choose hazards, delay, rom_access, or uart"}
}
if {$lab4_view eq "uart"} {
    set wave_scope /tb_soc
    set wave_path [file join $lab4_root out soc sort soc_sim.wdb]
} else {
    set wave_scope $core_scope
    set wave_path [file join $lab4_root out core predict-wait $lab4_view core.wdb]
}
open_wave_database $wave_path
create_wave_config
foreach signal $signals {
    add_wave -radix hex $wave_scope/$signal
}