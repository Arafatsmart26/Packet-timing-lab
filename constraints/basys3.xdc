# Digilent Basys 3 rev B
set_property -dict {PACKAGE_PIN W5 IOSTANDARD LVCMOS33} [get_ports clk]
set_property -dict {PACKAGE_PIN U16 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN E19 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
create_clock -name board -period 10.000 [get_ports clk]
# Human-visible indicators have no external capture clock.
set_false_path -to [get_ports {led[*]}]
