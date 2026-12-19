# Closing a clock-route antenna violation

The same [six-cycle checksum tree](../rtl/checksum_tree.sv) used on the FPGA was synthesized with Yosys and implemented with OpenROAD. The [final GDS](../results/asic/checksum_tree.gds) opens in KLayout with a single top cell named `checksum_tree` measuring 125.23 × 125.23 µm.

## Experiment

The [floorplan](../asic/config.mk) targets 40% core utilization with a 5 µm margin. The [timing constraints](../asic/core.sdc) use a 2 ns period, 50 ps uncertainty and explicit minimum and maximum I/O budgets. This is a standalone educational block using the Nangate45 library. The FPGA and ASIC clocks, routing resources, I/O models and power assumptions differ.

| Post-route measurement | [Baseline](https://github.com/Arafatsmart26/packet-timing-lab/actions/runs/50555035658) | [M6 limit](https://github.com/Arafatsmart26/packet-timing-lab/actions/runs/50555426678) |
|---|---:|---:|
| Worst setup slack | +1.279 ns | +1.284 ns |
| Worst hold slack | +18.95 ps | +24.19 ps |
| Setup clock skew | 56.30 ps | 55.44 ps |
| Routed wire length | 24,218 µm | 24,196 µm |
| Standard-cell utilization | 42.74% | 42.74% |
| Estimated total power | 4.602 mW | 4.594 mW |
| KLayout markers | 1 | 0 |

## Diagnosis and fix

1. **Check the geometry independently.** The baseline generated GDS and passed timing. KLayout's XML report contained one `METAL8_ANTENNA` item. Its conductor area of 21.6 µm² divided by 0.04125 µm² of gate area gave 523.64, above the rule limit of 300. Excess metal connected to a small gate can accumulate damaging charge during fabrication.
2. **Trace the marker to a net.** The marker extended from x = 0.695 to 1.095 µm and y = 61.47 to 115.47 µm. In the DEF, the clock route ran along x = 1790 database units at 2000 units per µm. That puts its centerline at 0.895 µm, directly inside the marker. It connects the clock port to `clkbuf_0_clk`.
3. **Change the routing constraint.** Limit routing to M6 while keeping RTL, floorplan, clock target and rule deck fixed. The resulting DEF has no M8 route segments. Both detailed routing and the final KLayout check report zero violations. This block had enough routing capacity for the change. A denser block might need a local fix.
4. **Prevent regression.** The [CI check](../asic/check.py) parses actual XML items, requires nonnegative setup and hold slack and checks the flow's final equivalence result. Running it against the baseline correctly fails. The original process exit code alone missed the marker.

## Physical evidence

| Standard-cell placement | Estimated IR drop |
|:---:|:---:|
| ![OpenROAD placement](../results/asic/final_placement.webp) | ![OpenROAD IR drop](../results/asic/final_ir_drop.webp) |

Clock tree synthesis reported 626 sinks and 83 leaf buffers. The final standard-cell area was 5,571.1 µm². Estimated worst VDD drop was 3.64 mV. Both setup and hold total negative slack were zero. Hold has only about 24 ps of margin under the modeled conditions.

The [metrics](../results/asic/metrics.json) come from the final reports. Power and IR drop are model estimates. The bundled educational checks do not establish foundry signoff, multi-corner closure, LVS or silicon operation.

## Reproduce

From the repository root on Linux with Docker and Python 3, run the following commands. The [OpenROAD flow](https://openroad-flow-scripts.readthedocs.io/en/latest/user/DockerShell.html) image is pinned by digest.

```sh
bash asic/run.sh
python3 scripts/asic_results.py build/asic --save
```

Open `build/asic/results/nangate45/checksum_tree/base/6_final.gds` in KLayout. The parallel logs and reports directories contain the timing, power, equivalence and geometry reports. To reproduce the original issue, use commit `d981c7a` in a separate checkout and inspect the XML rather than relying on CI status.

The generated layout incorporates standard cells from the [ORFS Nangate45 platform](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/tree/master/flow/platforms/nangate45). Its [platform license](../results/asic/Nangate45-LICENSE.txt) is included.
