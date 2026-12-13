`timescale 1ns/1ps
`include "defs.vh"

module tb_alu;
    reg  [31:0] a;
    reg  [31:0] b;
    reg  [3:0]  alu_op;
    wire [31:0] result;
    wire        zero;

    integer errors;
    integer checks;

    alu dut (
        .a      (a),
        .b      (b),
        .alu_op (alu_op),
        .result (result),
        .zero   (zero)
    );

    task check;
        input [31:0] in_a;
        input [31:0] in_b;
        input [3:0]  in_op;
        input [31:0] exp_res;
        input        exp_zero;
        begin
            a      = in_a;
            b      = in_b;
            alu_op = in_op;
            #10;
            checks = checks + 1;
            if (result !== exp_res || zero !== exp_zero) begin
                $display("FAIL op=%h a=%h b=%h | got res=%h zero=%b, exp res=%h zero=%b",
                         in_op, in_a, in_b, result, zero, exp_res, exp_zero);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_alu.vcd");
        $dumpvars(0, tb_alu);

        errors = 0;
        checks = 0;

        // ADD
        check(32'h0000_0005, 32'h0000_0007, `ALU_ADD, 32'h0000_000C, 1'b0);
        check(32'hFFFF_FFFF, 32'h0000_0001, `ALU_ADD, 32'h0000_0000, 1'b1);

        // SUB
        check(32'h0000_0010, 32'h0000_0006, `ALU_SUB, 32'h0000_000A, 1'b0);
        check(32'h1234_5678, 32'h1234_5678, `ALU_SUB, 32'h0000_0000, 1'b1);
        check(32'h0000_0000, 32'h0000_0001, `ALU_SUB, 32'hFFFF_FFFF, 1'b0);

        // AND, OR, XOR
        check(32'hF0F0_0F0F, 32'hFF00_FF00, `ALU_AND, 32'hF000_0F00, 1'b0);
        check(32'hF0F0_0F0F, 32'h0F0F_F0F0, `ALU_AND, 32'h0000_0000, 1'b1);
        check(32'hF000_000F, 32'h0FF0_00F0, `ALU_OR,  32'hFFF0_00FF, 1'b0);
        check(32'hAAAA_5555, 32'hFFFF_0000, `ALU_XOR, 32'h5555_5555, 1'b0);
        check(32'hDEAD_BEEF, 32'hDEAD_BEEF, `ALU_XOR, 32'h0000_0000, 1'b1);

        // SRL, SRA, SLL (only lower 5 bits of b used)
        check(32'h8000_0004, 32'h0000_0001, `ALU_SRL, 32'h4000_0002, 1'b0);
        check(32'h8000_0004, 32'h0000_0021, `ALU_SRL, 32'h4000_0002, 1'b0);
        check(32'h8000_0004, 32'h0000_0001, `ALU_SRA, 32'hC000_0002, 1'b0);
        check(32'h8000_0000, 32'h0000_001F, `ALU_SRA, 32'hFFFF_FFFF, 1'b0);
        check(32'h7000_0000, 32'h0000_0004, `ALU_SRA, 32'h0700_0000, 1'b0);
        check(32'h0000_0001, 32'h0000_001F, `ALU_SLL, 32'h8000_0000, 1'b0);
        check(32'h0000_0001, 32'h0000_0024, `ALU_SLL, 32'h0000_0010, 1'b0);

        // SLT (signed) and SLTU (unsigned)
        check(32'hFFFF_FFFF, 32'h0000_0001, `ALU_SLT,  32'h0000_0001, 1'b0);
        check(32'h0000_0001, 32'hFFFF_FFFF, `ALU_SLT,  32'h0000_0000, 1'b1);
        check(32'h8000_0000, 32'h7FFF_FFFF, `ALU_SLT,  32'h0000_0001, 1'b0);
        check(32'hFFFF_FFFF, 32'h0000_0001, `ALU_SLTU, 32'h0000_0000, 1'b1);
        check(32'h0000_0001, 32'hFFFF_FFFF, `ALU_SLTU, 32'h0000_0001, 1'b0);

        // PASS_B
        check(32'h1111_2222, 32'hCAFE_BABE, `ALU_PASS_B, 32'hCAFE_BABE, 1'b0);
        check(32'h1111_2222, 32'h0000_0000, `ALU_PASS_B, 32'h0000_0000, 1'b1);

        // Default (invalid opcode)
        check(32'h1234_5678, 32'h9ABC_DEF0, 4'hF, 32'h0000_0000, 1'b1);

        if (errors == 0) begin
            $display("PASS: tb_alu (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_alu (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
