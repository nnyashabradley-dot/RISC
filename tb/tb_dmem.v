`timescale 1ns/1ps

module tb_dmem;
    localparam MEM_WORDS = 16;

    localparam [2:0] FUNCT3_B  = 3'b000;
    localparam [2:0] FUNCT3_H  = 3'b001;
    localparam [2:0] FUNCT3_W  = 3'b010;
    localparam [2:0] FUNCT3_BU = 3'b100;
    localparam [2:0] FUNCT3_HU = 3'b101;

    reg         clk;
    reg         mem_read;
    reg         mem_write;
    reg  [2:0]  funct3;
    reg  [31:0] addr;
    reg  [31:0] wdata;
    wire [31:0] rdata;

    integer errors;
    integer checks;
    integer idx;

    dmem #(
        .MEM_WORDS (MEM_WORDS)
    ) dut (
        .clk       (clk),
        .mem_read  (mem_read),
        .mem_write (mem_write),
        .funct3    (funct3),
        .addr      (addr),
        .wdata     (wdata),
        .rdata     (rdata)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_read;
        input        in_read;
        input [2:0]  in_funct3;
        input [31:0] in_addr;
        input [31:0] exp_rdata;
        begin
            mem_read = in_read;
            funct3   = in_funct3;
            addr     = in_addr;
            #1;
            checks = checks + 1;
            if (rdata !== exp_rdata) begin
                $display("FAIL read=%b f3=%b addr=%h | got rdata=%h, exp=%h",
                         in_read, in_funct3, in_addr, rdata, exp_rdata);
                errors = errors + 1;
            end
        end
    endtask

    task do_write;
        input        in_write;
        input [2:0]  in_funct3;
        input [31:0] in_addr;
        input [31:0] in_wdata;
        begin
            @(negedge clk);
            mem_write = in_write;
            funct3    = in_funct3;
            addr      = in_addr;
            wdata     = in_wdata;
            @(posedge clk);
            #1;
            mem_write = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("tb_dmem.vcd");
        $dumpvars(0, tb_dmem);

        errors    = 0;
        checks    = 0;
        mem_read  = 1'b0;
        mem_write = 1'b0;
        funct3    = FUNCT3_W;
        addr      = 32'd0;
        wdata     = 32'd0;

        // Allow initial zero-fill to settle
        #1;

        // All words initialize to 0
        for (idx = 0; idx < MEM_WORDS; idx = idx + 1) begin
            check_read(1'b1, FUNCT3_W, idx * 4, 32'd0);
        end

        // Word store and word load, including boundary word MEM_WORDS - 1
        do_write(1'b1, FUNCT3_W, 32'h0000_0000, 32'h89AB_CDEF);
        do_write(1'b1, FUNCT3_W, 32'h0000_0004, 32'h1234_5678);
        do_write(1'b1, FUNCT3_W, 32'h0000_003C, 32'hDEAD_BEEF);

        check_read(1'b1, FUNCT3_W, 32'h0000_0000, 32'h89AB_CDEF);
        check_read(1'b1, FUNCT3_W, 32'h0000_0004, 32'h1234_5678);
        check_read(1'b1, FUNCT3_W, 32'h0000_003C, 32'hDEAD_BEEF);

        // mem_read=0 must output 0
        check_read(1'b0, FUNCT3_W, 32'h0000_0000, 32'd0);

        // LB and LBU across all 4 byte offsets of 0x89AB_CDEF (little-endian: EF, CD, AB, 89)
        check_read(1'b1, FUNCT3_B,  32'h0000_0000, 32'hFFFF_FFEF);
        check_read(1'b1, FUNCT3_B,  32'h0000_0001, 32'hFFFF_FFCD);
        check_read(1'b1, FUNCT3_B,  32'h0000_0002, 32'hFFFF_FFAB);
        check_read(1'b1, FUNCT3_B,  32'h0000_0003, 32'hFFFF_FF89);
        check_read(1'b1, FUNCT3_BU, 32'h0000_0000, 32'h0000_00EF);
        check_read(1'b1, FUNCT3_BU, 32'h0000_0001, 32'h0000_00CD);
        check_read(1'b1, FUNCT3_BU, 32'h0000_0002, 32'h0000_00AB);
        check_read(1'b1, FUNCT3_BU, 32'h0000_0003, 32'h0000_0089);

        // LB positive sign bit on 0x1234_5678 (bytes: 78, 56, 34, 12)
        check_read(1'b1, FUNCT3_B,  32'h0000_0004, 32'h0000_0078);
        check_read(1'b1, FUNCT3_B,  32'h0000_0005, 32'h0000_0056);
        check_read(1'b1, FUNCT3_B,  32'h0000_0006, 32'h0000_0034);
        check_read(1'b1, FUNCT3_B,  32'h0000_0007, 32'h0000_0012);

        // LH and LHU on 0x89AB_CDEF and 0x1234_5678
        check_read(1'b1, FUNCT3_H,  32'h0000_0000, 32'hFFFF_CDEF);
        check_read(1'b1, FUNCT3_H,  32'h0000_0002, 32'hFFFF_89AB);
        check_read(1'b1, FUNCT3_HU, 32'h0000_0000, 32'h0000_CDEF);
        check_read(1'b1, FUNCT3_HU, 32'h0000_0002, 32'h0000_89AB);
        check_read(1'b1, FUNCT3_H,  32'h0000_0004, 32'h0000_5678);
        check_read(1'b1, FUNCT3_H,  32'h0000_0006, 32'h0000_1234);

        // SB to each byte offset preserves neighboring bytes
        do_write(1'b1, FUNCT3_W, 32'h0000_0008, 32'h1122_3344);
        do_write(1'b1, FUNCT3_B, 32'h0000_0008, 32'h0000_00AA);
        check_read(1'b1, FUNCT3_W, 32'h0000_0008, 32'h1122_33AA);
        do_write(1'b1, FUNCT3_B, 32'h0000_0009, 32'h0000_00BB);
        check_read(1'b1, FUNCT3_W, 32'h0000_0008, 32'h1122_BBAA);
        do_write(1'b1, FUNCT3_B, 32'h0000_000A, 32'h0000_00CC);
        check_read(1'b1, FUNCT3_W, 32'h0000_0008, 32'h11CC_BBAA);
        do_write(1'b1, FUNCT3_B, 32'h0000_000B, 32'h0000_00DD);
        check_read(1'b1, FUNCT3_W, 32'h0000_0008, 32'hDDCC_BBAA);

        // SH to lower and upper halfwords preserves opposite halfword
        do_write(1'b1, FUNCT3_H, 32'h0000_0008, 32'h0000_7F01);
        check_read(1'b1, FUNCT3_W, 32'h0000_0008, 32'hDDCC_7F01);
        do_write(1'b1, FUNCT3_H, 32'h0000_000A, 32'h0000_80FE);
        check_read(1'b1, FUNCT3_W, 32'h0000_0008, 32'h80FE_7F01);

        // Verify mem_write=0 blocks writes
        do_write(1'b0, FUNCT3_W, 32'h0000_0008, 32'h0000_0000);
        check_read(1'b1, FUNCT3_W, 32'h0000_0008, 32'h80FE_7F01);

        // Verify uncommitted wdata does not leak before posedge clk
        @(negedge clk);
        mem_read  = 1'b1;
        mem_write = 1'b1;
        funct3    = FUNCT3_W;
        addr      = 32'h0000_000C;
        wdata     = 32'hCAFE_BABE;
        #1;
        checks = checks + 1;
        if (rdata !== 32'd0) begin
            $display("FAIL pre-posedge leak | got rdata=%h, exp=00000000", rdata);
            errors = errors + 1;
        end
        @(posedge clk);
        #1;
        mem_write = 1'b0;
        check_read(1'b1, FUNCT3_W, 32'h0000_000C, 32'hCAFE_BABE);

        // Verify out-of-range reads return 0 and out-of-range writes do not corrupt memory
        do_write(1'b1, FUNCT3_W, 32'h0000_0040, 32'hBAD0_BAD0);
        do_write(1'b1, FUNCT3_W, 32'hFFFF_FFFC, 32'hBAD1_BAD1);
        check_read(1'b1, FUNCT3_W, 32'h0000_0040, 32'd0);
        check_read(1'b1, FUNCT3_W, 32'hFFFF_FFFC, 32'd0);
        check_read(1'b1, FUNCT3_W, 32'h0000_0000, 32'h89AB_CDEF);
        check_read(1'b1, FUNCT3_W, 32'h0000_003C, 32'hDEAD_BEEF);

        // Verify unsupported funct3 does not write or read garbage
        do_write(1'b1, 3'b011, 32'h0000_000C, 32'h0000_0000);
        check_read(1'b1, FUNCT3_W, 32'h0000_000C, 32'hCAFE_BABE);
        check_read(1'b1, 3'b111,   32'h0000_000C, 32'd0);

        if (errors == 0) begin
            $display("PASS: tb_dmem (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_dmem (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
