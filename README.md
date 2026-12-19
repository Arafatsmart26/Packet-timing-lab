# Packet Timing Lab

How much timing margin can two pipeline boundaries recover in a 256-bit Internet checksum engine?

On an Artix-7, the extra stages improved routed setup slack by **7.434 ns** at a 5 ns target. The pipeline uses 94 more registers and 42 fewer LUTs. The separate 100 MHz Basys 3 self-test meets timing.

[Lab guide](docs/lab.md) · [Results CSV](results/comparison.csv) · [Timing excerpts](results/paths.txt) · [Simulation](https://github.com/Arafatsmart26/packet-timing-lab/actions/workflows/test.yml)

## Architecture

Each valid cycle supplies one independent 32-byte block. The core adds sixteen 16-bit words using one's-complement arithmetic, folds the carries and inverts the result. Short examples use zero padding. Packet framing, accumulation across blocks and a network interface are outside this experiment.

```text
flat   input FF → four group sums → total → fold twice & invert → output FF
pipe   input FF → four group sums → FF → total → FF → fold twice & invert → output FF
```

Both designs accept one block per cycle. The pipeline trades two extra cycles of latency for shorter combinational paths. See [checksum.sv](rtl/checksum.sv) and the [serial reference model](tb/checksum_tb.sv).

## Routed results

Vivado 2024.2, xc7a35tcpg236-1, out-of-context implementation, 200 MHz target. Slack columns below cover register-to-register paths. Positive slack means the path met its requirement.

| Design | Cycles | Setup (ns) | Hold (ns) | Logic levels | LUTs | Registers | Est. dynamic power |
|---|---:|---:|---:|---:|---:|---:|---:|
| Flat | 1 | −7.590 | +0.397 | 22 | 237 | 274 | 17 mW |
| Pipeline | 3 | −0.156 | +0.161 | 12 | 195 | 368 | 21 mW |

The flat design's worst path crosses the whole reduction. Logic takes 6.755 ns and routing takes 5.780 ns. In the pipeline the worst path starts at the total register and ends at checksum bit 13. Its nine CARRY4 cells and three LUTs account for 3.513 ns of logic, with an additional 1.590 ns of routing. Six setup endpoints still fail.

**Post-route experiment.** Running `phys_opt_design -directive AggressiveExplore` on the pipeline checkpoint left setup slack unchanged at −0.156 ns. The next experiment is to register the first fold and delay valid by one more cycle. Check whether the critical path moves to the group sums before claiming 200 MHz closure.

### Measurement limits

* Both runs have zero routing errors. The placer found no congestion windows above level 5. These small blocks do not stress device capacity.
* The [interface budgets](constraints/core.xdc) are assumptions. Vivado warns that out-of-context ports lack physical partition pin locations. Including those ports gives −0.202 ns worst hold slack for both designs. Internal hold passes. Full interface timing remains unresolved until integration.
* Power estimates use Vivado's default activity assumptions. They are sensitive to switching activity. No hardware power measurements were made.
* This is FPGA implementation. ASIC clock-tree synthesis, power grids and foundry signoff require a separate flow.

## Reproduce

Install Vivado 2024.2 with Artix-7 support and Python 3. From the repository root in Command Prompt, run Vivado's `settings64.bat` to set up PATH, then run each command below.

```bat
scripts\test.cmd
vivado -mode batch -source scripts/implement.tcl
vivado -mode batch -source scripts/internal.tcl
python scripts/compare.py
vivado -mode batch -source scripts/refine.tcl
vivado -mode batch -source scripts/board.tcl
```

The first command runs XSim. Directed vectors, 10,000 seeded cycles with bubbles and resets, and a board counter wrap yielded `PASS flat=8510 pipe=8445 board=ok`. Reset flushes more pending results from the longer pipeline. GitHub Actions also runs the testbench with Icarus Verilog.

The Tcl scripts write reports and checkpoints under `build/`. The Python script regenerates the two baseline rows in the CSV. The post-route experiment uses a separate directory to preserve the original pipeline.

## Basys 3

The 100 MHz self-test source generates complementary word pairs and compares the pipeline against a delayed counter-based answer. Routed setup slack is **+4.014 ns** and hold slack is **+0.088 ns**. The bitstream was built and the checker simulated. Physical board validation is pending.

Follow the [bring-up instructions](docs/lab.md#3-bring-up-the-basys-3) to load `build/board/selftest.bit`. LD0 blinks and LD1 latches any mismatch.
