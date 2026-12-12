`include "defines.v"

module exe_type_r(
    input wire rst_i,

    input wire[`DATA_WIDTH-1:0] op1_i,
    input wire[`DATA_WIDTH-1:0] op2_i,
    input wire[`RDATA_WIDTH-1:0] inst_i,
    output reg[`RDATA_WIDTH-1:0] reg_wdata_o,
    output reg reg_we_o
);

    wire[6:0] opcode = inst_i[6:0];
    wire[2:0] funct3 = inst_i[14:12];
    wire[6:0] funct7 = inst_i[31:25];

    wire isType_r = (opcode == `INST_TYPE_R_M) &&
                    ((funct7 == 7'b0000000) || (funct7 == 7'b0100000));

    always @(*) begin
        reg_wdata_o = `ZERO;
        reg_we_o    = `WRITE_DISABLE;

        if (rst_i == 1'b0 && isType_r == 1'b1) begin
            reg_we_o = `WRITE_ENABLE;
            case (funct3)
                `INST_ADD: begin
                    if (funct7 == 7'b0100000)
                        reg_wdata_o = op1_i - op2_i; // SUB
                    else
                        reg_wdata_o = op1_i + op2_i; // ADD
                end
                `INST_SLL:  reg_wdata_o = op1_i << op2_i[4:0];
                `INST_SLT:  reg_wdata_o = ($signed(op1_i) < $signed(op2_i)) ? 32'd1 : 32'd0;
                `INST_SLTU: reg_wdata_o = (op1_i < op2_i) ? 32'd1 : 32'd0;
                `INST_XOR:  reg_wdata_o = op1_i ^ op2_i;
                `INST_SR: begin
                    if (funct7 == 7'b0100000)
                        reg_wdata_o = $signed(op1_i) >>> op2_i[4:0]; // SRA
                    else
                        reg_wdata_o = op1_i >> op2_i[4:0];           // SRL
                end
                `INST_OR:   reg_wdata_o = op1_i | op2_i;
                `INST_AND:  reg_wdata_o = op1_i & op2_i;
                default: begin
                    reg_wdata_o = `ZERO;
                    reg_we_o    = `WRITE_DISABLE;
                end
            endcase
        end
    end

endmodule
