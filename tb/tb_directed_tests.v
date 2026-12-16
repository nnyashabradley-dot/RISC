`timescale 1ns/1ps

module tb_directed_tests;
    reg         clk;
    reg         rst;
    wire [31:0] pc_out;
    wire [31:0] instr_out;

    integer errors;
    integer checks;
    integer cyc;
    integer idx;

    top dut (
        .clk       (clk),
        .rst       (rst),
        .pc_out    (pc_out),
        .instr_out (instr_out)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_eq;
        input [31:0]     got;
        input [31:0]     exp;
        input [8*32-1:0] label;
        begin
            checks = checks + 1;
            if (got !== exp) begin
                $display("FAIL %0s | got=%h, exp=%h (t=%0t)", label, got, exp, $time);
                errors = errors + 1;
            end
        end
    endtask

    task clear_and_reset;
        begin
            @(negedge clk);
            rst = 1'b1;
            for (idx = 0; idx < 1024; idx = idx + 1) begin
                dut.u_imem.mem[idx] = 32'h0000_0013;
                dut.u_dmem.mem[idx] = 32'h0000_0000;
            end
            repeat (2) begin
                @(posedge clk);
                #1;
            end
        end
    endtask

    task run_until_halt;
        input [31:0]     halt_pc;
        input integer    max_cycles;
        input integer    exp_cycles;
        input [8*32-1:0] label;
        begin
            @(negedge clk);
            rst = 1'b0;
            cyc = 0;
            while ((pc_out !== halt_pc) && (cyc < max_cycles)) begin
                @(posedge clk);
                #1;
                cyc = cyc + 1;
            end
            check_eq(pc_out, halt_pc, label);
            if (exp_cycles > 0) begin
                check_eq(cyc, exp_cycles, label);
            end
        end
    endtask

    // Test 1: LUI, AUIPC, all I-type ALU, all R-type ALU, x0 immutability, shift masking
    task run_test_alu_and_upper;
        begin
            clear_and_reset();

            dut.u_imem.mem[ 0] = 32'h8000_00B7; // 0x00: lui x1, 0x80000
            dut.u_imem.mem[ 1] = 32'hFFF0_8113; // 0x04: addi x2, x1, -1
            dut.u_imem.mem[ 2] = 32'h0000_2197; // 0x08: auipc x3, 0x2
            dut.u_imem.mem[ 3] = 32'hFF60_0213; // 0x0C: addi x4, x0, -10
            dut.u_imem.mem[ 4] = 32'h00A0_0293; // 0x10: addi x5, x0, 10
            dut.u_imem.mem[ 5] = 32'h07B2_8013; // 0x14: addi x0, x5, 123
            dut.u_imem.mem[ 6] = 32'h0002_2313; // 0x18: slti x6, x4, 0
            dut.u_imem.mem[ 7] = 32'h0012_3393; // 0x1C: sltiu x7, x4, 1
            dut.u_imem.mem[ 8] = 32'hFFF2_B413; // 0x20: sltiu x8, x5, -1
            dut.u_imem.mem[ 9] = 32'hFFF2_C493; // 0x24: xori x9, x5, -1
            dut.u_imem.mem[10] = 32'h0502_E513; // 0x28: ori x10, x5, 0x50
            dut.u_imem.mem[11] = 32'h0FF2_7593; // 0x2C: andi x11, x4, 0x0FF
            dut.u_imem.mem[12] = 32'h0042_9613; // 0x30: slli x12, x5, 4
            dut.u_imem.mem[13] = 32'h0040_D693; // 0x34: srli x13, x1, 4
            dut.u_imem.mem[14] = 32'h4040_D713; // 0x38: srai x14, x1, 4
            dut.u_imem.mem[15] = 32'h0020_87B3; // 0x3C: add x15, x1, x2
            dut.u_imem.mem[16] = 32'h4042_8833; // 0x40: sub x16, x5, x4
            dut.u_imem.mem[17] = 32'h0240_0893; // 0x44: addi x17, x0, 36
            dut.u_imem.mem[18] = 32'h0112_9933; // 0x48: sll x18, x5, x17
            dut.u_imem.mem[19] = 32'h0110_D9B3; // 0x4C: srl x19, x1, x17
            dut.u_imem.mem[20] = 32'h4110_DA33; // 0x50: sra x20, x1, x17
            dut.u_imem.mem[21] = 32'h0020_AAB3; // 0x54: slt x21, x1, x2
            dut.u_imem.mem[22] = 32'h0020_BB33; // 0x58: sltu x22, x1, x2
            dut.u_imem.mem[23] = 32'h0020_CBB3; // 0x5C: xor x23, x1, x2
            dut.u_imem.mem[24] = 32'h0050_EC33; // 0x60: or x24, x1, x5
            dut.u_imem.mem[25] = 32'h0052_7CB3; // 0x64: and x25, x4, x5
            dut.u_imem.mem[26] = 32'h0000_006F; // 0x68: jal x0, 0

            run_until_halt(32'h0000_0068, 50, 26, "t1_halt");

            check_eq(dut.u_regfile.regs[0],  32'h0000_0000, "t1_x0");
            check_eq(dut.u_regfile.regs[1],  32'h8000_0000, "t1_lui");
            check_eq(dut.u_regfile.regs[2],  32'h7FFF_FFFF, "t1_addi_neg");
            check_eq(dut.u_regfile.regs[3],  32'h0000_2008, "t1_auipc");
            check_eq(dut.u_regfile.regs[4],  32'hFFFF_FFF6, "t1_x4");
            check_eq(dut.u_regfile.regs[5],  32'h0000_000A, "t1_x5");
            check_eq(dut.u_regfile.regs[6],  32'h0000_0001, "t1_slti");
            check_eq(dut.u_regfile.regs[7],  32'h0000_0000, "t1_sltiu_neg");
            check_eq(dut.u_regfile.regs[8],  32'h0000_0001, "t1_sltiu_sext");
            check_eq(dut.u_regfile.regs[9],  32'hFFFF_FFF5, "t1_xori");
            check_eq(dut.u_regfile.regs[10], 32'h0000_005A, "t1_ori");
            check_eq(dut.u_regfile.regs[11], 32'h0000_00F6, "t1_andi");
            check_eq(dut.u_regfile.regs[12], 32'h0000_00A0, "t1_slli");
            check_eq(dut.u_regfile.regs[13], 32'h0800_0000, "t1_srli");
            check_eq(dut.u_regfile.regs[14], 32'hF800_0000, "t1_srai");
            check_eq(dut.u_regfile.regs[15], 32'hFFFF_FFFF, "t1_add");
            check_eq(dut.u_regfile.regs[16], 32'h0000_0014, "t1_sub");
            check_eq(dut.u_regfile.regs[17], 32'h0000_0024, "t1_shamt36");
            check_eq(dut.u_regfile.regs[18], 32'h0000_00A0, "t1_sll");
            check_eq(dut.u_regfile.regs[19], 32'h0800_0000, "t1_srl");
            check_eq(dut.u_regfile.regs[20], 32'hF800_0000, "t1_sra");
            check_eq(dut.u_regfile.regs[21], 32'h0000_0001, "t1_slt");
            check_eq(dut.u_regfile.regs[22], 32'h0000_0000, "t1_sltu");
            check_eq(dut.u_regfile.regs[23], 32'hFFFF_FFFF, "t1_xor");
            check_eq(dut.u_regfile.regs[24], 32'h8000_000A, "t1_or");
            check_eq(dut.u_regfile.regs[25], 32'h0000_0002, "t1_and");
        end
    endtask

    // Test 2: All load/store widths (LB, LH, LW, LBU, LHU, SB, SH, SW) and offsets
    task run_test_load_store;
        begin
            clear_and_reset();

            dut.u_imem.mem[ 0] = 32'h80F0_A0B7; // 0x00: lui x1, 0x80F0A
            dut.u_imem.mem[ 1] = 32'h07F0_8093; // 0x04: addi x1, x1, 0x07F
            dut.u_imem.mem[ 2] = 32'h1000_0113; // 0x08: addi x2, x0, 0x100
            dut.u_imem.mem[ 3] = 32'h0011_2023; // 0x0C: sw x1, 0(x2)
            dut.u_imem.mem[ 4] = 32'h0001_0183; // 0x10: lb x3, 0(x2)
            dut.u_imem.mem[ 5] = 32'h0011_0203; // 0x14: lb x4, 1(x2)
            dut.u_imem.mem[ 6] = 32'h0011_4283; // 0x18: lbu x5, 1(x2)
            dut.u_imem.mem[ 7] = 32'h0021_0303; // 0x1C: lb x6, 2(x2)
            dut.u_imem.mem[ 8] = 32'h0031_0383; // 0x20: lb x7, 3(x2)
            dut.u_imem.mem[ 9] = 32'h0031_4403; // 0x24: lbu x8, 3(x2)
            dut.u_imem.mem[10] = 32'h0001_1483; // 0x28: lh x9, 0(x2)
            dut.u_imem.mem[11] = 32'h0001_5503; // 0x2C: lhu x10, 0(x2)
            dut.u_imem.mem[12] = 32'h0021_1583; // 0x30: lh x11, 2(x2)
            dut.u_imem.mem[13] = 32'h0021_5603; // 0x34: lhu x12, 2(x2)
            dut.u_imem.mem[14] = 32'h0001_2683; // 0x38: lw x13, 0(x2)
            dut.u_imem.mem[15] = 32'h0550_0713; // 0x3C: addi x14, x0, 0x55
            dut.u_imem.mem[16] = 32'h00E1_0123; // 0x40: sb x14, 2(x2)
            dut.u_imem.mem[17] = 32'h0000_17B7; // 0x44: lui x15, 0x00001
            dut.u_imem.mem[18] = 32'h2347_8793; // 0x48: addi x15, x15, 0x234
            dut.u_imem.mem[19] = 32'h00F1_1023; // 0x4C: sh x15, 0(x2)
            dut.u_imem.mem[20] = 32'h0001_2803; // 0x50: lw x16, 0(x2)
            dut.u_imem.mem[21] = 32'h0101_0893; // 0x54: addi x17, x2, 16
            dut.u_imem.mem[22] = 32'hFF08_A903; // 0x58: lw x18, -16(x17)
            dut.u_imem.mem[23] = 32'hFEE8_AE23; // 0x5C: sw x14, -4(x17)
            dut.u_imem.mem[24] = 32'h0001_2003; // 0x60: lw x0, 0(x2)
            dut.u_imem.mem[25] = 32'h0000_006F; // 0x64: jal x0, 0

            run_until_halt(32'h0000_0064, 50, 25, "t2_halt");

            check_eq(dut.u_regfile.regs[0],  32'h0000_0000, "t2_lw_x0");
            check_eq(dut.u_regfile.regs[3],  32'h0000_007F, "t2_lb_b0");
            check_eq(dut.u_regfile.regs[4],  32'hFFFF_FFA0, "t2_lb_b1");
            check_eq(dut.u_regfile.regs[5],  32'h0000_00A0, "t2_lbu_b1");
            check_eq(dut.u_regfile.regs[6],  32'hFFFF_FFF0, "t2_lb_b2");
            check_eq(dut.u_regfile.regs[7],  32'hFFFF_FF80, "t2_lb_b3");
            check_eq(dut.u_regfile.regs[8],  32'h0000_0080, "t2_lbu_b3");
            check_eq(dut.u_regfile.regs[9],  32'hFFFF_A07F, "t2_lh_h0");
            check_eq(dut.u_regfile.regs[10], 32'h0000_A07F, "t2_lhu_h0");
            check_eq(dut.u_regfile.regs[11], 32'hFFFF_80F0, "t2_lh_h1");
            check_eq(dut.u_regfile.regs[12], 32'h0000_80F0, "t2_lhu_h1");
            check_eq(dut.u_regfile.regs[13], 32'h80F0_A07F, "t2_lw_init");
            check_eq(dut.u_regfile.regs[16], 32'h8055_1234, "t2_lw_after_sb_sh");
            check_eq(dut.u_regfile.regs[18], 32'h8055_1234, "t2_lw_neg_off");
            check_eq(dut.u_dmem.mem[64],     32'h8055_1234, "t2_dmem_64");
            check_eq(dut.u_dmem.mem[67],     32'h0000_0055, "t2_dmem_67_neg_sw");
        end
    endtask

    // Test 3: All 6 branch instructions (BEQ, BNE, BLT, BGE, BLTU, BGEU) taken and not-taken
    task run_test_branches;
        begin
            clear_and_reset();

            dut.u_imem.mem[ 0] = 32'hFFF0_0093; // 0x00: addi x1, x0, -1
            dut.u_imem.mem[ 1] = 32'h0010_0113; // 0x04: addi x2, x0, 1
            dut.u_imem.mem[ 2] = 32'h0010_0193; // 0x08: addi x3, x0, 1
            dut.u_imem.mem[ 3] = 32'h0000_0513; // 0x0C: addi x10, x0, 0
            dut.u_imem.mem[ 4] = 32'h0020_8463; // 0x10: beq x1, x2, +8 (not taken)
            dut.u_imem.mem[ 5] = 32'h0015_6513; // 0x14: ori x10, x10, 1
            dut.u_imem.mem[ 6] = 32'h0031_0463; // 0x18: beq x2, x3, +8 (taken)
            dut.u_imem.mem[ 7] = 32'h7FF0_0513; // 0x1C: addi x10, x0, 0x7FF (skipped)
            dut.u_imem.mem[ 8] = 32'h0031_1463; // 0x20: bne x2, x3, +8 (not taken)
            dut.u_imem.mem[ 9] = 32'h0025_6513; // 0x24: ori x10, x10, 2
            dut.u_imem.mem[10] = 32'h0020_9463; // 0x28: bne x1, x2, +8 (taken)
            dut.u_imem.mem[11] = 32'h7FF0_0513; // 0x2C: addi x10, x0, 0x7FF (skipped)
            dut.u_imem.mem[12] = 32'h0011_4463; // 0x30: blt x2, x1, +8 (not taken)
            dut.u_imem.mem[13] = 32'h0045_6513; // 0x34: ori x10, x10, 4
            dut.u_imem.mem[14] = 32'h0020_C463; // 0x38: blt x1, x2, +8 (taken)
            dut.u_imem.mem[15] = 32'h7FF0_0513; // 0x3C: addi x10, x0, 0x7FF (skipped)
            dut.u_imem.mem[16] = 32'h0020_D463; // 0x40: bge x1, x2, +8 (not taken)
            dut.u_imem.mem[17] = 32'h0085_6513; // 0x44: ori x10, x10, 8
            dut.u_imem.mem[18] = 32'h0031_5463; // 0x48: bge x2, x3, +8 (taken)
            dut.u_imem.mem[19] = 32'h7FF0_0513; // 0x4C: addi x10, x0, 0x7FF (skipped)
            dut.u_imem.mem[20] = 32'h0020_E463; // 0x50: bltu x1, x2, +8 (not taken)
            dut.u_imem.mem[21] = 32'h0105_6513; // 0x54: ori x10, x10, 16
            dut.u_imem.mem[22] = 32'h0011_6463; // 0x58: bltu x2, x1, +8 (taken)
            dut.u_imem.mem[23] = 32'h7FF0_0513; // 0x5C: addi x10, x0, 0x7FF (skipped)
            dut.u_imem.mem[24] = 32'h0011_7463; // 0x60: bgeu x2, x1, +8 (not taken)
            dut.u_imem.mem[25] = 32'h0205_6513; // 0x64: ori x10, x10, 32
            dut.u_imem.mem[26] = 32'h0020_F463; // 0x68: bgeu x1, x2, +8 (taken)
            dut.u_imem.mem[27] = 32'h7FF0_0513; // 0x6C: addi x10, x0, 0x7FF (skipped)
            dut.u_imem.mem[28] = 32'h0000_006F; // 0x70: jal x0, 0

            run_until_halt(32'h0000_0070, 50, 22, "t3_halt");

            check_eq(dut.u_regfile.regs[10], 32'h0000_003F, "t3_branch_mask");
        end
    endtask

    // Test 4: JAL, JALR subroutine call/return, rd==rs1, bit-0 clearing, negative offset
    task run_test_jumps;
        begin
            clear_and_reset();

            dut.u_imem.mem[ 0] = 32'h0050_0513; // 0x00: addi x10, x0, 5
            dut.u_imem.mem[ 1] = 32'h0100_00EF; // 0x04: jal x1, +16 (-> 0x14)
            dut.u_imem.mem[ 2] = 32'h0015_0593; // 0x08: addi x11, x10, 1
            dut.u_imem.mem[ 3] = 32'h0250_0293; // 0x0C: addi x5, x0, 0x25
            dut.u_imem.mem[ 4] = 32'h0002_82E7; // 0x10: jalr x5, 0(x5) (-> 0x24)
            dut.u_imem.mem[ 5] = 32'h00A5_0533; // 0x14: add x10, x10, x10
            dut.u_imem.mem[ 6] = 32'h0055_0513; // 0x18: addi x10, x10, 5
            dut.u_imem.mem[ 7] = 32'h0000_8067; // 0x1C: jalr x0, 0(x1) (-> 0x08)
            dut.u_imem.mem[ 8] = 32'h3E70_0613; // 0x20: addi x12, x0, 999 (skipped)
            dut.u_imem.mem[ 9] = 32'h04D0_0613; // 0x24: addi x12, x0, 77
            dut.u_imem.mem[10] = 32'h0340_0313; // 0x28: addi x6, x0, 0x34
            dut.u_imem.mem[11] = 32'hFFC3_03E7; // 0x2C: jalr x7, -4(x6) (-> 0x30)
            dut.u_imem.mem[12] = 32'h0000_006F; // 0x30: jal x0, 0

            run_until_halt(32'h0000_0030, 30, 11, "t4_halt");

            check_eq(dut.u_regfile.regs[0],  32'h0000_0000, "t4_x0");
            check_eq(dut.u_regfile.regs[1],  32'h0000_0008, "t4_jal_link");
            check_eq(dut.u_regfile.regs[5],  32'h0000_0014, "t4_jalr_rd_eq_rs1");
            check_eq(dut.u_regfile.regs[7],  32'h0000_0030, "t4_jalr_neg_link");
            check_eq(dut.u_regfile.regs[10], 32'h0000_000F, "t4_fn_ret");
            check_eq(dut.u_regfile.regs[11], 32'h0000_0010, "t4_post_ret");
            check_eq(dut.u_regfile.regs[12], 32'h0000_004D, "t4_lsb_clear");
        end
    endtask

    // Test 5: End-to-end array sum/max/min in DMEM and Fibonacci(10)
    task run_test_algorithms;
        begin
            clear_and_reset();

            dut.u_dmem.mem[0] = 32'hFFFF_FFF4; // -12
            dut.u_dmem.mem[1] = 32'h0000_0007; // 7
            dut.u_dmem.mem[2] = 32'h0000_0019; // 25
            dut.u_dmem.mem[3] = 32'hFFFF_FFFD; // -3
            dut.u_dmem.mem[4] = 32'h0000_0012; // 18

            dut.u_imem.mem[ 0] = 32'h0000_0093; // 0x00: addi x1, x0, 0
            dut.u_imem.mem[ 1] = 32'h0140_0113; // 0x04: addi x2, x0, 20
            dut.u_imem.mem[ 2] = 32'h0000_0193; // 0x08: addi x3, x0, 0
            dut.u_imem.mem[ 3] = 32'h0000_A203; // 0x0C: lw x4, 0(x1)
            dut.u_imem.mem[ 4] = 32'h0000_A283; // 0x10: lw x5, 0(x1)
            dut.u_imem.mem[ 5] = 32'h0000_A303; // 0x14: lw x6, 0(x1)
            dut.u_imem.mem[ 6] = 32'h0061_81B3; // 0x18: add x3, x3, x6
            dut.u_imem.mem[ 7] = 32'h0062_5463; // 0x1C: bge x4, x6, +8
            dut.u_imem.mem[ 8] = 32'h0003_0213; // 0x20: addi x4, x6, 0
            dut.u_imem.mem[ 9] = 32'h0053_5463; // 0x24: bge x6, x5, +8
            dut.u_imem.mem[10] = 32'h0003_0293; // 0x28: addi x5, x6, 0
            dut.u_imem.mem[11] = 32'h0040_8093; // 0x2C: addi x1, x1, 4
            dut.u_imem.mem[12] = 32'hFE20_C2E3; // 0x30: blt x1, x2, -28
            dut.u_imem.mem[13] = 32'h0030_2A23; // 0x34: sw x3, 20(x0)
            dut.u_imem.mem[14] = 32'h0040_2C23; // 0x38: sw x4, 24(x0)
            dut.u_imem.mem[15] = 32'h0050_2E23; // 0x3C: sw x5, 28(x0)
            dut.u_imem.mem[16] = 32'h0000_0513; // 0x40: addi x10, x0, 0
            dut.u_imem.mem[17] = 32'h0010_0593; // 0x44: addi x11, x0, 1
            dut.u_imem.mem[18] = 32'h0000_0613; // 0x48: addi x12, x0, 0
            dut.u_imem.mem[19] = 32'h00A0_0693; // 0x4C: addi x13, x0, 10
            dut.u_imem.mem[20] = 32'h00B5_0733; // 0x50: add x14, x10, x11
            dut.u_imem.mem[21] = 32'h0005_8513; // 0x54: addi x10, x11, 0
            dut.u_imem.mem[22] = 32'h0007_0593; // 0x58: addi x11, x14, 0
            dut.u_imem.mem[23] = 32'h0016_0613; // 0x5C: addi x12, x12, 1
            dut.u_imem.mem[24] = 32'hFED6_48E3; // 0x60: blt x12, x13, -16
            dut.u_imem.mem[25] = 32'h02A0_2023; // 0x64: sw x10, 32(x0)
            dut.u_imem.mem[26] = 32'h0000_006F; // 0x68: jal x0, 0

            run_until_halt(32'h0000_0068, 200, 0, "t5_halt");

            check_eq(dut.u_dmem.mem[5],      32'h0000_0023, "t5_array_sum");
            check_eq(dut.u_dmem.mem[6],      32'h0000_0019, "t5_array_max");
            check_eq(dut.u_dmem.mem[7],      32'hFFFF_FFF4, "t5_array_min");
            check_eq(dut.u_dmem.mem[8],      32'h0000_0037, "t5_fib10");
            check_eq(dut.u_regfile.regs[10], 32'h0000_0037, "t5_reg_fib10");
        end
    endtask

    initial begin
        $dumpfile("tb_directed_tests.vcd");
        $dumpvars(0, tb_directed_tests);

        errors = 0;
        checks = 0;
        rst    = 1'b1;
        #1;

        run_test_alu_and_upper();
        run_test_load_store();
        run_test_branches();
        run_test_jumps();
        run_test_algorithms();

        if (errors == 0) begin
            $display("PASS: tb_directed_tests (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_directed_tests (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
