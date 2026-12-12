`include "defines.v"

module exe_type_s_l(
    input wire rst_i,

    input wire[`DATA_WIDTH-1:0] op1_i,
    input wire[`DATA_WIDTH-1:0] op2_i,
    input wire[`RDATA_WIDTH-1:0] inst_i,
    output reg[`RDATA_WIDTH-1:0] reg_wdata_o,
    output reg reg_we_o,
    output reg[`ADDR_WIDTH-1:0] mem_addr_o,
    output reg[`DATA_WIDTH-1:0] mem_data_o,
    output reg mem_we_o,
    output reg[3:0] mem_op_o
);

    wire[6:0] opcode = inst_i[6:0];
    wire[2:0] funct3 = inst_i[14:12];

    wire[`ADDR_WIDTH-1:0] load_addr_offset;
    wire[`ADDR_WIDTH-1:0] store_addr_offset;
    assign store_addr_offset = {{20{inst_i[31]}}, inst_i[31:25], inst_i[11:7]};
    assign load_addr_offset  = {{20{inst_i[31]}}, inst_i[31:20]};

    always @(*) begin
        reg_wdata_o = `ZERO;
        reg_we_o    = `WRITE_DISABLE;
        mem_addr_o  = `ZERO;
        mem_data_o  = `ZERO;
        mem_we_o    = `WRITE_DISABLE;
        mem_op_o    = `MEM_NOP;

        if (rst_i == 1'b0) begin
            case (opcode)
                `INST_TYPE_S: begin
                    mem_addr_o = $signed(op1_i) + $signed(store_addr_offset);
                    mem_data_o = op2_i;
                    mem_we_o   = `WRITE_ENABLE;
                    case (funct3)
                        `INST_SB: mem_op_o = `SB;
                        `INST_SH: mem_op_o = `SH;
                        `INST_SW: mem_op_o = `SW;
                        default: begin
                            mem_we_o = `WRITE_DISABLE;
                            mem_op_o = `MEM_NOP;
                        end
                    endcase
                end
                `INST_TYPE_L: begin
                    reg_we_o   = `WRITE_ENABLE;
                    mem_addr_o = $signed(op1_i) + $signed(load_addr_offset);
                    case (funct3)
                        `INST_LB:  mem_op_o = `LB;
                        `INST_LH:  mem_op_o = `LH;
                        `INST_LW:  mem_op_o = `LW;
                        `INST_LBU: mem_op_o = `LBU;
                        `INST_LHU: mem_op_o = `LHU;
                        default: begin
                            reg_we_o = `WRITE_DISABLE;
                            mem_op_o = `MEM_NOP;
                        end
                    endcase
                end
                default: begin
                end
            endcase
        end
    end
endmodule
