`timescale 1ns/1ps

module tb_top;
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
        input [31:0] got;
        input [31:0] exp;
        input [8*24-1:0] label;
        begin
            checks = checks + 1;
            if (got !== exp) begin
                $display("FAIL %0s | got=%h, exp=%h (t=%0t)", label, got, exp, $time);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_top.vcd");
        $dumpvars(0, tb_top);

        errors = 0;
        checks = 0;
        rst    = 1'b1;

        // Allow submodule initial blocks to complete before loading program
        #1;

        // Program exercising U-type, R/I-type, x0, loads/stores, branches, JAL, JALR
        dut.u_imem.mem[0]  = 32'h1234_50B7; // 0x00: lui   x1, 0x12345
        dut.u_imem.mem[1]  = 32'h0000_1117; // 0x04: auipc x2, 0x1
        dut.u_imem.mem[2]  = 32'h00F0_0193; // 0x08: addi  x3, x0, 15
        dut.u_imem.mem[3]  = 32'hFFC0_0213; // 0x0C: addi  x4, x0, -4
        dut.u_imem.mem[4]  = 32'h0631_8013; // 0x10: addi  x0, x3, 99 (x0 stays 0)
        dut.u_imem.mem[5]  = 32'h0041_82B3; // 0x14: add   x5, x3, x4
        dut.u_imem.mem[6]  = 32'h4041_8333; // 0x18: sub   x6, x3, x4
        dut.u_imem.mem[7]  = 32'h0032_23B3; // 0x1C: slt   x7, x4, x3
        dut.u_imem.mem[8]  = 32'h0032_3433; // 0x20: sltu  x8, x4, x3
        dut.u_imem.mem[9]  = 32'h4012_5493; // 0x24: srai  x9, x4, 1
        dut.u_imem.mem[10] = 32'h0021_9513; // 0x28: slli  x10, x3, 2
        dut.u_imem.mem[11] = 32'h0041_C5B3; // 0x2C: xor   x11, x3, x4
        dut.u_imem.mem[12] = 32'hF800_0613; // 0x30: addi  x12, x0, -128
        dut.u_imem.mem[13] = 32'h00C0_2023; // 0x34: sw    x12, 0(x0)
        dut.u_imem.mem[14] = 32'h0000_0683; // 0x38: lb    x13, 0(x0)
        dut.u_imem.mem[15] = 32'h0000_4703; // 0x3C: lbu   x14, 0(x0)
        dut.u_imem.mem[16] = 32'h0030_00A3; // 0x40: sb    x3, 1(x0)
        dut.u_imem.mem[17] = 32'h0000_1783; // 0x44: lh    x15, 0(x0)
        dut.u_imem.mem[18] = 32'h0000_2803; // 0x48: lw    x16, 0(x0)
        dut.u_imem.mem[19] = 32'h00E6_8463; // 0x4C: beq   x13, x14, +8 (not taken)
        dut.u_imem.mem[20] = 32'h00E6_9463; // 0x50: bne   x13, x14, +8 (taken -> 0x58)
        dut.u_imem.mem[21] = 32'h3E70_0893; // 0x54: addi  x17, x0, 999 (skipped)
        dut.u_imem.mem[22] = 32'h0000_0913; // 0x58: addi  x18, x0, 0
        dut.u_imem.mem[23] = 32'h0010_0993; // 0x5C: addi  x19, x0, 1
        dut.u_imem.mem[24] = 32'h0040_0A13; // 0x60: addi  x20, x0, 4
        dut.u_imem.mem[25] = 32'h0139_0933; // 0x64: add   x18, x18, x19
        dut.u_imem.mem[26] = 32'h0019_8993; // 0x68: addi  x19, x19, 1
        dut.u_imem.mem[27] = 32'hFF49_CCE3; // 0x6C: blt   x19, x20, -8 (-> 0x64)
        dut.u_imem.mem[28] = 32'h0080_0AEF; // 0x70: jal   x21, +8 (-> 0x78)
        dut.u_imem.mem[29] = 32'h3780_0B13; // 0x74: addi  x22, x0, 888 (skipped)
        dut.u_imem.mem[30] = 32'h0850_0B93; // 0x78: addi  x23, x0, 0x85
        dut.u_imem.mem[31] = 32'h000B_8C67; // 0x7C: jalr  x24, 0(x23) (-> 0x84)
        dut.u_imem.mem[32] = 32'h3090_0C93; // 0x80: addi  x25, x0, 777 (skipped)
        dut.u_imem.mem[33] = 32'h02A0_0D13; // 0x84: addi  x26, x0, 42
        dut.u_imem.mem[34] = 32'h0000_006F; // 0x88: jal   x0, 0 (halt)

        // Hold reset for 2 cycles and verify PC stays at reset vector
        repeat (2) begin
            @(posedge clk);
            #1;
            check_eq(pc_out, 32'h0000_0000, "reset_pc");
            check_eq(instr_out, 32'h1234_50B7, "reset_instr");
        end

        // Release reset and step through the full program
        @(negedge clk);
        rst = 1'b0;

        for (cyc = 0; cyc < 38; cyc = cyc + 1) begin
            @(posedge clk);
            #1;
        end

        // Verify halt PC and instruction
        check_eq(pc_out, 32'h0000_0088, "halt_pc");
        check_eq(instr_out, 32'h0000_006F, "halt_instr");

        // Verify architectural register values
        check_eq(dut.u_regfile.regs[0],  32'h0000_0000, "x0");
        check_eq(dut.u_regfile.regs[1],  32'h1234_5000, "x1_lui");
        check_eq(dut.u_regfile.regs[2],  32'h0000_1004, "x2_auipc");
        check_eq(dut.u_regfile.regs[3],  32'h0000_000F, "x3_addi");
        check_eq(dut.u_regfile.regs[4],  32'hFFFF_FFFC, "x4_addi_neg");
        check_eq(dut.u_regfile.regs[5],  32'h0000_000B, "x5_add");
        check_eq(dut.u_regfile.regs[6],  32'h0000_0013, "x6_sub");
        check_eq(dut.u_regfile.regs[7],  32'h0000_0001, "x7_slt");
        check_eq(dut.u_regfile.regs[8],  32'h0000_0000, "x8_sltu");
        check_eq(dut.u_regfile.regs[9],  32'hFFFF_FFFE, "x9_srai");
        check_eq(dut.u_regfile.regs[10], 32'h0000_003C, "x10_slli");
        check_eq(dut.u_regfile.regs[11], 32'hFFFF_FFF3, "x11_xor");
        check_eq(dut.u_regfile.regs[12], 32'hFFFF_FF80, "x12_addi");
        check_eq(dut.u_regfile.regs[13], 32'hFFFF_FF80, "x13_lb");
        check_eq(dut.u_regfile.regs[14], 32'h0000_0080, "x14_lbu");
        check_eq(dut.u_regfile.regs[15], 32'h0000_0F80, "x15_lh");
        check_eq(dut.u_regfile.regs[16], 32'hFFFF_0F80, "x16_lw");
        check_eq(dut.u_regfile.regs[17], 32'h0000_0000, "x17_bne_skip");
        check_eq(dut.u_regfile.regs[18], 32'h0000_0006, "x18_loop_sum");
        check_eq(dut.u_regfile.regs[19], 32'h0000_0004, "x19_loop_idx");
        check_eq(dut.u_regfile.regs[20], 32'h0000_0004, "x20_limit");
        check_eq(dut.u_regfile.regs[21], 32'h0000_0074, "x21_jal_link");
        check_eq(dut.u_regfile.regs[22], 32'h0000_0000, "x22_jal_skip");
        check_eq(dut.u_regfile.regs[23], 32'h0000_0085, "x23_jalr_base");
        check_eq(dut.u_regfile.regs[24], 32'h0000_0080, "x24_jalr_link");
        check_eq(dut.u_regfile.regs[25], 32'h0000_0000, "x25_jalr_skip");
        check_eq(dut.u_regfile.regs[26], 32'h0000_002A, "x26_post_jalr");

        // Verify data memory state after SW and SB
        check_eq(dut.u_dmem.mem[0], 32'hFFFF_0F80, "dmem_word0");

        // Verify synchronous reset mid-run restores PC=0 and clears registers
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);
        #1;
        check_eq(pc_out, 32'h0000_0000, "midrun_reset_pc");
        for (idx = 0; idx < 32; idx = idx + 1) begin
            check_eq(dut.u_regfile.regs[idx], 32'h0000_0000, "midrun_reset_reg");
        end

        if (errors == 0) begin
            $display("PASS: tb_top (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_top (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
