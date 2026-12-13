# Agent Rules

1. **Strict Verilog-2001 only**: Use `wire`, `reg`, `always @(*)`, and `always @(posedge clk)`. No SystemVerilog constructs (`logic`, `always_comb`, `always_ff`, `enum`, `typedef`, `interface`, etc.).
2. **Fixed RV32I scope**: Implement only the 37 base RV32I instructions with separate IMEM and DMEM. No CSRs, traps, `ecall`/`ebreak`, interrupts, M-extension, caches, or pipelining.
3. **Assignment discipline**: Use non-blocking assignments (`<=`) in clocked `always @(posedge clk)` blocks and blocking assignments (`=`) in combinational `always @(*)` blocks.
4. **Control encodings**:
   - `alu_op` (4-bit): `0` ADD, `1` SUB, `2` AND, `3` OR, `4` XOR, `5` SRL, `6` SRA, `7` SLT, `8` SLTU, `9` SLL, `A` PASS_B.
   - `wb_sel` (2-bit): `00` ALU, `01` MEM, `10` PC+4.
5. **Comment style**: Keep comments concise and hardware-focused. Never add ASCII headers, emojis, or tutorial prose.
6. **Git safety**: Never run `git push` automatically. Only edit files and run `iverilog`/`vvp` tests.
