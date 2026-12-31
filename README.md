# 5-Stage Pipelined 32-Bit RISC-V (RV32I) Processor Core

A synthesizable **5-stage pipelined 32-bit RISC-V (RV32I) processor** developed in Verilog and implemented using Xilinx Vivado, targeting the **Zynq-7000 FPGA (xc7z007sclg400-1)**.

The processor features EX-to-EX and MEM-to-EX data forwarding, load-use hazard detection and stalling, branch/jump flushing, and an optimized parallel branch equality comparator that achieves timing closure at **100 MHz**.

## 1. Pipeline Architecture

The processor implements a conventional five-stage pipeline consisting of Instruction Fetch (IF), Instruction Decode (ID), Execute (EX), Memory Access (MEM), and Write Back (WB) stages.

```text
  +----+     +-------+     +----+     +-------+     +----+     +--------+     +-----+     +--------+     +----+
  | IF | --> | IF/ID | --> | ID | --> | ID/EX | --> | EX | --> | EX/MEM | --> | MEM | --> | MEM/WB | --> | WB |
  +----+     +-------+     +----+     +-------+     +----+     +--------+     +-----+     +--------+     +----+
     ^            ^                       ^           |  ^                        |                          |
     |            |                       |           |  +--- Forwarding Unit ----+--------------------------+
     +------------+-----------------------+-----------+--- Hazard Unit (Stall / Flush) & Fast Branch (eq_e)
```

**Pipeline components:**
- Four pipeline registers: IF/ID, ID/EX, EX/MEM, and MEM/WB.
- Forwarding unit for resolving data dependencies.
- Hazard unit for pipeline stalls and flushes.
- Parallel equality comparator (`eq_e`) for optimized branch resolution.

## 2. Key Features

- **5-Stage Modular Datapath:** Cleanly separates IF, ID, EX, MEM, and WB stages across nine synthesizable Verilog modules: `riscv_top.v`, `alu.v`, `reg_file.v`, `control_unit.v`, `imm_gen.v`, `forwarding_unit.v`, `hazard_unit.v`, `instr_mem.v`, and `data_mem.v`.

- **Data Hazard Resolution:** Bypasses MEM- and WB-stage results directly into the EX stage using 3-to-1 forwarding multiplexers (`forward_a_e`, `forward_b_e`), along with write-first register-file bypassing in `reg_file.v`. Register `x0` is hardwired to zero.

- **Load-Use Stalling & Control Flushes:** Detects load-use dependencies in `hazard_unit.v` and stalls IF/ID for one cycle while injecting a NOP bubble into ID/EX. Flushes IF/ID and ID/EX on taken branches (BEQ, BNE) and jumps (JAL).

- **100 MHz Timing Closure Optimization:** Decouples branch equality resolution (`src_a_e == write_data_e`) from the 32-bit ALU subtraction carry chain. Additionally, limits branch-select fanout using `(* max_fanout = 16 *)` to eliminate setup timing violations.

## 3. Supported RV32I Instruction Subset

| Format | Instructions | Operation |
|---|---|---|
| R-Type | ADD, SUB, AND, OR, XOR, SLT, SLTU, SLL, SRL, SRA | Register-register ALU operations |
| I-Type | ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI | Register-immediate ALU operations |
| Load / Store | LW, SW | 32-bit word data memory access |
| Branch / Jump | BEQ, BNE, JAL | PC-relative conditional branches and unconditional jump |

## 4. Verification & Implementation Results

**Target Device:** Xilinx Zynq-7000 (`xc7z007sclg400-1`)

### Timing and Resource Comparison

| Metric | Baseline (zero_e via ALU) | Optimized (eq_e + max_fanout) |
|---|---:|---:|
| Target Clock | 100 MHz (10.000 ns) | 100 MHz (10.000 ns) |
| Worst Negative Slack (WNS) | -2.465 ns | +0.493 ns |
| Total Negative Slack (TNS) | -643.0 ns | 0.000 ns |
| Worst Hold Slack (WHS) | +0.035 ns | +0.035 ns |
| Theoretical Fmax | 80.22 MHz | 105.19 MHz |
| LUTs | 1,050 | 893 |
| Flip-Flops | 674 | 675 |
| BRAM | 0.5 | 0.5 |
| Total On-Chip Power | 0.169 W | 0.154 W |
| Failed Routes | 0 | 0 |

### Self-Checking Simulation

**Simulation Tool:** Xilinx Vivado XSim

Verified functionality includes:

- Fibonacci loop execution.
- Back-to-back RAW data hazards.
- One-cycle load-use hazard stalling.
- Data memory store operations.

**Simulation Results:**

| Verification Check | Expected Result | Status |
|---|---:|---|
| Register x4 | 13 | PASS |
| Register x5 | 13 | PASS |
| Register x6 | 20 | PASS |
| DataMem[0] | 13 | PASS |
| DataMem[1] | 20 | PASS |

**Simulation Summary:**

- Total checks: 5
- Passed: 5/5
- Errors: 0
- Execution cycles: 59
- Simulation time: 615 ns

## 5. Repository Structure

```text
5-Stage-Pipelined-32-Bit-RISC-V-RV32I-Processor-Core/
│
├── rtl/
│   ├── riscv_top.v             # Top-level 5-stage pipelined processor
│   ├── alu.v                   # 32-bit Arithmetic Logic Unit
│   ├── reg_file.v              # 32x32 Register File (x0 hardwired to 0)
│   ├── control_unit.v          # Main opcode & ALU decoder
│   ├── imm_gen.v               # Immediate sign-extender (I, S, B, J)
│   ├── forwarding_unit.v       # EX-to-EX & MEM-to-EX data forwarding
│   ├── hazard_unit.v           # Load-use stall & branch/jump flush logic
│   ├── instr_mem.v             # Instruction ROM with built-in test program
│   └── data_mem.v              # Data RAM
│
├── sim/
│   └── tb_riscv_top.v          # Self-checking testbench
│
├── constraints/
│   └── timing.xdc              # 100 MHz clock constraint for Zynq-7000
│
├── docs/
│   ├── waveform.png            # Behavioral simulation waveform
│   └── timing_summary.png      # Post-implementation timing summary
│
├── LICENSE
└── README.md
```

## 6. Results & Reports

### Behavioral Simulation Waveform

![Behavioral Simulation Waveform](docs/waveform.png)

### Post-Implementation Timing Summary

![Post-Implementation Timing Summary](docs/timing_summary.png)

## 7. License

This project is licensed under the **MIT License**. See the [LICENSE](LICENSE) file for details.
