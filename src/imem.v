module imem #(
    parameter MEM_WORDS = 1024,
    parameter INIT_FILE = ""
) (
    input  wire [31:0] addr,
    output wire [31:0] instr
);
    localparam [31:0] NOP = 32'h0000_0013;

    reg [31:0] mem [0:MEM_WORDS-1];
    integer i;

    initial begin
        for (i = 0; i < MEM_WORDS; i = i + 1) begin
            mem[i] = NOP;
        end
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    wire [29:0] word_addr;
    assign word_addr = addr[31:2];

    // Combinational word read; out-of-range fetches return NOP
    assign instr = (word_addr < MEM_WORDS) ? mem[word_addr] : NOP;
endmodule
