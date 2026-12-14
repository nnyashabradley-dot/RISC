`timescale 1ns/1ps

module tb_regfile;
    reg         clk;
    reg         rst;
    reg         we;
    reg  [4:0]  rs1;
    reg  [4:0]  rs2;
    reg  [4:0]  rd;
    reg  [31:0] wdata;
    wire [31:0] rdata1;
    wire [31:0] rdata2;

    integer errors;
    integer checks;
    integer idx;

    regfile dut (
        .clk    (clk),
        .rst    (rst),
        .we     (we),
        .rs1    (rs1),
        .rs2    (rs2),
        .rd     (rd),
        .wdata  (wdata),
        .rdata1 (rdata1),
        .rdata2 (rdata2)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_reads;
        input [4:0]  in_rs1;
        input [4:0]  in_rs2;
        input [31:0] exp1;
        input [31:0] exp2;
        begin
            rs1 = in_rs1;
            rs2 = in_rs2;
            #1;
            checks = checks + 1;
            if (rdata1 !== exp1 || rdata2 !== exp2) begin
                $display("FAIL rs1=%0d rs2=%0d | got rdata1=%h rdata2=%h, exp rdata1=%h rdata2=%h",
                         in_rs1, in_rs2, rdata1, rdata2, exp1, exp2);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_regfile.vcd");
        $dumpvars(0, tb_regfile);

        errors = 0;
        checks = 0;
        rst    = 1'b1;
        we     = 1'b0;
        rs1    = 5'd0;
        rs2    = 5'd0;
        rd     = 5'd0;
        wdata  = 32'd0;

        // Synchronous reset clears all registers
        @(posedge clk);
        #1;
        rst = 1'b0;
        for (idx = 0; idx < 32; idx = idx + 1) begin
            check_reads(idx[4:0], 5'd31 - idx[4:0], 32'd0, 32'd0);
        end

        // Attempt write to x0 (must remain 0)
        @(negedge clk);
        we    = 1'b1;
        rd    = 5'd0;
        wdata = 32'hDEAD_BEEF;
        @(posedge clk);
        #1;
        check_reads(5'd0, 5'd0, 32'd0, 32'd0);

        // Write distinct patterns to x1..x31
        for (idx = 1; idx < 32; idx = idx + 1) begin
            @(negedge clk);
            we    = 1'b1;
            rd    = idx[4:0];
            wdata = 32'hA5A5_0000 + idx;
            @(posedge clk);
        end
        @(negedge clk);
        we = 1'b0;

        // Dual-port combinational reads across all registers
        for (idx = 1; idx < 32; idx = idx + 1) begin
            check_reads(idx[4:0], 5'd0, 32'hA5A5_0000 + idx, 32'd0);
        end
        check_reads(5'd1, 5'd31, 32'hA5A5_0001, 32'hA5A5_001F);
        check_reads(5'd15, 5'd15, 32'hA5A5_000F, 32'hA5A5_000F);

        // Verify we=0 blocks writes
        @(negedge clk);
        we    = 1'b0;
        rd    = 5'd5;
        wdata = 32'h1234_5678;
        @(posedge clk);
        #1;
        check_reads(5'd5, 5'd6, 32'hA5A5_0005, 32'hA5A5_0006);

        // Overwrite x5 with we=1
        @(negedge clk);
        we    = 1'b1;
        rd    = 5'd5;
        wdata = 32'hCAFE_BABE;
        @(posedge clk);
        #1;
        we = 1'b0;
        check_reads(5'd5, 5'd6, 32'hCAFE_BABE, 32'hA5A5_0006);

        // Verify combinational read does not leak uncommitted wdata before posedge clk
        @(negedge clk);
        we    = 1'b1;
        rd    = 5'd7;
        wdata = 32'h0BAD_F00D;
        check_reads(5'd7, 5'd5, 32'hA5A5_0007, 32'hCAFE_BABE);
        @(posedge clk);
        #1;
        we = 1'b0;
        check_reads(5'd7, 5'd5, 32'h0BAD_F00D, 32'hCAFE_BABE);

        // Verify reset mid-operation clears registers back to 0
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);
        #1;
        rst = 1'b0;
        check_reads(5'd5, 5'd7, 32'd0, 32'd0);
        check_reads(5'd1, 5'd31, 32'd0, 32'd0);

        if (errors == 0) begin
            $display("PASS: tb_regfile (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_regfile (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
