set part xc7a35tcpg236-1
foreach variant {flat pipe} {
    set dir build/$variant
    file mkdir $dir
    create_project -in_memory -part $part
    read_verilog -sv rtl/checksum.sv
    read_xdc constraints/core.xdc
    synth_design -mode out_of_context -top checksum -part $part -generic PIPE=[expr {$variant eq "pipe"}]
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
        set path [get_timing_paths -delay_type $delay -max_paths 1]
        puts $fp "$delay [get_property SLACK $path] [get_property STARTPOINT_PIN $path] [get_property ENDPOINT_PIN $path]"
    }
    close $fp
    close_project
}
