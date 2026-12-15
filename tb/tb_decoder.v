`timescale 1ns/1ps

module tb_decoder;
    reg  [31:0] instr;
    wire [6:0]  opcode;
    wire [4:0]  rd;
    wire [2:0]  funct3;
    wire [4:0]  rs1;
    wire [4:0]  rs2;
    wire [6:0]  funct7;

    integer errors;
    integer checks;
    integer bit_idx;

    decoder dut (
        .instr  (instr),
        .opcode (opcode),
        .rd     (rd),
        .funct3 (funct3),
        .rs1    (rs1),
        .rs2    (rs2),
        .funct7 (funct7)
    );

    task check;
        input [31:0] in_instr;
        input [6:0]  exp_opcode;
        input [4:0]  exp_rd;
        input [2:0]  exp_funct3;
        input [4:0]  exp_rs1;
        input [4:0]  exp_rs2;
        input [6:0]  exp_funct7;
        begin
            instr = in_instr;
            #10;
            checks = checks + 1;
            if ({funct7, rs2, rs1, funct3, rd, opcode} !==
                {exp_funct7, exp_rs2, exp_rs1, exp_funct3, exp_rd, exp_opcode}) begin
                $display("FAIL instr=%h | got op=%b rd=%0d f3=%b rs1=%0d rs2=%0d f7=%b | exp op=%b rd=%0d f3=%b rs1=%0d rs2=%0d f7=%b",
                         in_instr,
                         opcode, rd, funct3, rs1, rs2, funct7,
                         exp_opcode, exp_rd, exp_funct3, exp_rs1, exp_rs2, exp_funct7);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_decoder.vcd");
        $dumpvars(0, tb_decoder);

        errors = 0;
        checks = 0;
        instr  = 32'd0;

        // Boundary patterns
        check(32'h0000_0000, 7'b0000000, 5'd0,  3'b000, 5'd0,  5'd0,  7'b0000000);
        check(32'hFFFF_FFFF, 7'b1111111, 5'd31, 3'b111, 5'd31, 5'd31, 7'b1111111);
        check(32'hAAAA_AAAA, 7'b0101010, 5'd21, 3'b010, 5'd21, 5'd10, 7'b1010101);
        check(32'h5555_5555, 7'b1010101, 5'd10, 3'b101, 5'd10, 5'd21, 7'b0101010);

        // R-type: ADD x3, x1, x2 and SUB x31, x16, x15
        check({7'b0000000, 5'd2,  5'd1,  3'b000, 5'd3,  7'b0110011},
              7'b0110011, 5'd3,  3'b000, 5'd1,  5'd2,  7'b0000000);
        check({7'b0100000, 5'd15, 5'd16, 3'b000, 5'd31, 7'b0110011},
              7'b0110011, 5'd31, 3'b000, 5'd16, 5'd15, 7'b0100000);

        // I-type: ADDI x1, x0, 0x7FF and SRAI x5, x6, 17
        check({12'h7FF, 5'd0, 3'b000, 5'd1, 7'b0010011},
              7'b0010011, 5'd1, 3'b000, 5'd0, 5'b11111, 7'b0111111);
        check({7'b0100000, 5'd17, 5'd6, 3'b101, 5'd5, 7'b0010011},
              7'b0010011, 5'd5, 3'b101, 5'd6, 5'd17, 7'b0100000);

        // Load & JALR: LW x10, -4(x2) and JALR x0, 0(x1)
        check({12'hFFC, 5'd2, 3'b010, 5'd10, 7'b0000011},
              7'b0000011, 5'd10, 3'b010, 5'd2, 5'b11100, 7'b1111111);
        check({12'h000, 5'd1, 3'b000, 5'd0, 7'b1100111},
              7'b1100111, 5'd0,  3'b000, 5'd1, 5'b00000, 7'b0000000);

        // S-type: SW x9, 12(x8)
        check({7'b0000000, 5'd9, 5'd8, 3'b010, 5'd12, 7'b0100011},
              7'b0100011, 5'd12, 3'b010, 5'd8, 5'd9, 7'b0000000);

        // B-type: BEQ x4, x7, -8 (imm = 0x1FF8)
        check({1'b1, 6'b111111, 5'd7, 5'd4, 3'b000, 4'b1100, 1'b1, 7'b1100011},
              7'b1100011, 5'b11001, 3'b000, 5'd4, 5'd7, 7'b1111111);

        // U-type & J-type: LUI x12, 0xABCDE and JAL x1, 0x00004
        check({20'hABCDE, 5'd12, 7'b0110111},
              7'b0110111, 5'd12, 3'b110, 5'd27, 5'd28, 7'b1010101);
        check({1'b0, 10'b0000000010, 1'b0, 8'h00, 5'd1, 7'b1101111},
              7'b1101111, 5'd1,  3'b000, 5'd0,  5'd4,  7'b0000000);

        // Walking-1 across all 32 bits to verify exact slice alignment
        for (bit_idx = 0; bit_idx < 32; bit_idx = bit_idx + 1) begin : walk_one
            reg [31:0] vec;
            vec = (32'd1 << bit_idx);
            check(vec, vec[6:0], vec[11:7], vec[14:12], vec[19:15], vec[24:20], vec[31:25]);
        end

        if (errors == 0) begin
            $display("PASS: tb_decoder (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_decoder (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
