`include "defines.v"

module id_type_i(
    input wire[`DATA_WIDTH-1:0] inst_i,

    input wire[`RDATA_WIDTH-1:0] reg1_rdata_i,
    input wire[`RDATA_WIDTH-1:0] reg2_rdata_i,

    output reg[`RADDR_WIDTH-1:0] reg1_raddr_o,
    output reg[`RADDR_WIDTH-1:0] reg2_raddr_o,
    output reg reg1_re_o,
    output reg reg2_re_o,
    output reg[`RDATA_WIDTH-1:0] op1_o,
    output reg[`RDATA_WIDTH-1:0] op2_o,
    output reg reg_we_o,
    output reg[`RADDR_WIDTH-1:0] reg_waddr_o
);
    wire[2:0] funct3 = inst_i[14:12];
    wire[6:0] funct7 = inst_i[31:25];
    wire[4:0] rd     = inst_i[11:7];
    wire[4:0] rs1    = inst_i[19:15];

    always @(*) begin
        reg1_raddr_o = `ZERO_REG;
        reg2_raddr_o = `ZERO_REG;
        reg1_re_o    = `READ_DISABLE;
        reg2_re_o    = `READ_DISABLE;
        reg_we_o     = `WRITE_DISABLE;
        reg_waddr_o  = `ZERO_REG;
        op1_o        = `ZERO;
        op2_o        = `ZERO;

        case (funct3)
            `INST_ADDI, `INST_SLTI, `INST_SLTIU,
            `INST_XORI, `INST_ORI,  `INST_ANDI: begin
                reg_we_o     = `WRITE_ENABLE;
                reg_waddr_o  = rd;
                reg1_raddr_o = rs1;
                reg1_re_o    = `READ_ENABLE;
                op1_o        = reg1_rdata_i;
                op2_o        = {{20{inst_i[31]}}, inst_i[31:20]};
            end
            `INST_SLLI: begin
                if (funct7 == 7'b0000000) begin
                    reg_we_o     = `WRITE_ENABLE;
                    reg_waddr_o  = rd;
                    reg1_raddr_o = rs1;
                    reg1_re_o    = `READ_ENABLE;
                    op1_o        = reg1_rdata_i;
                    op2_o        = {27'b0, inst_i[24:20]};
                end
            end
            `INST_SRLI: begin // 包含 SRLI (0000000) 與 SRAI (0100000)
                if (funct7 == 7'b0000000 || funct7 == 7'b0100000) begin
                    reg_we_o     = `WRITE_ENABLE;
                    reg_waddr_o  = rd;
                    reg1_raddr_o = rs1;
                    reg1_re_o    = `READ_ENABLE;
                    op1_o        = reg1_rdata_i;
                    op2_o        = {27'b0, inst_i[24:20]};
                end
            end
            default: begin
            end
        endcase
    end
endmodule
