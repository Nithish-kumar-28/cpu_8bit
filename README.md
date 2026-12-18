# 8-bit CPU in Verilog: RTL to GDSII

A small single-cycle, accumulator-based 8-bit CPU with instruction ROM, ALU, zero and halt flags, and asynchronous active-low reset. Simulated with Verilator, viewed in GTKWave, synthesized with Yosys, and taken through the full physical design flow (floorplan, placement, clock tree, routing, signoff, GDSII) with OpenLane on the open-source SkyWater **sky130** process.

![Final layout](physical_design/images/01_layout_full.png)

![Architecture](docs/cpu_diagram.png)

## Highlights
- Complete RTL-to-GDSII flow on a custom 8-bit CPU
- **DRC: 0 violations, LVS: clean, antenna violations: 0** at all three clock periods tried
- Meets timing at **50 MHz** and **100 MHz** across all corners; fails at 200 MHz (see the clock sweep)
- 95 standard cells after synthesis (14 flip-flops), about 971 µm² of cell area
- Die area about 3,921 µm² (0.0039 mm²)

## Features
- 8-bit accumulator and 4-bit program counter
- 8-bit instructions: 4-bit opcode + 4-bit operand
- Separate ALU module (load, add, subtract, AND, OR)
- Jump and jump-if-zero instructions
- Zero flag and halt flag
- Async active-low reset (`rst_n`)

## Instruction set
Each instruction is 8 bits: `[7:4]` opcode, `[3:0]` operand `n`.

| Opcode | Mnemonic | Operation |
|--------|----------|-----------|
| 0x0 | LDI n | acc = n |
| 0x1 | ADD n | acc = acc + n |
| 0x2 | SUB n | acc = acc - n |
| 0x3 | AND n | acc = acc & n |
| 0x4 | OR n | acc = acc \| n |
| 0x5 | JMP n | pc = n |
| 0x6 | JZ n | if zero_flag, pc = n; else pc = pc + 1 |
| 0xF | HLT | stop execution (halted = 1) |

Opcodes 0x0 to 0x4 update the accumulator and the zero flag. Any other opcode acts as a no-op (the PC just moves on).

The program counter is 4 bits because the jump operand is 4 bits, so the instruction ROM holds at most 16 instructions. The 4-bit operand is zero-extended to 8 bits before it reaches the ALU, and 8-bit arithmetic wraps around (255 + 1 = 0). `JZ` tests the stored zero flag from the previous ALU instruction.

## Demo program
The ROM holds a countdown program:

| Address | Instruction | Machine code |
|---------|-------------|--------------|
| 0 | LDI 5 | 0x05 |
| 1 | SUB 1 | 0x21 |
| 2 | JZ 4 | 0x64 |
| 3 | JMP 1 | 0x51 |
| 4 | HLT | 0xF0 |

It loads 5 into the accumulator, subtracts 1 in a loop until it reaches 0, then halts. The testbench checks that the final `acc` is 0 and prints `PASS`.

![Simulation](docs/waveform.png)

## Simulation
Run the testbench (`tb/tb_cpu.v`) with Verilator and open the waveform in GTKWave:
```bash
verilator --binary --timing --trace -Wall -Wno-fatal tb/tb_cpu.v src/cpu.v --top-module tb_cpu
./obj_dir/Vtb_cpu
gtkwave cpu.vcd
```

## Synthesis (Yosys)
- Flip-flops: 14 (8 accumulator, 4 PC, 1 zero flag, 1 halt flag)
- Latches: 0
- Full report: [docs/yosys_report.txt](docs/yosys_report.txt)

```bash
yosys -p "read_verilog src/cpu.v; synth -top cpu; check -assert; stat"
```

## Physical design (OpenLane)

The design was taken from Verilog to a GDSII layout with OpenLane 1.0.2 (OpenROAD, Magic, Netgen, KLayout).

| Item | Value |
|---|---|
| PDK | sky130A |
| Standard cell library | `sky130_fd_sc_hd` |
| Top module | `cpu` |
| Core utilization setting | 45% (actual placement utilization 49.4%) |
| Core area | 2,127 µm² (about 46 × 46 µm) |
| Die area | about 3,921 µm² |
| Synthesized cells | 95 (14 of them `sky130_fd_sc_hd__dfrtp_2` flip-flops) |

Configuration used (only `CLOCK_PERIOD` changes between runs):

```json
{
    "DESIGN_NAME": "cpu",
    "VERILOG_FILES": "dir::src/*.v",
    "CLOCK_PERIOD": 20,
    "CLOCK_PORT": "clk",
    "CLOCK_NET": "ref::$CLOCK_PORT",
    "FP_PDN_VOFFSET": 7,
    "FP_PDN_HOFFSET": 7,
    "FP_PDN_SKIPTRIM": true,
    "FP_CORE_UTIL": 45
}
```

Only the CPU source (`src/cpu.v`) goes into the OpenLane design's `src/` folder, never the testbench. Then:

```bash
openlane run cpu_8bit
```

![Layout, zoomed](physical_design/images/02_layout_zoom.png)

![Close-up of standard cells, metal wires and vias](physical_design/images/03_layout_closeup.png)

### Signoff (all three runs)

| Check | Result |
|---|---|
| Magic DRC | 0 violations |
| LVS (Netgen) | Clean |
| Antenna | 0 pin violations, 0 net violations |

![Signoff summary](physical_design/images/04_signoff_summary.png)

![Flow complete](physical_design/images/05_flow_success.png)

## Clock sweep: 20 ns, 10 ns, 5 ns

| Clock period | Frequency | Setup slack (worst corner) | Hold slack | Total power (typical) | Synthesized area | Total cells | Wire length |
|---|---|---|---|---|---|---|---|
| 20 ns | 50 MHz | **+11.38 ns** (pass) | +0.13 ns | 86 µW | 970.93 µm² | 317 | 2,290 µm |
| 10 ns | 100 MHz | **+2.66 ns** (pass) | +0.13 ns | 172 µW | 970.93 µm² | 315 | 2,290 µm |
| 5 ns | 200 MHz | **−1.58 ns** (fail) | +0.11 ns | 350 µW | 970.93 µm² | 334 | 2,513 µm |

Notes:

- Slack is the worst value from the multi-corner static timing analysis after parasitic extraction. At 5 ns the nominal corner also fails (−1.54 ns).
- At 5 ns the OpenLane log still prints "no setup violations at the typical corner", but the multi-corner timing reports show negative slack. The multi-corner reports are treated as authoritative here.
- Power scales roughly linearly with frequency (86, 172, 350 µW), as expected for switching-dominated power. These are estimates from default switching activity, not measurements of the countdown program. Leakage is under 1 nW in every run. (`metrics.csv` labels power as `_uW`, but the values are in watts, as the power report confirms.)
- Synthesized area is identical because Yosys picked the same 95 cells every time. The extra cells and longer wiring at 5 ns most likely come from timing-repair buffering and resizing; this was not verified.
- At 5 ns the slowest path takes about 6.6 ns at the slow corner, so the limit is probably around 7 ns (about 140 MHz). This is an estimate, not a separate run.
- The 5 ns run still completes the flow and passes DRC and LVS. It only misses timing.

Raw reports, logs, configs and the GDSII file for each run are in [`physical_design/`](physical_design/).

## What I learned
- Each signal's bit width comes from what it represents: 8-bit data, 4-bit opcode and operand, and a 4-bit program counter limited by the jump operand.
- OpenLane automates placement, clock tree synthesis and routing. The engineer's job is writing correct RTL, choosing constraints, and reading the reports.
- Passing simulation does not mean passing timing. The same RTL meets 100 MHz and fails 200 MHz.
- Timing has to be checked across process corners, and a single "no violations" log line is not enough. The multi-corner reports are the ones to trust.
- Doubling the clock frequency roughly doubles dynamic power without changing the logic area.
- DRC checks the layout against manufacturing rules, and LVS checks that the layout matches the netlist. Both are needed before a design can be taped out.

## Repository structure
```
src/cpu.v              ALU + CPU core
tb/tb_cpu.v            Testbench
docs/                  Diagram, waveform and Yosys synthesis report
physical_design/
  images/              Layout and signoff screenshots
  results_20ns/        OpenLane run at 20 ns: GDS, reports, log, config
  results_10ns/        OpenLane run at 10 ns
  results_5ns/         OpenLane run at 5 ns
```

## Tools
Verilog, Verilator, GTKWave, Yosys, OpenLane 1.0.2 (OpenROAD, Magic, Netgen), KLayout, sky130 PDK

## Future work
- More instructions
- Larger program memory, with data RAM and load/store instructions
- Multi-cycle FSM implementation with general-purpose registers
- A stronger testbench that checks `acc` at every step
- A finer clock sweep (for example 7 ns and 8 ns) to find the exact maximum frequency
- FPGA implementation

## Author
Nithishkumar S
