file mkdir build/board
read_verilog -sv {rtl/checksum.sv rtl/basys3.sv}
read_xdc constraints/basys3.xdc
synth_design -top basys3 -part xc7a35tcpg236-1
opt_design
place_design
phys_opt_design
route_design
report_timing_summary -file build/board/timing.rpt
foreach delay {max min} {
    if {[get_property SLACK [get_timing_paths -delay_type $delay]] < 0} {
        error "Board timing failed ($delay)"
    }
}
write_bitstream -force build/board/selftest.bit
