current_design checksum_tree
create_clock -name core -period 2.0 [get_ports clk]
set_clock_uncertainty 0.05 [get_clocks core]
set inputs [all_inputs -no_clocks]
set_input_delay -clock core -max 0.4 $inputs
set_input_delay -clock core -min 0.2 $inputs
set_output_delay -clock core -max 0.4 [all_outputs]
set_output_delay -clock core -min -0.05 [all_outputs]
set_input_transition 0.05 $inputs
set_load 5 [all_outputs]
