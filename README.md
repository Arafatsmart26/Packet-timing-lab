# Packet Timing Lab

Start with the [ten-lesson report (PDF)](docs/Packet-Timing-Lab.pdf) or [editable Word version](docs/Packet-Timing-Lab.docx). Download the [interactive clock walkthrough](docs/clock-lab.html) and open it locally in a browser to follow three blocks, insert a reset and check the arithmetic.

**A 256-bit Internet checksum engine, from SystemVerilog to a running Basys 3 and a routed Nangate45 layout.**

The original datapath missed its 5 ns setup target by 7.590 ns. A registered adder tree brought internal setup slack to **+2.042 ns**. The integrated FPGA self-test met 200 MHz and ran on hardware.

[FPGA measurements](results/comparison.csv) · [Timing paths](results/paths.txt) · [ASIC case study](docs/asic.md) · [Lab guide](docs/lab.md) · [Regression](https://github.com/Arafatsmart26/packet-timing-lab/actions/workflows/test.yml)

| Routed ASIC | Clock distribution |
|:---:|:---:|
| ![OpenROAD routed design](results/asic/final_routing.webp) | ![Clock tree](results/asic/final_clocks.webp) |

## What changes when you add a register?

Each rising edge with valid asserted accepts one independent 32-byte block. The core sums sixteen network-order 16-bit words, folds the end-around carry twice and inverts the result. It has no backpressure, packet framing or cross-block state.

```text
flat   input → [16-word reduction + both folds] → output
pipe   input → [4 groups] → [total] → [both folds] → output
tree   input → [8 pairs] → [4 groups] → [2 halves] → [total] → [fold] → [carry + invert]
```

All three can accept a block every cycle. At 200 MHz, six cycles mean 30 ns latency and a peak internal input rate of 51.2 Gbit/s. This rate assumes continuous valid data and excludes physical network I/O.

## FPGA results

Vivado 2024.2, xc7a35tcpg236-1, routed out of context at 5 ns. Slack covers register-to-register paths. Power uses default switching assumptions.

| Architecture | Cycles | Setup (ns) | Hold (ns) | Logic levels | LUTs | Registers | Est. dynamic |
|---|---:|---:|---:|---:|---:|---:|---:|
| [Flat](rtl/checksum.sv) | 1 | −7.590 | +0.397 | 22 | 237 | 274 | 17 mW |
| [Pipeline](rtl/checksum.sv) | 3 | −0.156 | +0.161 | 12 | 195 | 368 | 21 mW |
| [Tree](rtl/checksum_tree.sv) | 6 | +2.042 | +0.175 | 5 | 272 | 562 | 25 mW |

1. **Find the bottleneck.** The flat path spent 6.755 ns in logic and 5.780 ns in routing. Two boundaries moved the bottleneck to the final two carry operations. Six setup endpoints still failed.
2. **Try a physical fix.** Post-route `AggressiveExplore` left the three-cycle design at −0.156 ns.
3. **Change the RTL.** Register each reduction level and separate the folds. The longest path now has five logic levels, with 1.839 ns logic and 1.066 ns routing. The tree costs 194 more registers than the three-cycle pipeline. This comparison does not isolate the effect of any single added stage.

All three runs had zero routing errors and no placement congestion windows above level 5. The standalone interfaces lack physical partition pin locations. With [assumed port budgets](constraints/core.xdc), worst hold including ports is −0.202 ns for flat and pipe and −0.141 ns for tree. Use the integrated design for board timing.

## Hardware validation

| Basys 3 build | Setup | Hold | Validation |
|---|---:|---:|---|
| 100 MHz pipeline | +4.014 ns | +0.088 ns | Simulation and bitstream generation |
| 200 MHz tree | +0.955 ns | +0.054 ns | Simulation, bitstream and board smoke test |

The [fast top](board/fast_top.sv) uses an MMCM to double the 100 MHz oscillator. The worst path now runs through the checker to the sticky error register. Vivado reported startup and DONE high over JTAG. During a five-second visual check, LD0 blinked and LD1 stayed off. The complementary test pattern allows synthesis simplifications, so the standalone measurements above characterize the unrestricted core.

The [testbench](tb/checksum_tb.sv) compares all three designs against a serial reference using directed cases and 10,000 seeded cycles with bubbles and resets. It runs both checkers through counter wrap and injects a missing response to test the sticky indicators. XSim reported `PASS flat=8510 pipe=8445 tree=8347 fault=ok board=ok`. Deeper pipelines discard more pending blocks on reset.

## Reproduce

From the repository root in Windows Command Prompt, run Vivado 2024.2's `settings64.bat` with Artix-7 support installed and Python 3 on PATH. Run the following commands individually.

```bat
scripts\test.cmd
vivado -mode batch -source scripts/implement.tcl
python scripts/compare.py
vivado -mode batch -source scripts/refine.tcl
vivado -mode batch -source scripts/board.tcl
vivado -mode batch -source scripts/fast.tcl
```

The build writes reports and checkpoints under `build/`. To load the fast image into volatile memory on a connected Basys 3, run `vivado -mode batch -source scripts/program.tcl`. Add `-tclargs status` for read-only inspection. See the [board guide](docs/lab.md#3-bring-up-the-basys-3).

For the ASIC flow, use Linux with Docker and Python 3 and run `bash asic/run.sh`, or dispatch [ASIC layout](https://github.com/Arafatsmart26/packet-timing-lab/actions/workflows/asic.yml). The [case study](docs/asic.md) explains the constraints, physical verification and limitations.
