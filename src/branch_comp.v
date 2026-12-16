module branch_comp (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [2:0]  funct3,
    output reg         taken
);
    localparam [2:0] FUNCT3_BEQ  = 3'b000;
    localparam [2:0] FUNCT3_BNE  = 3'b001;
    localparam [2:0] FUNCT3_BLT  = 3'b100;
    localparam [2:0] FUNCT3_BGE  = 3'b101;
    localparam [2:0] FUNCT3_BLTU = 3'b110;
    localparam [2:0] FUNCT3_BGEU = 3'b111;

    // Combinational RV32I branch comparison
    always @(*) begin
        case (funct3)
            FUNCT3_BEQ:  taken = (a == b);
            FUNCT3_BNE:  taken = (a != b);
            FUNCT3_BLT:  taken = ($signed(a) < $signed(b));
            FUNCT3_BGE:  taken = ($signed(a) >= $signed(b));
            FUNCT3_BLTU: taken = (a < b);
            FUNCT3_BGEU: taken = (a >= b);
            default:     taken = 1'b0;
        endcase
    end
endmodule
