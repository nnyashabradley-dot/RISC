`timescale 1ns/1ps
`include "defs.vh"

module tb_control;
    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg  [6:0] funct7;
    wire       reg_write;
    wire       mem_read;
    wire       mem_write;
    wire       alu_src_a;
    wire       alu_src_b;
    wire [3:0] alu_op;
    wire [1:0] wb_sel;
    wire       branch;
    wire       jump;
    wire       jalr;

    integer errors;
    integer checks;

    control dut (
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

    localparam [6:0] OP_REG    = 7'b0110011;
    localparam [6:0] OP_IMM    = 7'b0010011;
    localparam [6:0] OP_LOAD   = 7'b0000011;
    localparam [6:0] OP_STORE  = 7'b0100011;
    localparam [6:0] OP_BRANCH = 7'b1100011;
    localparam [6:0] OP_LUI    = 7'b0110111;
    localparam [6:0] OP_AUIPC  = 7'b0010111;
    localparam [6:0] OP_JAL    = 7'b1101111;
    localparam [6:0] OP_JALR   = 7'b1100111;

    task check;
        input [6:0] in_op;
        input [2:0] in_f3;
        input [6:0] in_f7;
        input       exp_rw;
        input       exp_mr;
        input       exp_mw;
        input       exp_sa;
        input       exp_sb;
        input [3:0] exp_alu_op;
        input [1:0] exp_wb_sel;
        input       exp_br;
        input       exp_jmp;
        input       exp_jalr;
        begin
            opcode = in_op;
            funct3 = in_f3;
            funct7 = in_f7;
            #10;
            checks = checks + 1;
            if ({reg_write, mem_read, mem_write, alu_src_a, alu_src_b, alu_op, wb_sel, branch, jump, jalr} !==
                {exp_rw, exp_mr, exp_mw, exp_sa, exp_sb, exp_alu_op, exp_wb_sel, exp_br, exp_jmp, exp_jalr}) begin
                $display("FAIL op=%b f3=%b f7=%b | got rw=%b mr=%b mw=%b sa=%b sb=%b alu=%h wb=%b br=%b j=%b jr=%b | exp rw=%b mr=%b mw=%b sa=%b sb=%b alu=%h wb=%b br=%b j=%b jr=%b",
                         in_op, in_f3, in_f7,
                         reg_write, mem_read, mem_write, alu_src_a, alu_src_b, alu_op, wb_sel, branch, jump, jalr,
                         exp_rw, exp_mr, exp_mw, exp_sa, exp_sb, exp_alu_op, exp_wb_sel, exp_br, exp_jmp, exp_jalr);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_control.vcd");
        $dumpvars(0, tb_control);

        errors = 0;
        checks = 0;

        // All 10 R-type instructions
        check(OP_REG, 3'b000, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_ADD,  `WB_ALU, 1'b0, 1'b0, 1'b0); // ADD
        check(OP_REG, 3'b000, 7'b0100000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_SUB,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SUB
        check(OP_REG, 3'b001, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_SLL,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SLL
        check(OP_REG, 3'b010, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_SLT,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SLT
        check(OP_REG, 3'b011, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_SLTU, `WB_ALU, 1'b0, 1'b0, 1'b0); // SLTU
        check(OP_REG, 3'b100, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_XOR,  `WB_ALU, 1'b0, 1'b0, 1'b0); // XOR
        check(OP_REG, 3'b101, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_SRL,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SRL
        check(OP_REG, 3'b101, 7'b0100000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_SRA,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SRA
        check(OP_REG, 3'b110, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_OR,   `WB_ALU, 1'b0, 1'b0, 1'b0); // OR
        check(OP_REG, 3'b111, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_AND,  `WB_ALU, 1'b0, 1'b0, 1'b0); // AND

        // All 9 I-type ALU instructions (funct7 ignored except shifts)
        check(OP_IMM, 3'b000, 7'b1111111, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_ADD,  `WB_ALU, 1'b0, 1'b0, 1'b0); // ADDI
        check(OP_IMM, 3'b010, 7'b0101010, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_SLT,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SLTI
        check(OP_IMM, 3'b011, 7'b1010101, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_SLTU, `WB_ALU, 1'b0, 1'b0, 1'b0); // SLTIU
        check(OP_IMM, 3'b100, 7'b0100000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_XOR,  `WB_ALU, 1'b0, 1'b0, 1'b0); // XORI
        check(OP_IMM, 3'b110, 7'b0000001, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_OR,   `WB_ALU, 1'b0, 1'b0, 1'b0); // ORI
        check(OP_IMM, 3'b111, 7'b1000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_AND,  `WB_ALU, 1'b0, 1'b0, 1'b0); // ANDI
        check(OP_IMM, 3'b001, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_SLL,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SLLI
        check(OP_IMM, 3'b101, 7'b0000000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_SRL,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SRLI
        check(OP_IMM, 3'b101, 7'b0100000, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_SRA,  `WB_ALU, 1'b0, 1'b0, 1'b0); // SRAI

        // All 5 Load instructions
        check(OP_LOAD, 3'b000, 7'b1111111, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_MEM, 1'b0, 1'b0, 1'b0); // LB
        check(OP_LOAD, 3'b001, 7'b0000000, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_MEM, 1'b0, 1'b0, 1'b0); // LH
        check(OP_LOAD, 3'b010, 7'b0100000, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_MEM, 1'b0, 1'b0, 1'b0); // LW
        check(OP_LOAD, 3'b100, 7'b1010101, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_MEM, 1'b0, 1'b0, 1'b0); // LBU
        check(OP_LOAD, 3'b101, 7'b0000001, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_MEM, 1'b0, 1'b0, 1'b0); // LHU

        // All 3 Store instructions
        check(OP_STORE, 3'b000, 7'b1111111, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // SB
        check(OP_STORE, 3'b001, 7'b0000000, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // SH
        check(OP_STORE, 3'b010, 7'b0100000, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // SW

        // All 6 Branch instructions
        check(OP_BRANCH, 3'b000, 7'b1111111, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD, `WB_ALU, 1'b1, 1'b0, 1'b0); // BEQ
        check(OP_BRANCH, 3'b001, 7'b0000000, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD, `WB_ALU, 1'b1, 1'b0, 1'b0); // BNE
        check(OP_BRANCH, 3'b100, 7'b0100000, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD, `WB_ALU, 1'b1, 1'b0, 1'b0); // BLT
        check(OP_BRANCH, 3'b101, 7'b1010101, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD, `WB_ALU, 1'b1, 1'b0, 1'b0); // BGE
        check(OP_BRANCH, 3'b110, 7'b0000001, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD, `WB_ALU, 1'b1, 1'b0, 1'b0); // BLTU
        check(OP_BRANCH, 3'b111, 7'b1000000, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD, `WB_ALU, 1'b1, 1'b0, 1'b0); // BGEU

        // U-type and J-type instructions (funct3/funct7 are immediate bits)
        check(OP_LUI,   3'b111, 7'b1111111, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_PASS_B, `WB_ALU, 1'b0, 1'b0, 1'b0); // LUI
        check(OP_AUIPC, 3'b101, 7'b0101010, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD,    `WB_ALU, 1'b0, 1'b0, 1'b0); // AUIPC
        check(OP_JAL,   3'b011, 7'b1010101, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD,    `WB_PC4, 1'b0, 1'b1, 1'b0); // JAL
        check(OP_JALR,  3'b000, 7'b1111111, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_ADD,    `WB_PC4, 1'b0, 1'b1, 1'b1); // JALR

        // Invalid / out-of-scope encodings must leave all side-effect enables deasserted
        check(7'b1110011, 3'b000, 7'b0000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // ECALL/SYSTEM
        check(7'b0001111, 3'b000, 7'b0000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // FENCE
        check(OP_REG,     3'b000, 7'b0000001, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // MUL
        check(OP_REG,     3'b001, 7'b0100000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // invalid R funct7
        check(OP_IMM,     3'b001, 7'b0100000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // invalid SLLI funct7
        check(OP_IMM,     3'b101, 7'b0000001, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // invalid shift funct7
        check(OP_LOAD,    3'b011, 7'b0000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_MEM, 1'b0, 1'b0, 1'b0); // invalid load funct3
        check(OP_STORE,   3'b011, 7'b0000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // invalid store funct3
        check(OP_BRANCH,  3'b010, 7'b0000000, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // invalid branch funct3
        check(OP_JALR,    3'b001, 7'b0000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, `ALU_ADD, `WB_ALU, 1'b0, 1'b0, 1'b0); // invalid JALR funct3

        if (errors == 0) begin
            $display("PASS: tb_control (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_control (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
