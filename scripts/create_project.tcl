# Run with Vivado in batch mode or source this file from the Tcl console.
set root [file normalize [file join [file dirname [info script]] ..]]
set project_dir [file join $root build UART_Multiplier]
create_project UART_Multiplier $project_dir -part xc7a35tcpg236-1
set_property target_language VHDL [current_project]
# Keep the standalone multipliers available even though the board uses a shared core.
set_property source_mgmt_mode None [current_project]
set modules {
    array_multiplier booth_multiplier nikhilam_sutra_multiplier urdhva_triyagbhayam_multiplier
    arithmetic_unit debouncer ieee754_multiplier lcd_controller led_controller
    multi_algorithm_multiplier combined_multiplier uart_rx uart_tx uart_transceiver
}
foreach module $modules {
    add_files -fileset sources_1 -norecurse [file join $root rtl $module.vhd]
}
add_files -fileset constrs_1 -norecurse [file join $root constraints basys3_constraints.xdc]
add_files -fileset sim_1 -norecurse [glob -directory [file join $root tb] *.vhd]
set_property top uart_transceiver [get_filesets sources_1]
set_property top tb_booth_multiplier [get_filesets sim_1]
puts "Created [file join $project_dir UART_Multiplier.xpr]"
