export DESIGN_NAME = checksum_tree
export PLATFORM = nangate45
# Avoid long, wide M8 signal detours on this small block.
override export MAX_ROUTING_LAYER = metal6
export VERILOG_FILES = /lab/rtl/checksum_tree.sv
export SDC_FILE = /lab/asic/core.sdc
export CORE_UTILIZATION = 40
export CORE_ASPECT_RATIO = 1
export CORE_MARGIN = 5
export PLACE_DENSITY_LB_ADDON = 0.15
export TNS_END_PERCENT = 100
export SYNTH_REPEATABLE_BUILD = 1
