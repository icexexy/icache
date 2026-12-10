module div_cell #(parameter XLEN = 32)
(
    input  wire              clk_i,
    input  wire              rst_i,
    input  wire              en_i,
    input  wire              flush_i,
    input  wire [XLEN-1:0]   a_i,      // 剩餘待移入的被除數 bits
    input  wire [XLEN-1:0]   b_i,      // 除數 (保持往後傳遞)
    input  wire [XLEN-1:0]   rem_i,    // 上一級傳來的餘數
    /* verilator lint_off UNUSEDSIGNAL */
    input  wire [XLEN-1:0]   quo_i,    // 上一級傳來的商數
    /* verilator lint_off UNUSEDSIGNAL */

    output reg  [XLEN-1:0]   a_o,      // 左移 1 bit 後的被除數
    output reg  [XLEN-1:0]   b_o,      // 除數
    output reg  [XLEN-1:0]   rem_o,    // 本級計算後的餘數
    output reg  [XLEN-1:0]   quo_o,    // 本級計算後的商數
    output reg               ready_o
);

    // 1. 將上一級的餘數左移 1 bit，並把被除數的最高位 (MSB) 移入最低位
    wire [XLEN:0] rem_shift = {rem_i, a_i[XLEN-1]};

    // 2. 試減除數 (用 33-bit 減法判斷是否夠減)
    wire [XLEN:0] sub_tmp = rem_shift - {1'b0, b_i};
    wire          sub_ok  = ~sub_tmp[XLEN]; // 最高位為 0 代表夠減 (>= 0)

    always @(posedge clk_i) begin
        if (rst_i) begin
            ready_o <= 1'b0;
            a_o     <= 'b0;
            b_o     <= 'b0;
            rem_o   <= 'b0;
            quo_o   <= 'b0;
        end
        else if (flush_i) begin
            ready_o <= 1'b0;
            a_o     <= 'b0;
            b_o     <= 'b0;
            rem_o   <= 'b0;
            quo_o   <= 'b0;
        end
        else if (en_i) begin
            ready_o <= 1'b1;
            a_o     <= {a_i[XLEN-2:0], 1'b0}; // 被除數左移 1 bit
            b_o     <= b_i;
            if (sub_ok) begin
                // 夠減：更新餘數為相減結果，商數左移並補 1
                rem_o <= sub_tmp[XLEN-1:0];
                quo_o <= {quo_i[XLEN-2:0], 1'b1};
            end
            else begin
                // 不夠減：保留移位後的餘數，商數左移並補 0
                rem_o <= rem_shift[XLEN-1:0];
                quo_o <= {quo_i[XLEN-2:0], 1'b0};
            end
        end
        else begin
            ready_o <= 1'b0;
            a_o     <= 'b0;
            b_o     <= 'b0;
            rem_o   <= 'b0;
            quo_o   <= 'b0;
        end
    end

endmodule
