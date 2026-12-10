module alu_4bit (
    input  wire [3:0] a_i,
    input  wire [3:0] b_i,
    input  wire       cin_i,
    input  wire [1:0] op_i,
    output wire [3:0] res_o,
    output wire       cout_o
);
    // 內部進位連線 (CarryOut0 -> CarryIn1, CarryOut1 -> CarryIn2, CarryOut2 -> CarryIn3)
    wire c1, c2, c3;

    alu_1bit u_alu0 (
        .a_i   (a_i[0]),
        .b_i   (b_i[0]),
        .cin_i (cin_i),
        .op_i  (op_i),
        .res_o (res_o[0]),
        .cout_o(c1)
    );

    alu_1bit u_alu1 (
        .a_i   (a_i[1]),
        .b_i   (b_i[1]),
        .cin_i (c1),
        .op_i  (op_i),
        .res_o (res_o[1]),
        .cout_o(c2)
    );

    alu_1bit u_alu2 (
        .a_i   (a_i[2]),
        .b_i   (b_i[2]),
        .cin_i (c2),
        .op_i  (op_i),
        .res_o (res_o[2]),
        .cout_o(c3)
    );

    alu_1bit u_alu3 (
        .a_i   (a_i[3]),
        .b_i   (b_i[3]),
        .cin_i (c3),
        .op_i  (op_i),
        .res_o (res_o[3]),
        .cout_o(cout_o)
    );
endmodule
