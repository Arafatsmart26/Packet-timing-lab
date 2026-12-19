set part xc7a35tcpg236-1
set variants {flat pipe tree}
if {[llength $argv]} {set variants $argv}
foreach variant $variants {
    if {$variant ni {flat pipe tree}} {error "Unknown variant"}
    set dir build/$variant
    file mkdir $dir
    create_project -in_memory -part $part
    read_verilog -sv {rtl/checksum.sv rtl/checksum_tree.sv}
    read_xdc constraints/core.xdc
    if {$variant eq "tree"} {
        synth_design -mode out_of_context -top checksum_tree -part $part
    } else {
        synth_design -mode out_of_context -top checksum -part $part -generic PIPE=[expr {$variant eq "pipe"}]
    }
    opt_design
    place_design
    report_design_analysis -congestion -file $dir/congestion.rpt
    phys_opt_design
    route_design
    report_route_status -file $dir/route.rpt
    report_timing_summary -delay_type min_max -report_unconstrained -file $dir/timing.rpt
    report_utilization -file $dir/utilization.rpt
    report_power -file $dir/power.rpt
    report_drc -file $dir/drc.rpt
    write_checkpoint -force $dir/routed.dcp
    set fp [open $dir/slack.txt w]
    foreach delay {max min} {
        report_timing -from [all_registers] -to [all_registers] -delay_type $delay -max_paths 5 -file $dir/internal_$delay.rpt
        set path [get_timing_paths -delay_type $delay -max_paths 1]
        puts $fp "$delay [get_property SLACK $path] [get_property STARTPOINT_PIN $path] [get_property ENDPOINT_PIN $path]"
    }
    close $fp
    close_project
}
