`include "defines.v"
/* verilator lint_off UNUSEDSIGNAL */
module bpu(
    input wire clk_i,
    input wire rst_i,

    // 1. IF 階段查詢用
    input wire[`ADDR_WIDTH-1:0]  pc_i,
    output wire                   pred_taken_o,
    output wire[`ADDR_WIDTH-1:0] pred_target_o,

    // 2. EXE 階段更新用
    input wire                    bp_update_en_i,
    input wire[`ADDR_WIDTH-1:0]  bp_pc_i,
    input wire                    bp_taken_i,
    input wire[`ADDR_WIDTH-1:0]  bp_target_i,
    input wire                    bp_mispred_i   // 1 = 猜錯, 0 = 猜對
);

    reg                    valid   [0:63];
    reg[`ADDR_WIDTH-9:0]   tag     [0:63];
    reg[`ADDR_WIDTH-1:0]   target  [0:63];
    reg[1:0]               counter [0:63];

    // 統計準確率用的計數器
    reg [31:0] total_branches;
    reg [31:0] correct_preds;

    wire[5:0]              r_idx = pc_i[7:2];
    wire[`ADDR_WIDTH-9:0]  r_tag = pc_i[`ADDR_WIDTH-1:8];

    wire[5:0]              w_idx = bp_pc_i[7:2];
    wire[`ADDR_WIDTH-9:0]  w_tag = bp_pc_i[`ADDR_WIDTH-1:8];

    wire hit = valid[r_idx] && (tag[r_idx] == r_tag);
    assign pred_taken_o  = hit && counter[r_idx][1];
    //assign pred_taken_o  = 1'b0;
    assign pred_target_o = pred_taken_o ? target[r_idx] : `ZERO;

    integer i;
    always @(posedge clk_i) begin
        if (rst_i == 1'b1) begin
            total_branches <= 32'd0;
            correct_preds  <= 32'd0;
            for (i = 0; i < 64; i = i + 1) begin
                valid[i]   <= 1'b0;
                tag[i]     <= {(`ADDR_WIDTH-8){1'b0}};
                target[i]  <= `ZERO;
                counter[i] <= 2'b01;
            end
        end else if (bp_update_en_i) begin
            // 統計總次數與猜對次數
            total_branches <= total_branches + 32'd1;
            if (!bp_mispred_i)
                correct_preds <= correct_preds + 32'd1;

            valid[w_idx]  <= 1'b1;
            tag[w_idx]    <= w_tag;
            target[w_idx] <= bp_target_i;

            if (valid[w_idx] && (tag[w_idx] == w_tag)) begin
                if (bp_taken_i) begin
                    if (counter[w_idx] != 2'b11)
                        counter[w_idx] <= counter[w_idx] + 2'b01;
                end else begin
                    if (counter[w_idx] != 2'b00)
                        counter[w_idx] <= counter[w_idx] - 2'b01;
                end
            end else begin
                counter[w_idx] <= bp_taken_i ? 2'b10 : 2'b01;
            end
        end
    end

    // 模擬結束時自動印出統計結果
    final begin
        if (total_branches > 0) begin
            $display("========================================");
            $display("[BPU] Total Branches : %0d", total_branches);
            $display("[BPU] Correct Preds  : %0d", correct_preds);
            $display("[BPU] Accuracy       : %0.2f %%", (correct_preds * 100.0) / total_branches);
            $display("========================================");
        end
    end

endmodule
