`include "defines.v"

module icache (
    input  wire                   clk_i,
    input  wire                   rst_i,

    // 與 CPU IF 階段溝通
    input  wire                   ce_i,
    input  wire [`ADDR_WIDTH-1:0] pc_i,
    input  wire                   flush_i,      // jump 或 interrupt flush
    input  wire                   stall_pc_i,   // 來自 pipe_ctrl 的 stall_o[0]，用於精準計算 hit 次數
    output wire [`DATA_WIDTH-1:0] inst_o,
    output wire                   stallreq_o,   // 送往 pipe_ctrl 的 stallreq_from_if_i

    // 監聽資料端寫入 (處理 fence.i / self-modifying code 一致性)
    input  wire                   ram_we_i,
    input  wire [`ADDR_WIDTH-1:0] ram_addr_i,

    // 與外部指令記憶體 (dpram) 溝通
    output wire                   rom_ce_o,
    output wire [`ADDR_WIDTH-1:0] rom_addr_o,
    input  wire [`DATA_WIDTH-1:0] rom_data_i
);

    // 1 KB Direct-Mapped I-Cache: 64 Lines x 4 Words (16 Bytes/Line)
    // pc[31:10] = 22-bit Tag, pc[9:4] = 6-bit Index, pc[3:2] = 2-bit Word Offset
    localparam CACHE_LINES = 64;
    localparam S_IDLE      = 1'b0;
    localparam S_REFILL    = 1'b1;

    reg        valid_array [0:CACHE_LINES-1];
    reg [21:0] tag_array   [0:CACHE_LINES-1];
    reg [31:0] data_array  [0:CACHE_LINES-1][0:3];

    reg        state;
    reg [21:0] miss_tag;
    reg [5:0]  miss_index;
    reg [1:0]  refill_cnt;
    reg        just_refilled; // 避免剛補完資料那拍重複算成一次 Hit

    // 效能統計計數器
    reg [63:0] hit_cnt;
    reg [63:0] miss_cnt;

    wire [21:0] pc_tag      = pc_i[31:10];
    wire [5:0]  pc_index    = pc_i[9:4];
    wire [1:0]  pc_offset   = pc_i[3:2];

    wire [21:0] snoop_tag   = ram_addr_i[31:10];
    wire [5:0]  snoop_index = ram_addr_i[9:4];

    wire hit = (state == S_IDLE) && valid_array[pc_index] && (tag_array[pc_index] == pc_tag);
    wire snoop_hit_refill = ram_we_i && (miss_index == snoop_index) && (miss_tag == snoop_tag);

    // 組合輸出
    assign stallreq_o = (ce_i == 1'b1) && !flush_i && ((state == S_REFILL) || !hit);
    assign inst_o     = (ce_i == 1'b1 && hit) ? data_array[pc_index][pc_offset] : `NOP;

    // 只有 REFILL 階段才去存取外部 dpram
    assign rom_ce_o   = (state == S_REFILL);
    assign rom_addr_o = {miss_tag, miss_index, refill_cnt, 2'b00};

    integer i;
    always @(posedge clk_i) begin
        if (rst_i == 1'b1) begin
            for (i = 0; i < CACHE_LINES; i = i + 1) begin
                valid_array[i] <= 1'b0;
            end
            state         <= S_IDLE;
            miss_tag      <= 22'd0;
            miss_index    <= 6'd0;
            refill_cnt    <= 2'd0;
            just_refilled <= 1'b0;
            hit_cnt       <= 64'd0;
            miss_cnt      <= 64'd0;
        end else begin
            case (state)
                S_IDLE: begin
                    if (flush_i) begin
                        just_refilled <= 1'b0;
                    end else if (ce_i == 1'b1) begin
                        if (hit) begin
                            // 只有當 PC 真正往前推進（沒被 ID/EXE 卡住）時才計入一次 Hit
                            if (!stall_pc_i) begin
                                if (!just_refilled) begin
                                    hit_cnt <= hit_cnt + 64'd1;
                                end
                                just_refilled <= 1'b0;
                            end
                        end else begin
                            // Cache Miss：先清掉舊的 valid，再開始分 4 拍補資料
                            valid_array[pc_index] <= 1'b0;
                            state                 <= S_REFILL;
                            miss_tag              <= pc_tag;
                            miss_index            <= pc_index;
                            refill_cnt            <= 2'd0;
                            just_refilled         <= 1'b0;
                            miss_cnt              <= miss_cnt + 64'd1;
                        end
                    end
                end

                S_REFILL: begin
                    if (flush_i || snoop_hit_refill) begin
                        // 補資料中途遇到分支猜錯/中斷，或目標剛被改寫：直接放棄搬運
                        state         <= S_IDLE;
                        refill_cnt    <= 2'd0;
                        just_refilled <= 1'b0;
                    end else begin
                        data_array[miss_index][refill_cnt] <= rom_data_i;
                        if (refill_cnt == 2'd3) begin
                            tag_array[miss_index]   <= miss_tag;
                            valid_array[miss_index] <= 1'b1;
                            state                   <= S_IDLE;
                            refill_cnt              <= 2'd0;
                            just_refilled           <= 1'b1;
                        end else begin
                            refill_cnt <= refill_cnt + 2'd1;
                        end
                    end
                end
            endcase

            // 資料寫入記憶體時，若命中現有 I-Cache 行則設為無效
            if (ram_we_i && valid_array[snoop_index] && (tag_array[snoop_index] == snoop_tag)) begin
                valid_array[snoop_index] <= 1'b0;
            end
        end
    end

    // 模擬結束時印出 I-Cache 命中率統計
    // synthesis translate_off
    final begin
        if ((hit_cnt + miss_cnt) > 0) begin
            $display("========================================");
            $display("[ICache] Total Fetches : %0d", hit_cnt + miss_cnt);
            $display("[ICache] Hits          : %0d", hit_cnt);
            $display("[ICache] Misses        : %0d", miss_cnt);
            $display("[ICache] Hit Rate      : %0.2f %%", (100.0 * hit_cnt) / (hit_cnt + miss_cnt));
            $display("========================================");
        end
    end
    // synthesis translate_on

endmodule
