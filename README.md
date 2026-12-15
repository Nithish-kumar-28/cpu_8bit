# 8-bit CPU in Verilog

A small single-cycle, accumulator-based 8-bit CPU with instruction ROM, ALU, zero and halt flags, and asynchronous active-low reset. Simulated with Verilator, viewed in GTKWave and synthesized with Yosys.

![Architecture](docs/cpu_diagram.png)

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
gtkwave cpu.vcd
```

## Synthesis (Yosys)
- Flip-flops: 14 (8 accumulator, 4 PC, 1 zero flag, 1 halt flag)
- Latches: 0
- Full report: [docs/yosys_report.txt](docs/yosys_report.txt)

## Repository structure
src/cpu.v ALU + CPU core
tb/tb_cpu.v Testbench
docs/ Diagram, waveform and synthesis report


## Tools
Verilog, Verilator, Yosys, GTKWave

## Future work
- More instructions
- Larger program memory
- FPGA implementation

## Author
Nithishkumar S
