# Isolate internal paths from the unplaced interface in out-of-context mode.
foreach variant {flat pipe tree} {
    set dir build/$variant
    open_checkpoint $dir/routed.dcp
    set regs [all_registers]
    foreach delay {max min} {
        report_timing -from $regs -to $regs -delay_type $delay -max_paths 5 -file $dir/internal_$delay.rpt
    }
    close_design
}
