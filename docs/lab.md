# Lab notebook guide

## 1. Predict a checksum by hand

A block contains sixteen network-order 16-bit words. Write bytes 00 01 F2 03 F4 F5 F6 F7 into four words and zero-fill the others. The sum is 0x2DDF0. Add the high part back to the low part to get 0xDDF2, then invert all 16 bits to get 0x220D. Compare this with the [RFC 1071 example](https://www.rfc-editor.org/rfc/rfc1071#section-3).

Try FFFF FFFF 0001 followed by zeros. The raw sum is 0x1FFFF. Folding once gives 0x10000. Folding again gives 1, so the checksum is 0xFFFE. This is why the final increment matters.

* Four words sum to at most 262140, which needs 18 bits.
* Sixteen sum to at most 1048560, which needs 20 bits.
* The first fold needs 17 bits. The second fits in 16 bits.

The data input carries one complete block per valid rising edge. There is no ready signal. Synchronous active-high reset clears all valid flags. Data on invalid cycles is unspecified. A block accepted at edge n is visible just after edge n+1 (flat), n+3 (pipe) or n+6 (tree). All can accept the next block at n+1.

## 2. Trace the longest path

Open Vivado and use **File → Checkpoint → Open** on `build/flat/routed.dcp`, or use the Tcl Console from the repo root.

```tcl
open_checkpoint build/flat/routed.dcp
report_timing -from [all_registers] -to [all_registers] -delay_type max -max_paths 5 -name slow_paths
```

Select the worst path and open its schematic. Follow the CARRY4 cells between the two registers. Record the logic and routing contributions, then repeat with the pipe checkpoint in a fresh session. Why does adding registers change both contributions?

Setup slack is required time minus arrival time. Hold slack is arrival time minus required time. A slower clock can help a setup violation. A same-edge hold violation requires checking minimum path delay and clock skew. Review the external timing assumptions before attempting to fix an unplaced interface.

## 3. Bring up the Basys 3

Use a Basys 3 with the XC7A35T-1CPG236C device. The [Digilent pin constraints](https://github.com/Digilent/digilent-xdc/blob/master/Basys-3-Master.xdc) map W5 to the oscillator, U16 to LD0 and E19 to LD1.

1. Connect the powered board via its programming USB port. Open Vivado Hardware Manager, then **Open Target → Auto Connect**.
2. Check the detected part. Select **Program Device** and choose `build/fast/selftest.bit` for the 200 MHz tree or `build/board/selftest.bit` for the 100 MHz pipeline. This programs volatile FPGA memory.
3. LD0 should blink with a full period of about 1.34 seconds. LD1 should stay dark. LD1 latches a failure until reset, loss of synchronized clock lock on the fast build, or reconfiguration. A dark LD1 alone is inconclusive if LD0 never toggles.
4. Record the board revision and observation. To test the failure indicator, temporarily invert one expected bit in the checker on a separate branch, rebuild and verify LD1 lights. Restore the passing image.

Each complementary pair sums to 0xFFFF. Seven pairs plus zero and a nonzero counter produce the complement of the counter. At count zero the sum folds to 0xFFFF and the checksum is zero. Simulation crosses this boundary. Synthesis may simplify correlated inputs, so use the standalone core for architecture comparisons.

## 4. Make a change you can defend

Before editing RTL, write down the start and end registers of the longest path and predict where a new pipeline boundary would help. Change one boundary, delay its valid bit, update the scoreboard and repeat the same constraints. Save the original comparison alongside your new results.

In your write-up, answer three questions. Which path became critical next? What did each additional cycle cost in registers? Which design would you choose for 100 MHz if a response must arrive in two cycles? Check that claim by implementing the standalone core at 10 ns.

Compare the ASIC runs in the [physical design notes](asic.md). Find the metal-8 marker in the original layout report and explain why a successful detailed route can still fail a separate geometry check.
