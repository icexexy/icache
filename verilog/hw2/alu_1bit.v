module alu_1bit (
    input  wire       a_i,
    input  wire       b_i,
    input  wire       cin_i,
    input  wire [1:0] op_i,
    output reg        res_o,
    output wire       cout_o
);
    wire and_res;
    wire or_res;
    wire sum_res;

    // 1. 三種基本運算
    assign and_res = a_i & b_i;
    assign or_res  = a_i | b_i;
    assign {cout_o, sum_res} = a_i + b_i + cin_i; // 1-bit Full Adder

    // 2. 用 Mux 根據 Operation (op_i) 選擇輸出
    always @(*) begin
        case (op_i)
            2'b00:   res_o = and_res;
            2'b01:   res_o = or_res;
            2'b10:   res_o = sum_res;
            default: res_o = 1'b0;
        endcase
    end
endmodule
