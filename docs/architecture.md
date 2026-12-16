# Single-Cycle RV32I Architecture

## Overview

This core implements a single-cycle Harvard-architecture RV32I CPU in strict Verilog-2001 (`-g2001`) with separate instruction memory (`imem`) and data memory (`dmem`). Every instruction fetches, decodes, executes, accesses data memory (if applicable), writes back to the register file, and updates the PC in a single clock cycle.

## Supported Instructions (37 Base RV32I)

- **R-type (10):** `ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND`
- **I-type ALU (9):** `ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI`
- **Loads (5):** `LB`, `LH`, `LW`, `LBU`, `LHU`
- **Stores (3):** `SB`, `SH`, `SW`
- **Branches (6):** `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`
- **Upper / Jumps (4):** `LUI`, `AUIPC`, `JAL`, `JALR`

Unsupported opcodes deassert `reg_write`, `mem_read`, `mem_write`, `branch`, `jump`, and `jalr`. `FENCE`, `ECALL`, `EBREAK`, CSRs, interrupts, M-extension, caches, and pipelining are out of scope.

## Module Inventory

| Module | File | Kind | Role |
| :--- | :--- | :--- | :--- |
| `defs.vh` | [defs.vh](../src/defs.vh) | Header | `alu_op` (`4'h0`–`4'hA`) and `wb_sel` (`2'b00`–`2'b10`) macro definitions |
| `top` | [top.v](../src/top.v) | Structural + Muxes | Top-level CPU integrating PC, IMEM, decode, control, regfile, ALU, branch comparator, and DMEM |
| `pc` | [pc.v](../src/pc.v) | Sequential | 32-bit PC register with synchronous reset to `RESET_ADDR` |
| `imem` | [imem.v](../src/imem.v) | Combinational ROM | Word-addressed (`addr[31:2]`) instruction memory initialized to `NOP` (`32'h0000_0013`) or `INIT_FILE` |
| `decoder` | [decoder.v](../src/decoder.v) | Combinational | Extracts `opcode`, `rd`, `funct3`, `rs1`, `rs2`, and `funct7` |
| `imm_gen` | [imm_gen.v](../src/imm_gen.v) | Combinational | Sign-extended immediate generator for I, S, B, U, and J instruction formats |
| `control` | [control.v](../src/control.v) | Combinational | Decodes `opcode`/`funct3`/`funct7` into datapath, memory, and next-PC control signals |
| `regfile` | [regfile.v](../src/regfile.v) | Mixed | 32x32-bit registers (`x0` hardwired to `0`); combinational reads, synchronous reset/write |
| `branch_comp` | [branch_comp.v](../src/branch_comp.v) | Combinational | Signed/unsigned branch comparison producing `taken` |
| `alu` | [alu.v](../src/alu.v) | Combinational | 32-bit ALU with 5-bit shift masking (`b[4:0]`) and `zero` flag |
| `dmem` | [dmem.v](../src/dmem.v) | Mixed | Little-endian data memory; combinational subword/word reads, synchronous writes on `posedge clk` |

## Top-Level Parameters and Ports

`top` ([src/top.v](../src/top.v)) exposes:

- **Parameters:** `RESET_ADDR = 32'h0000_0000`, `IMEM_WORDS = 1024`, `IMEM_INIT = ""`, `DMEM_WORDS = 1024`, `DMEM_INIT = ""`
- **Inputs:** `clk`, `rst` (active-high synchronous reset)
- **Outputs:** `pc_out[31:0]`, `instr_out[31:0]`

## Datapath & Control Encodings

- **ALU operand muxes:**
  - `alu_a = alu_src_a ? pc_curr : rdata1`
  - `alu_b = alu_src_b ? imm : rdata2`
- **Next-PC selection:**
  - `take_branch_or_jump = jump | (branch & cmp_taken)`
  - `target_addr = jalr ? {alu_result[31:1], 1'b0} : alu_result`
  - `next_pc = take_branch_or_jump ? target_addr : pc_curr + 32'd4`
- **`alu_op` (`4-bit`):** `0` `ALU_ADD`, `1` `ALU_SUB`, `2` `ALU_AND`, `3` `ALU_OR`, `4` `ALU_XOR`, `5` `ALU_SRL`, `6` `ALU_SRA`, `7` `ALU_SLT`, `8` `ALU_SLTU`, `9` `ALU_SLL`, `A` `ALU_PASS_B`.
- **`wb_sel` (`2-bit`):** `00` `WB_ALU` (`alu_result`), `01` `WB_MEM` (`dmem_rdata`), `10` `WB_PC4` (`pc_curr + 32'd4`).

## Memory Behavior

- **Instruction Memory (`imem`):** Word-indexed via `addr[31:2]`. Out-of-range fetches (`addr[31:2] >= MEM_WORDS`) return `NOP` (`32'h0000_0013`).
- **Data Memory (`dmem`):** Little-endian byte/halfword/word indexing over `addr[31:2]` and `addr[1:0]`. Reads return `32'd0` when `!mem_read` or `addr[31:2] >= MEM_WORDS`; writes occur on `posedge clk` when `mem_write` is asserted and `addr[31:2] < MEM_WORDS`.

## Verification

All 11 testbenches in `tb/` are self-checking and dump VCD waveforms (`tb_<name>.vcd`):

| Testbench | Scope | Checks |
| :--- | :--- | :--- |
| `tb_alu` | All 11 ALU operations and `zero` flag | 25 |
| `tb_branch_comp` | `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU` | 28 |
| `tb_control` | All 37 RV32I instruction encodings + invalid opcodes | 47 |
| `tb_decoder` | Instruction field slicing | 46 |
| `tb_dmem` | `LB`/`LH`/`LW`/`LBU`/`LHU`, `SB`/`SH`/`SW`, out-of-range, init | 53 |
| `tb_imem` | Word reads, `INIT_FILE` loading, out-of-range `NOP` | 32 |
| `tb_imm_gen` | I, S, B, U, J sign extension | 38 |
| `tb_pc` | Reset vector, sequential updates, mid-run reset | 52 |
| `tb_regfile` | `x0` immutability, R/W timing, reset | 72 |
| `tb_top` | Integrated program execution + mid-run reset | 67 |
| `tb_directed_tests` | 5 directed suites: ALU/upper, load/store, branches, jumps, array stats + Fibonacci(10) | 64 |
