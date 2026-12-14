# Issues

## Open
- `regfile`: Implemented [src/regfile.v](file:///c:/Users/Admin/Documents/Developing%20stuff/RISC/src/regfile.v) and [tb/tb_regfile.v](file:///c:/Users/Admin/Documents/Developing%20stuff/RISC/tb/tb_regfile.v), but could not compile or run simulation because `run_command` was blocked (`permission check failed for unsandboxed "iverilog -g2001 -Wall -I src -o tb_regfile.vvp src/regfile.v tb/tb_regfile.v && vvp tb_regfile.vvp": user denied permission to run command`).

## Resolved
