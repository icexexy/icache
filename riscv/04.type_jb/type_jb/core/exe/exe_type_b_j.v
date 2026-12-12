`include "defines.v"

module exe_type_b_j(
    input wire rst_i,
    input wire[`DATA_WIDTH-1:0] inst_i,
    input wire[`ADDR_WIDTH-1:0] inst_addr_i,

    input wire[`DATA_WIDTH-1:0] op1_i,
    input wire[`DATA_WIDTH-1:0] op2_i,
    output reg[`ADDR_WIDTH-1:0] jump_addr_o,
    output reg jump_enable_o
);

    wire[6:0] opcode = inst_i[6:0];
    wire[2:0] funct3 = inst_i[14:12];

    wire op1_eq_op2          = (op1_i == op2_i);
    wire op1_ge_op2_signed   = ($signed(op1_i) >= $signed(op2_i));
    wire op1_ge_op2_unsigned = (op1_i >= op2_i);

    wire[`ADDR_WIDTH-1:0] pc       = inst_addr_i;
    wire[`DATA_WIDTH-1:0] b_imm    = {{20{inst_i[31]}}, inst_i[7], inst_i[30:25], inst_i[11:8], 1'b0};
    wire[`DATA_WIDTH-1:0] j_imm    = {{12{inst_i[31]}}, inst_i[19:12], inst_i[20], inst_i[30:21], 1'b0};
    wire[`DATA_WIDTH-1:0] jalr_imm = {{20{inst_i[31]}}, inst_i[31:20]};

    always @(*) begin
        jump_addr_o   = `ZERO;
        jump_enable_o = 1'b0;

        if (rst_i == 1'b0) begin
            case (opcode)
                `INST_TYPE_B: begin
                    jump_addr_o = pc + b_imm;
                    case (funct3)
                        `INST_BEQ:  jump_enable_o = op1_eq_op2;
                        `INST_BNE:  jump_enable_o = ~op1_eq_op2;
                        `INST_BLT:  jump_enable_o = ~op1_ge_op2_signed;
                        `INST_BGE:  jump_enable_o = op1_ge_op2_signed;
                        `INST_BLTU: jump_enable_o = ~op1_ge_op2_unsigned;
                        `INST_BGEU: jump_enable_o = op1_ge_op2_unsigned;
                        default: begin
                            jump_addr_o   = `ZERO;
                            jump_enable_o = 1'b0;
                        end
                    endcase
                end
                `INST_TYPE_JAL: begin
                    jump_addr_o   = pc + j_imm;
                    jump_enable_o = 1'b1;
                end
                `INST_TYPE_JALR: begin
                    if (funct3 == 3'b000) begin
                        jump_addr_o   = (op1_i + jalr_imm) & 32'hfffffffe;
                        jump_enable_o = 1'b1;
                    end
                end
                default: begin
                end
            endcase
        end
    end
endmodule
