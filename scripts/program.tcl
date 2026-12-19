# SRAM only. Refuse ambiguous targets or other FPGA types.
open_hw_manager
connect_hw_server -allow_non_jtag
set targets [get_hw_targets]
if {[llength $targets] != 1} {error "Connect exactly one JTAG target"}
current_hw_target [lindex $targets 0]
open_hw_target
set devices [get_hw_devices]
if {[llength $devices] != 1} {error "Expected one FPGA"}
set dev [lindex $devices 0]
if {[get_property PART $dev] ne "xc7a35t"} {error "Expected xc7a35t"}
current_hw_device $dev
if {![llength $argv]} {
    set_property PROGRAM.FILE [file normalize build/fast/selftest.bit] $dev
    program_hw_devices $dev
} elseif {$argv ne "status"} {
    error "Use status for read-only inspection"
}
refresh_hw_device $dev
foreach prop [list_property $dev] {
    if {[regexp {DONE|EOS|PROGRAMMED|CONFIG_STATUS$} $prop]} {
        puts "$prop [get_property $prop $dev]"
    }
}
close_hw_target
disconnect_hw_server
close_hw_manager
