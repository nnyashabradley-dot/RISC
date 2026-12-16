# Single-Cycle RV32I CPU

Strict Verilog-2001 single-cycle RV32I processor implementing the 37 base computational, load/store, upper-immediate, branch, and jump instructions with separate `imem` and `dmem`.

## Repository Layout

- `src/`: Verilog-2001 RTL modules (`defs.vh`, `top.v`, `pc.v`, `imem.v`, `decoder.v`, `imm_gen.v`, `control.v`, `regfile.v`, `branch_comp.v`, `alu.v`, `dmem.v`)
- `tb/`: Self-checking unit and integration testbenches (`tb_*.v`)
- `docs/`: Architecture and module reference ([architecture.md](docs/architecture.md))
- `ROADMAP.md`: Build milestones
- `ISSUES.md`: Error and resolution log
- `AGENTS.md`: Coding and git workflow rules

## Running Simulations

Requires Icarus Verilog (`iverilog` and `vvp`).

Run the top-level integration and directed test suites from the repository root:

```powershell
iverilog -g2001 -I src -o tb_top.vvp src/alu.v src/branch_comp.v src/control.v src/decoder.v src/dmem.v src/imem.v src/imm_gen.v src/pc.v src/regfile.v src/top.v tb/tb_top.v
vvp tb_top.vvp

iverilog -g2001 -I src -o tb_directed_tests.vvp src/alu.v src/branch_comp.v src/control.v src/decoder.v src/dmem.v src/imem.v src/imm_gen.v src/pc.v src/regfile.v src/top.v tb/tb_directed_tests.v
vvp tb_directed_tests.vvp
```

Each simulation writes a `.vcd` waveform file (e.g., `tb_top.vcd`, `tb_directed_tests.vcd`) in the repository root for inspection in GTKWave.
