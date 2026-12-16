module pc #(
    parameter [31:0] RESET_ADDR = 32'h0000_0000
) (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] next_pc,
    output reg  [31:0] pc
);
    // Synchronous reset and next-PC update on rising clock edge
    always @(posedge clk) begin
        if (rst) begin
            pc <= RESET_ADDR;
        end else begin
            pc <= next_pc;
        end
    end
endmodule
