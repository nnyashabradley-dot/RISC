`include "defs.vh"

module control (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        alu_src_a,
    output reg        alu_src_b,
    output reg  [3:0] alu_op,
    output reg  [1:0] wb_sel,
    output reg        branch,
    output reg        jump,
    output reg        jalr
);
    localparam [6:0] OP_REG    = 7'b0110011;
    localparam [6:0] OP_IMM    = 7'b0010011;
    localparam [6:0] OP_LOAD   = 7'b0000011;
    localparam [6:0] OP_STORE  = 7'b0100011;
    localparam [6:0] OP_BRANCH = 7'b1100011;
    localparam [6:0] OP_LUI    = 7'b0110111;
    localparam [6:0] OP_AUIPC  = 7'b0010111;
    localparam [6:0] OP_JAL    = 7'b1101111;
    localparam [6:0] OP_JALR   = 7'b1100111;

    always @(*) begin
        reg_write = 1'b0;
        mem_read  = 1'b0;
        mem_write = 1'b0;
        alu_src_a = 1'b0;
        alu_src_b = 1'b0;
        alu_op    = `ALU_ADD;
        wb_sel    = `WB_ALU;
        branch    = 1'b0;
        jump      = 1'b0;
        jalr      = 1'b0;

        case (opcode)
            OP_REG: begin
                alu_src_a = 1'b0;
                alu_src_b = 1'b0;
                wb_sel    = `WB_ALU;
                case (funct3)
                    3'b000: begin
                        if (funct7 == 7'b0000000) begin
                            alu_op    = `ALU_ADD;
                            reg_write = 1'b1;
                        end else if (funct7 == 7'b0100000) begin
                            alu_op    = `ALU_SUB;
                            reg_write = 1'b1;
                        end
                    end
                    3'b001: if (funct7 == 7'b0000000) begin
                        alu_op    = `ALU_SLL;
                        reg_write = 1'b1;
                    end
                    3'b010: if (funct7 == 7'b0000000) begin
                        alu_op    = `ALU_SLT;
                        reg_write = 1'b1;
                    end
                    3'b011: if (funct7 == 7'b0000000) begin
                        alu_op    = `ALU_SLTU;
                        reg_write = 1'b1;
                    end
                    3'b100: if (funct7 == 7'b0000000) begin
                        alu_op    = `ALU_XOR;
                        reg_write = 1'b1;
                    end
                    3'b101: begin
                        if (funct7 == 7'b0000000) begin
                            alu_op    = `ALU_SRL;
                            reg_write = 1'b1;
                        end else if (funct7 == 7'b0100000) begin
                            alu_op    = `ALU_SRA;
                            reg_write = 1'b1;
                        end
                    end
                    3'b110: if (funct7 == 7'b0000000) begin
                        alu_op    = `ALU_OR;
                        reg_write = 1'b1;
                    end
                    3'b111: if (funct7 == 7'b0000000) begin
                        alu_op    = `ALU_AND;
                        reg_write = 1'b1;
                    end
                    default: reg_write = 1'b0;
                endcase
            end

            OP_IMM: begin
                alu_src_a = 1'b0;
                alu_src_b = 1'b1;
                wb_sel    = `WB_ALU;
                case (funct3)
                    3'b000: begin
                        alu_op    = `ALU_ADD;
                        reg_write = 1'b1;
                    end
                    3'b010: begin
                        alu_op    = `ALU_SLT;
                        reg_write = 1'b1;
                    end
                    3'b011: begin
                        alu_op    = `ALU_SLTU;
                        reg_write = 1'b1;
                    end
                    3'b100: begin
                        alu_op    = `ALU_XOR;
                        reg_write = 1'b1;
                    end
                    3'b110: begin
                        alu_op    = `ALU_OR;
                        reg_write = 1'b1;
                    end
                    3'b111: begin
                        alu_op    = `ALU_AND;
                        reg_write = 1'b1;
                    end
                    3'b001: if (funct7 == 7'b0000000) begin
                        alu_op    = `ALU_SLL;
                        reg_write = 1'b1;
                    end
                    3'b101: begin
                        if (funct7 == 7'b0000000) begin
                            alu_op    = `ALU_SRL;
                            reg_write = 1'b1;
                        end else if (funct7 == 7'b0100000) begin
                            alu_op    = `ALU_SRA;
                            reg_write = 1'b1;
                        end
                    end
                    default: reg_write = 1'b0;
                endcase
            end

            OP_LOAD: begin
                alu_src_a = 1'b0;
                alu_src_b = 1'b1;
                alu_op    = `ALU_ADD;
                wb_sel    = `WB_MEM;
                case (funct3)
                    3'b000,
                    3'b001,
                    3'b010,
                    3'b100,
                    3'b101: begin
                        reg_write = 1'b1;
                        mem_read  = 1'b1;
                    end
                    default: begin
                        reg_write = 1'b0;
                        mem_read  = 1'b0;
                    end
                endcase
            end

            OP_STORE: begin
                alu_src_a = 1'b0;
                alu_src_b = 1'b1;
                alu_op    = `ALU_ADD;
                case (funct3)
                    3'b000,
                    3'b001,
                    3'b010: mem_write = 1'b1;
                    default: mem_write = 1'b0;
                endcase
            end

            OP_BRANCH: begin
                alu_src_a = 1'b1;
                alu_src_b = 1'b1;
                alu_op    = `ALU_ADD;
                case (funct3)
                    3'b000,
                    3'b001,
                    3'b100,
                    3'b101,
                    3'b110,
                    3'b111: branch = 1'b1;
                    default: branch = 1'b0;
                endcase
            end

            OP_LUI: begin
                reg_write = 1'b1;
                alu_src_a = 1'b0;
                alu_src_b = 1'b1;
                alu_op    = `ALU_PASS_B;
                wb_sel    = `WB_ALU;
            end

            OP_AUIPC: begin
                reg_write = 1'b1;
                alu_src_a = 1'b1;
                alu_src_b = 1'b1;
                alu_op    = `ALU_ADD;
                wb_sel    = `WB_ALU;
            end

            OP_JAL: begin
                reg_write = 1'b1;
                alu_src_a = 1'b1;
                alu_src_b = 1'b1;
                alu_op    = `ALU_ADD;
                wb_sel    = `WB_PC4;
                jump      = 1'b1;
            end

            OP_JALR: begin
                if (funct3 == 3'b000) begin
                    reg_write = 1'b1;
                    alu_src_a = 1'b0;
                    alu_src_b = 1'b1;
                    alu_op    = `ALU_ADD;
                    wb_sel    = `WB_PC4;
                    jump      = 1'b1;
                    jalr      = 1'b1;
                end
            end

            default: begin
                // Unsupported opcodes leave all write and flow enables deasserted
            end
        endcase
    end
endmodule
