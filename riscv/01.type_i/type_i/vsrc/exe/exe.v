`include "defines.v"

module exe(
    input wire rst_i,

    //from id_exe
    input wire[`DATA_WIDTH-1:0] op1_i,
    input wire[`DATA_WIDTH-1:0] op2_i,
    input wire reg_we_i,
    input wire[`RADDR_WIDTH-1:0] reg_waddr_i,
    input wire[`RDATA_WIDTH-1:0] inst_i,
    //to exe_mem
    output reg[`RADDR_WIDTH-1:0] reg_waddr_o,
    output reg reg_we_o,
    output reg[`RDATA_WIDTH-1:0] reg_wdata_o
);

    wire[6:0] opcode = inst_i[6:0];
    wire[2:0] funct3 = inst_i[14:12];
    wire[6:0] funct7 = inst_i[31:25];

    always @(*) begin
        reg_waddr_o = `ZERO_REG;
        reg_wdata_o = `ZERO;
        reg_we_o    = `WRITE_DISABLE;

        if (rst_i == 1'b0) begin
            case (opcode)
                `INST_TYPE_I: begin
                    reg_we_o    = reg_we_i;
                    reg_waddr_o = reg_waddr_i;
                    case (funct3)
                        `INST_ADDI:  reg_wdata_o = op1_i + op2_i;
                        `INST_SLTI:  reg_wdata_o = ($signed(op1_i) < $signed(op2_i)) ? 32'd1 : 32'd0;
                        `INST_SLTIU: reg_wdata_o = (op1_i < op2_i) ? 32'd1 : 32'd0;
                        `INST_XORI:  reg_wdata_o = op1_i ^ op2_i;
                        `INST_ORI:   reg_wdata_o = op1_i | op2_i;
                        `INST_ANDI:  reg_wdata_o = op1_i & op2_i;
                        `INST_SLLI:  reg_wdata_o = op1_i << op2_i[4:0];
                        `INST_SRLI: begin
                            if (funct7 == 7'b0100000)
                                reg_wdata_o = $signed(op1_i) >>> op2_i[4:0]; // SRAI
                            else
                                reg_wdata_o = op1_i >> op2_i[4:0];           // SRLI
                        end
                        default: begin
                            reg_waddr_o = `ZERO_REG;
                            reg_wdata_o = `ZERO;
                            reg_we_o    = `WRITE_DISABLE;
                        end
                    endcase
                end
                default: begin
                end
            endcase
        end
    end

endmodule
