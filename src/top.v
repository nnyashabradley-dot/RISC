`include "defs.vh"

module top #(
    parameter [31:0] RESET_ADDR = 32'h0000_0000,
    parameter        IMEM_WORDS = 1024,
    parameter        IMEM_INIT  = "",
    parameter        DMEM_WORDS = 1024,
    parameter        DMEM_INIT  = ""
) (
    input  wire        clk,
    input  wire        rst,
    output wire [31:0] pc_out,
    output wire [31:0] instr_out
);
    // Fetch and PC wires
    wire [31:0] pc_curr;
    wire [31:0] pc_plus_4;
    wire [31:0] next_pc;
    wire [31:0] instr;

    // Decode and immediate wires
    wire [6:0]  opcode;
    wire [4:0]  rd;
    wire [2:0]  funct3;
    wire [4:0]  rs1;
    wire [4:0]  rs2;
    wire [6:0]  funct7;
    wire [31:0] imm;

    // Control signals
    wire        reg_write;
    wire        mem_read;
    wire        mem_write;
    wire        alu_src_a;
    wire        alu_src_b;
    wire [3:0]  alu_op;
    wire [1:0]  wb_sel;
    wire        branch;
    wire        jump;
    wire        jalr;

    // Datapath wires
    wire [31:0] rdata1;
    wire [31:0] rdata2;
    wire        cmp_taken;
    wire [31:0] alu_a;
    wire [31:0] alu_b;
    wire [31:0] alu_result;
    wire        alu_zero;
    wire [31:0] dmem_rdata;
    reg  [31:0] wb_data;

    // Next-PC control
    wire        take_branch_or_jump;
    wire [31:0] target_addr;

    assign pc_out    = pc_curr;
    assign instr_out = instr;
    assign pc_plus_4 = pc_curr + 32'd4;

    assign alu_a = alu_src_a ? pc_curr : rdata1;
    assign alu_b = alu_src_b ? imm     : rdata2;

    assign take_branch_or_jump = jump | (branch & cmp_taken);
    assign target_addr         = jalr ? {alu_result[31:1], 1'b0} : alu_result;
    assign next_pc             = take_branch_or_jump ? target_addr : pc_plus_4;

    always @(*) begin
        case (wb_sel)
            `WB_ALU: wb_data = alu_result;
            `WB_MEM: wb_data = dmem_rdata;
            `WB_PC4: wb_data = pc_plus_4;
            default: wb_data = 32'd0;
        endcase
    end

    pc #(
        .RESET_ADDR (RESET_ADDR)
    ) u_pc (
        .clk     (clk),
        .rst     (rst),
        .next_pc (next_pc),
        .pc      (pc_curr)
    );

    imem #(
        .MEM_WORDS (IMEM_WORDS),
        .INIT_FILE (IMEM_INIT)
    ) u_imem (
        .addr  (pc_curr),
        .instr (instr)
    );

    decoder u_decoder (
        .instr  (instr),
        .opcode (opcode),
        .rd     (rd),
        .funct3 (funct3),
        .rs1    (rs1),
        .rs2    (rs2),
        .funct7 (funct7)
    );

    imm_gen u_imm_gen (
        .instr (instr),
        .imm   (imm)
    );

    control u_control (
        .opcode    (opcode),
        .funct3    (funct3),
        .funct7    (funct7),
        .reg_write (reg_write),
        .mem_read  (mem_read),
        .mem_write (mem_write),
        .alu_src_a (alu_src_a),
        .alu_src_b (alu_src_b),
        .alu_op    (alu_op),
        .wb_sel    (wb_sel),
        .branch    (branch),
        .jump      (jump),
        .jalr      (jalr)
    );

    regfile u_regfile (
        .clk    (clk),
        .rst    (rst),
        .we     (reg_write),
        .rs1    (rs1),
        .rs2    (rs2),
        .rd     (rd),
        .wdata  (wb_data),
        .rdata1 (rdata1),
        .rdata2 (rdata2)
    );

    branch_comp u_branch_comp (
        .a      (rdata1),
        .b      (rdata2),
        .funct3 (funct3),
        .taken  (cmp_taken)
    );

    alu u_alu (
        .a      (alu_a),
        .b      (alu_b),
        .alu_op (alu_op),
        .result (alu_result),
        .zero   (alu_zero)
    );

    dmem #(
        .MEM_WORDS (DMEM_WORDS),
        .INIT_FILE (DMEM_INIT)
    ) u_dmem (
        .clk       (clk),
        .mem_read  (mem_read),
        .mem_write (mem_write),
        .funct3    (funct3),
        .addr      (alu_result),
        .wdata     (rdata2),
        .rdata     (dmem_rdata)
    );
endmodule
