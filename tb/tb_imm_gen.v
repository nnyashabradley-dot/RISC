`timescale 1ns/1ps

module tb_imm_gen;
    reg  [31:0] instr;
    wire [31:0] imm;

    integer errors;
    integer checks;

    imm_gen dut (
        .instr (instr),
        .imm   (imm)
    );

    task check;
        input [31:0] in_instr;
        input [31:0] exp_imm;
        begin
            instr = in_instr;
            #10;
            checks = checks + 1;
            if (imm !== exp_imm) begin
                $display("FAIL instr=%h (op=%b) | got imm=%h, exp imm=%h",
                         in_instr, in_instr[6:0], imm, exp_imm);
                errors = errors + 1;
            end
        end
    endtask

    // Encoders for self-checking reference values
    function [31:0] enc_i;
        input [11:0] imm12;
        input [4:0]  rs1;
        input [2:0]  funct3;
        input [4:0]  rd;
        input [6:0]  opcode;
        begin
            enc_i = {imm12, rs1, funct3, rd, opcode};
        end
    endfunction

    function [31:0] enc_s;
        input [11:0] imm12;
        input [4:0]  rs2;
        input [4:0]  rs1;
        input [2:0]  funct3;
        begin
            enc_s = {imm12[11:5], rs2, rs1, funct3, imm12[4:0], 7'b0100011};
        end
    endfunction

    function [31:0] enc_b;
        input [12:0] imm13;
        input [4:0]  rs2;
        input [4:0]  rs1;
        input [2:0]  funct3;
        begin
            enc_b = {imm13[12], imm13[10:5], rs2, rs1, funct3, imm13[4:1], imm13[11], 7'b1100011};
        end
    endfunction

    function [31:0] enc_u;
        input [19:0] imm20;
        input [4:0]  rd;
        input [6:0]  opcode;
        begin
            enc_u = {imm20, rd, opcode};
        end
    endfunction

    function [31:0] enc_j;
        input [20:0] imm21;
        input [4:0]  rd;
        begin
            enc_j = {imm21[20], imm21[10:1], imm21[11], imm21[19:12], rd, 7'b1101111};
        end
    endfunction

    initial begin
        $dumpfile("tb_imm_gen.vcd");
        $dumpvars(0, tb_imm_gen);

        errors = 0;
        checks = 0;
        instr  = 32'd0;

        // I-type: OP_IMM (0010011)
        check(enc_i(12'h000, 5'd1, 3'b000, 5'd2, 7'b0010011), 32'h0000_0000);
        check(enc_i(12'h001, 5'd1, 3'b000, 5'd2, 7'b0010011), 32'h0000_0001);
        check(enc_i(12'h7FF, 5'd3, 3'b010, 5'd4, 7'b0010011), 32'h0000_07FF);
        check(enc_i(12'hFFF, 5'd1, 3'b000, 5'd2, 7'b0010011), 32'hFFFF_FFFF);
        check(enc_i(12'h800, 5'd5, 3'b100, 5'd6, 7'b0010011), 32'hFFFF_F800);
        // SRAI bit 30 set -> imm[10]=1 (0x405 for shamt=5)
        check(enc_i(12'h405, 5'd7, 3'b101, 5'd8, 7'b0010011), 32'h0000_0405);

        // I-type: OP_LOAD (0000011)
        check(enc_i(12'h010, 5'd2, 3'b010, 5'd10, 7'b0000011), 32'h0000_0010);
        check(enc_i(12'hFFC, 5'd2, 3'b010, 5'd11, 7'b0000011), 32'hFFFF_FFFC);

        // I-type: OP_JALR (1100111)
        check(enc_i(12'h004, 5'd1, 3'b000, 5'd0, 7'b1100111), 32'h0000_0004);
        check(enc_i(12'hFE0, 5'd1, 3'b000, 5'd1, 7'b1100111), 32'hFFFF_FFE0);

        // S-type: OP_STORE (0100011)
        check(enc_s(12'h000, 5'd3, 5'd2, 3'b010), 32'h0000_0000);
        check(enc_s(12'h004, 5'd3, 5'd2, 3'b010), 32'h0000_0004);
        check(enc_s(12'h7FF, 5'd4, 5'd5, 3'b001), 32'h0000_07FF);
        check(enc_s(12'hA55, 5'd6, 5'd7, 3'b000), 32'hFFFF_FA55);
        check(enc_s(12'h800, 5'd8, 5'd9, 3'b010), 32'hFFFF_F800);

        // B-type: OP_BRANCH (1100011) - bit 0 always 0
        check(enc_b(13'h0000, 5'd1, 5'd2, 3'b000), 32'h0000_0000);
        check(enc_b(13'h0008, 5'd1, 5'd2, 3'b001), 32'h0000_0008);
        check(enc_b(13'h0800, 5'd1, 5'd2, 3'b100), 32'h0000_0800); // imm[11] = instr[7]
        check(enc_b(13'h0FFE, 5'd1, 5'd2, 3'b101), 32'h0000_0FFE); // max positive
        check(enc_b(13'h1FFC, 5'd1, 5'd2, 3'b110), 32'hFFFF_FFFC); // -4
        check(enc_b(13'h1554, 5'd3, 5'd4, 3'b111), 32'hFFFF_F554); // alternating bits
        check(enc_b(13'h1000, 5'd3, 5'd4, 3'b000), 32'hFFFF_F000); // -4096

        // U-type: LUI (0110111) and AUIPC (0010111)
        check(enc_u(20'h00000, 5'd5, 7'b0110111), 32'h0000_0000);
        check(enc_u(20'h12345, 5'd5, 7'b0110111), 32'h1234_5000);
        check(enc_u(20'h80000, 5'd6, 7'b0110111), 32'h8000_0000);
        check(enc_u(20'hFFFFF, 5'd7, 7'b0010111), 32'hFFFF_F000);
        check(enc_u(20'hABCDE, 5'd8, 7'b0010111), 32'hABCD_E000);

        // J-type: JAL (1101111) - bit 0 always 0
        check(enc_j(21'h000000, 5'd1), 32'h0000_0000);
        check(enc_j(21'h000004, 5'd1), 32'h0000_0004);
        check(enc_j(21'h000800, 5'd1), 32'h0000_0800); // imm[11] = instr[20]
        check(enc_j(21'h0FF000, 5'd1), 32'h000F_F000); // imm[19:12] = instr[19:12]
        check(enc_j(21'h0FFFFE, 5'd1), 32'h000F_FFFE); // max positive
        check(enc_j(21'h1FFFFC, 5'd1), 32'hFFFF_FFFC); // -4
        check(enc_j(21'h155554, 5'd0), 32'hFFF5_5554); // alternating bits
        check(enc_j(21'h100000, 5'd1), 32'hFFF0_0000); // -1048576

        // R-type (0110011) and undefined opcodes must output 0
        check(32'hDEAD_BEEF & ~32'h0000_007F | 32'h0000_0033, 32'h0000_0000);
        check(32'hFFFF_FFFF & ~32'h0000_007F | 32'h0000_0000, 32'h0000_0000);
        check(32'hFFFF_FFFF, 32'h0000_0000);

        if (errors == 0) begin
            $display("PASS: tb_imm_gen (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_imm_gen (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
