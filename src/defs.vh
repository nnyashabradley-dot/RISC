`ifndef DEFS_VH
`define DEFS_VH

// ALU operations (4-bit)
`define ALU_ADD    4'h0
`define ALU_SUB    4'h1
`define ALU_AND    4'h2
`define ALU_OR     4'h3
`define ALU_XOR    4'h4
`define ALU_SRL    4'h5
`define ALU_SRA    4'h6
`define ALU_SLT    4'h7
`define ALU_SLTU   4'h8
`define ALU_SLL    4'h9
`define ALU_PASS_B 4'hA

// Writeback mux select (2-bit)
`define WB_ALU     2'b00
`define WB_MEM     2'b01
`define WB_PC4     2'b10

`endif
