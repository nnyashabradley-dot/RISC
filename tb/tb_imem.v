`timescale 1ns/1ps

module tb_imem;
    localparam MEM_WORDS = 16;
    localparam [31:0] NOP = 32'h0000_0013;

    reg  [31:0] addr;
    wire [31:0] instr;

    integer errors;
    integer checks;
    integer idx;

    imem #(
        .MEM_WORDS (MEM_WORDS)
    ) dut (
        .addr  (addr),
        .instr (instr)
    );

    task check;
        input [31:0] in_addr;
        input [31:0] exp_instr;
        begin
            addr = in_addr;
            #10;
            checks = checks + 1;
            if (instr !== exp_instr) begin
                $display("FAIL addr=%h | got instr=%h, exp instr=%h",
                         in_addr, instr, exp_instr);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_imem.vcd");
        $dumpvars(0, tb_imem);

        errors = 0;
        checks = 0;
        addr   = 32'd0;

        // Allow DUT initial block to complete NOP initialization
        #1;

        // Verify all initialized words default to RV32I NOP (addi x0, x0, 0)
        for (idx = 0; idx < MEM_WORDS; idx = idx + 1) begin
            check(idx * 4, NOP);
        end

        // Load sample RV32I machine words into instruction memory
        dut.mem[0]  = 32'h0050_0093; // addi x1, x0, 5
        dut.mem[1]  = 32'h00A0_0113; // addi x2, x0, 10
        dut.mem[2]  = 32'h0020_81B3; // add  x3, x1, x2
        dut.mem[3]  = 32'h4011_0233; // sub  x4, x2, x1
        dut.mem[4]  = 32'h0040_2023; // sw   x4, 0(x0)
        dut.mem[5]  = 32'h0000_2283; // lw   x5, 0(x0)
        dut.mem[6]  = 32'hFE52_0CE3; // beq  x4, x5, -8
        dut.mem[15] = 32'hDEAD_BEEF; // boundary word at MEM_WORDS - 1

        // Verify word-aligned fetches across loaded program and boundary
        check(32'h0000_0000, 32'h0050_0093);
        check(32'h0000_0004, 32'h00A0_0113);
        check(32'h0000_0008, 32'h0020_81B3);
        check(32'h0000_000C, 32'h4011_0233);
        check(32'h0000_0010, 32'h0040_2023);
        check(32'h0000_0014, 32'h0000_2283);
        check(32'h0000_0018, 32'hFE52_0CE3);
        check(32'h0000_001C, NOP);
        check(32'h0000_003C, 32'hDEAD_BEEF);

        // Verify low 2 address bits are ignored (word-indexed fetch)
        check(32'h0000_0001, 32'h0050_0093);
        check(32'h0000_0002, 32'h0050_0093);
        check(32'h0000_0003, 32'h0050_0093);
        check(32'h0000_003E, 32'hDEAD_BEEF);

        // Verify out-of-range addresses return NOP
        check(32'h0000_0040, NOP);
        check(32'h0000_1000, NOP);
        check(32'hFFFF_FFFC, NOP);

        if (errors == 0) begin
            $display("PASS: tb_imem (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_imem (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
