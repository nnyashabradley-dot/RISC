`timescale 1ns/1ps

module tb_branch_comp;
    reg  [31:0] a;
    reg  [31:0] b;
    reg  [2:0]  funct3;
    wire        taken;

    integer errors;
    integer checks;

    branch_comp dut (
        .a      (a),
        .b      (b),
        .funct3 (funct3),
        .taken  (taken)
    );

    localparam [2:0] FUNCT3_BEQ  = 3'b000;
    localparam [2:0] FUNCT3_BNE  = 3'b001;
    localparam [2:0] FUNCT3_BLT  = 3'b100;
    localparam [2:0] FUNCT3_BGE  = 3'b101;
    localparam [2:0] FUNCT3_BLTU = 3'b110;
    localparam [2:0] FUNCT3_BGEU = 3'b111;

    task check;
        input [31:0] in_a;
        input [31:0] in_b;
        input [2:0]  in_f3;
        input        exp_taken;
        begin
            a      = in_a;
            b      = in_b;
            funct3 = in_f3;
            #10;
            checks = checks + 1;
            if (taken !== exp_taken) begin
                $display("FAIL f3=%b a=%h b=%h | got taken=%b, exp=%b",
                         in_f3, in_a, in_b, taken, exp_taken);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_branch_comp.vcd");
        $dumpvars(0, tb_branch_comp);

        errors = 0;
        checks = 0;

        // BEQ
        check(32'h0000_0000, 32'h0000_0000, FUNCT3_BEQ, 1'b1);
        check(32'hDEAD_BEEF, 32'hDEAD_BEEF, FUNCT3_BEQ, 1'b1);
        check(32'h0000_0001, 32'h0000_0002, FUNCT3_BEQ, 1'b0);
        check(32'h8000_0000, 32'h0000_0000, FUNCT3_BEQ, 1'b0);

        // BNE
        check(32'h0000_0000, 32'h0000_0000, FUNCT3_BNE, 1'b0);
        check(32'hCAFE_BABE, 32'hCAFE_BABE, FUNCT3_BNE, 1'b0);
        check(32'h0000_0001, 32'hFFFF_FFFF, FUNCT3_BNE, 1'b1);

        // BLT (signed)
        check(32'hFFFF_FFFF, 32'h0000_0001, FUNCT3_BLT, 1'b1); // -1 < 1
        check(32'h0000_0001, 32'hFFFF_FFFF, FUNCT3_BLT, 1'b0); // 1 < -1
        check(32'h8000_0000, 32'h7FFF_FFFF, FUNCT3_BLT, 1'b1); // INT_MIN < INT_MAX
        check(32'hFFFF_FFFE, 32'hFFFF_FFFF, FUNCT3_BLT, 1'b1); // -2 < -1
        check(32'h0000_0005, 32'h0000_0005, FUNCT3_BLT, 1'b0); // equal

        // BGE (signed)
        check(32'hFFFF_FFFF, 32'h0000_0001, FUNCT3_BGE, 1'b0); // -1 >= 1
        check(32'h0000_0001, 32'hFFFF_FFFF, FUNCT3_BGE, 1'b1); // 1 >= -1
        check(32'h7FFF_FFFF, 32'h8000_0000, FUNCT3_BGE, 1'b1); // INT_MAX >= INT_MIN
        check(32'hFFFF_FFFE, 32'hFFFF_FFFE, FUNCT3_BGE, 1'b1); // -2 >= -2
        check(32'h0000_0000, 32'hFFFF_FFFF, FUNCT3_BGE, 1'b1); // 0 >= -1

        // BLTU (unsigned)
        check(32'h0000_0001, 32'hFFFF_FFFF, FUNCT3_BLTU, 1'b1); // 1 < 0xFFFFFFFF
        check(32'hFFFF_FFFF, 32'h0000_0001, FUNCT3_BLTU, 1'b0); // 0xFFFFFFFF < 1
        check(32'h7FFF_FFFF, 32'h8000_0000, FUNCT3_BLTU, 1'b1); // 0x7FFFFFFF < 0x80000000
        check(32'h8000_0000, 32'h8000_0000, FUNCT3_BLTU, 1'b0); // equal

        // BGEU (unsigned)
        check(32'hFFFF_FFFF, 32'h0000_0001, FUNCT3_BGEU, 1'b1); // 0xFFFFFFFF >= 1
        check(32'h0000_0001, 32'hFFFF_FFFF, FUNCT3_BGEU, 1'b0); // 1 >= 0xFFFFFFFF
        check(32'h8000_0000, 32'h7FFF_FFFF, FUNCT3_BGEU, 1'b1); // 0x80000000 >= 0x7FFFFFFF
        check(32'h0000_0000, 32'h0000_0000, FUNCT3_BGEU, 1'b1); // equal

        // Invalid funct3 encodings must deassert taken
        check(32'h0000_0000, 32'h0000_0000, 3'b010, 1'b0);
        check(32'h0000_0001, 32'h0000_0002, 3'b010, 1'b0);
        check(32'hFFFF_FFFF, 32'h0000_0001, 3'b011, 1'b0);

        if (errors == 0) begin
            $display("PASS: tb_branch_comp (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_branch_comp (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
