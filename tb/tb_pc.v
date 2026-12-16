`timescale 1ns/1ps

module tb_pc;
    localparam [31:0] CUSTOM_RESET = 32'h8000_0000;

    reg         clk;
    reg         rst;
    reg  [31:0] next_pc;
    wire [31:0] pc;
    wire [31:0] pc_custom;

    integer errors;
    integer checks;
    integer idx;

    pc dut (
        .clk     (clk),
        .rst     (rst),
        .next_pc (next_pc),
        .pc      (pc)
    );

    pc #(
        .RESET_ADDR (CUSTOM_RESET)
    ) dut_custom (
        .clk     (clk),
        .rst     (rst),
        .next_pc (next_pc),
        .pc      (pc_custom)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_pc;
        input [31:0] exp_pc;
        input [31:0] exp_custom;
        begin
            checks = checks + 1;
            if (pc !== exp_pc) begin
                $display("FAIL dut | got pc=%h, exp pc=%h (t=%0t)", pc, exp_pc, $time);
                errors = errors + 1;
            end
            checks = checks + 1;
            if (pc_custom !== exp_custom) begin
                $display("FAIL dut_custom | got pc=%h, exp pc=%h (t=%0t)", pc_custom, exp_custom, $time);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_pc.vcd");
        $dumpvars(0, tb_pc);

        errors  = 0;
        checks  = 0;
        rst     = 1'b1;
        next_pc = 32'hDEAD_BEEF;

        // Synchronous reset overrides non-zero next_pc on posedge clk
        @(posedge clk);
        #1;
        check_pc(32'h0000_0000, CUSTOM_RESET);

        // Hold reset across another cycle
        next_pc = 32'h0000_0040;
        @(posedge clk);
        #1;
        check_pc(32'h0000_0000, CUSTOM_RESET);

        // Sequential PC+4 stepping
        @(negedge clk);
        rst = 1'b0;
        for (idx = 0; idx < 8; idx = idx + 1) begin
            next_pc = pc + 32'd4;
            // Changing next_pc before posedge must not alter current pc
            #1;
            if (idx == 0) begin
                check_pc(32'h0000_0000, CUSTOM_RESET);
            end else begin
                check_pc(idx * 4, idx * 4);
            end
            @(posedge clk);
            #1;
            check_pc((idx + 1) * 4, (idx + 1) * 4);
            @(negedge clk);
        end

        // Non-sequential jump / branch targets
        next_pc = 32'h0000_1000;
        #1;
        check_pc(32'h0000_0020, 32'h0000_0020);
        @(posedge clk);
        #1;
        check_pc(32'h0000_1000, 32'h0000_1000);

        // Backward branch target
        @(negedge clk);
        next_pc = 32'h0000_0104;
        @(posedge clk);
        #1;
        check_pc(32'h0000_0104, 32'h0000_0104);

        // Upper-address and wrap-around behavior
        @(negedge clk);
        next_pc = 32'hFFFF_FFFC;
        @(posedge clk);
        #1;
        check_pc(32'hFFFF_FFFC, 32'hFFFF_FFFC);

        @(negedge clk);
        next_pc = 32'h0000_0000;
        @(posedge clk);
        #1;
        check_pc(32'h0000_0000, 32'h0000_0000);

        // Load non-zero PC, then verify reset is strictly synchronous
        @(negedge clk);
        next_pc = 32'h1234_5678;
        @(posedge clk);
        #1;
        check_pc(32'h1234_5678, 32'h1234_5678);

        @(negedge clk);
        rst     = 1'b1;
        next_pc = 32'hCAFE_BABE;
        #1;
        // Must still hold previous PC before posedge clk
        check_pc(32'h1234_5678, 32'h1234_5678);

        @(posedge clk);
        #1;
        check_pc(32'h0000_0000, CUSTOM_RESET);

        if (errors == 0) begin
            $display("PASS: tb_pc (%0d checks, 0 errors)", checks);
        end else begin
            $display("FAIL: tb_pc (%0d errors out of %0d checks)", errors, checks);
        end
        $finish;
    end
endmodule
