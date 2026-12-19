# Test if post-route physical optimization can recover residual setup slack.
file mkdir build/refined
open_checkpoint build/pipe/routed.dcp
phys_opt_design -directive AggressiveExplore
report_timing_summary -file build/refined/timing.rpt
report_route_status -file build/refined/route.rpt
foreach delay {max min} {
    report_timing -from [all_registers] -to [all_registers] -delay_type $delay -max_paths 5 -file build/refined/internal_$delay.rpt
}
write_checkpoint -force build/refined/routed.dcp
