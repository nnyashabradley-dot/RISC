module dmem #(
    parameter MEM_WORDS = 1024,
    parameter INIT_FILE = ""
) (
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [2:0]  funct3,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
);
    localparam [2:0] FUNCT3_B  = 3'b000;
    localparam [2:0] FUNCT3_H  = 3'b001;
    localparam [2:0] FUNCT3_W  = 3'b010;
    localparam [2:0] FUNCT3_BU = 3'b100;
    localparam [2:0] FUNCT3_HU = 3'b101;

    reg [31:0] mem [0:MEM_WORDS-1];
    integer i;

    initial begin
        for (i = 0; i < MEM_WORDS; i = i + 1) begin
            mem[i] = 32'd0;
        end
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    wire [29:0] word_addr;
    wire [1:0]  byte_off;
    wire        in_range;
    wire [31:0] word_data;

    assign word_addr = addr[31:2];
    assign byte_off  = addr[1:0];
    assign in_range  = (word_addr < MEM_WORDS);
    assign word_data = in_range ? mem[word_addr] : 32'd0;

    reg [7:0]  sel_byte;
    reg [15:0] sel_half;

    // Extract target byte and halfword in little-endian order
    always @(*) begin
        case (byte_off)
            2'b00: sel_byte = word_data[7:0];
            2'b01: sel_byte = word_data[15:8];
            2'b10: sel_byte = word_data[23:16];
            2'b11: sel_byte = word_data[31:24];
        endcase
        sel_half = addr[1] ? word_data[31:16] : word_data[15:0];
    end

    // Combinational read with sign/zero extension for LB/LH/LW/LBU/LHU
    always @(*) begin
        if (!mem_read || !in_range) begin
            rdata = 32'd0;
        end else begin
            case (funct3)
                FUNCT3_B:  rdata = {{24{sel_byte[7]}}, sel_byte};
                FUNCT3_H:  rdata = {{16{sel_half[15]}}, sel_half};
                FUNCT3_W:  rdata = word_data;
                FUNCT3_BU: rdata = {24'd0, sel_byte};
                FUNCT3_HU: rdata = {16'd0, sel_half};
                default:   rdata = 32'd0;
            endcase
        end
    end

    // Synchronous byte, halfword, and word writes
    always @(posedge clk) begin
        if (mem_write && in_range) begin
            case (funct3)
                FUNCT3_B: begin
                    case (byte_off)
                        2'b00: mem[word_addr][7:0]   <= wdata[7:0];
                        2'b01: mem[word_addr][15:8]  <= wdata[7:0];
                        2'b10: mem[word_addr][23:16] <= wdata[7:0];
                        2'b11: mem[word_addr][31:24] <= wdata[7:0];
                    endcase
                end
                FUNCT3_H: begin
                    if (addr[1]) begin
                        mem[word_addr][31:16] <= wdata[15:0];
                    end else begin
                        mem[word_addr][15:0]  <= wdata[15:0];
                    end
                end
                FUNCT3_W: begin
                    mem[word_addr] <= wdata;
                end
                default: ;
            endcase
        end
    end
endmodule
