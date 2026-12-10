module div #(parameter XLEN = 32)
(
    input  wire              clk_i,
    input  wire              rst_i,
    input  wire              req_i,
    input  wire [XLEN-1 : 0] a_i,         // 被除數
    input  wire [XLEN-1 : 0] b_i,         // 除數
    output reg               ready_o,
    output reg  [XLEN-1 : 0] quotient_o,  // 商數
    output reg  [XLEN-1 : 0] remainder_o  // 餘數
);

    wire [XLEN-1:0] a_temp     [XLEN-1:0];
    wire [XLEN-1:0] b_temp     [XLEN-1:0];
    wire [XLEN-1:0] rem_temp   [XLEN-1:0];
    wire [XLEN-1:0] quo_temp   [XLEN-1:0];
    wire [XLEN-1:0] ready_temp;

    // 第 0 級初始化 (對應 u_mult_step0)
    div_cell #(.XLEN(XLEN))
    u_div_step0
    (
        .clk_i      (clk_i),
        .rst_i      (rst_i),
        .en_i       (req_i),
        .flush_i    (~req_i),
        .a_i        (a_i),
        .b_i        (b_i),
        .rem_i      ({XLEN{1'b0}}),
        .quo_i      ({XLEN{1'b0}}),
        // output
        .a_o        (a_temp[0]),
        .b_o        (b_temp[0]),
        .rem_o      (rem_temp[0]),
        .quo_o      (quo_temp[0]),
        .ready_o    (ready_temp[0])
    );

    // 第 1 ~ 31 級用 generate 展開串接 (對應 mult_stepx)
    genvar i;
    generate
        for (i = 1; i <= XLEN - 1; i = i + 1) begin : div_stepx
            div_cell #(.XLEN(XLEN))
            u_div_step
            (
                .clk_i      (clk_i),
                .rst_i      (rst_i),
                .en_i       (ready_temp[i-1]),
                .flush_i    (~req_i),
                .a_i        (a_temp[i-1]),
                .b_i        (b_temp[i-1]),
                .rem_i      (rem_temp[i-1]),
                .quo_i      (quo_temp[i-1]),
                // output
                .a_o        (a_temp[i]),
                .b_o        (b_temp[i]),
                .rem_o      (rem_temp[i]),
                .quo_o      (quo_temp[i]),
                .ready_o    (ready_temp[i])
            );
        end
    endgenerate

    // 輸出最後一級 (第 31 級) 的商數與餘數
    always @(*) begin
        if (rst_i) begin
            ready_o     = 1'b0;
            quotient_o  = {XLEN{1'b0}};
            remainder_o = {XLEN{1'b0}};
        end else begin
            ready_o     = (req_i) ? ready_temp[XLEN-1] : 1'b0;
            quotient_o  = (req_i) ? quo_temp[XLEN-1]   : {XLEN{1'b0}};
            remainder_o = (req_i) ? rem_temp[XLEN-1]   : {XLEN{1'b0}};
        end
    end

endmodule
