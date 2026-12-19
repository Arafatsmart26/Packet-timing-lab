file mkdir build/fast
read_verilog -sv {rtl/checksum_tree.sv rtl/fast_test.sv board/fast_top.sv}
read_xdc constraints/basys3.xdc
synth_design -top fast_top -part xc7a35tcpg236-1
# Only the first synchronizer input sees asynchronous MMCM lock.
set first [get_pins {lock_sync_reg[0]/D}]
if {[llength $first] != 1} {error "Lock synchronizer missing"}
set_false_path -to $first
opt_design
place_design
phys_opt_design
route_design
report_clocks -file build/fast/clocks.rpt
report_timing_summary -report_unconstrained -file build/fast/timing.rpt
report_utilization -file build/fast/utilization.rpt
report_route_status -file build/fast/route.rpt
write_checkpoint -force build/fast/routed.dcp
foreach delay {max min} {
    set path [get_timing_paths -delay_type $delay]
    if {[get_property SLACK $path] < 0} {error "Board timing failed ($delay)"}
}
write_bitstream -force build/fast/selftest.bit
