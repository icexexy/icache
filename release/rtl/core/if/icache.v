`include "defines.v"

module icache #(
    parameter [0:0] ICACHE_ENABLE = 1'b1, // 1: 開啟 2-way I-Cache, 0: 關閉快取 (直連外部記憶體)
    parameter [7:0] MEM_LATENCY   = 8'd0  // 模擬外部記憶體讀取延遲 (0 = 理想記憶體, 建議實測 8)
)(
    input  wire                   clk_i,
    input  wire                   rst_i,

    // 與 CPU IF 階段溝通
    input  wire                   ce_i,
    input  wire [`ADDR_WIDTH-1:0] pc_i,
    input  wire                   flush_i,      // jump 或 interrupt flush
    input  wire                   stall_pc_i,   // 來自 pipe_ctrl 的 stall_o[0]
    output wire [`DATA_WIDTH-1:0] inst_o,
    output wire                   stallreq_o,   // 送往 pipe_ctrl 的 stallreq_from_if_i

    // 監聽資料端寫入 (處理 fence.i / self-modifying code 一致性)
    input  wire                   ram_we_i,
    input  wire [`ADDR_WIDTH-1:0] ram_addr_i,

    // 與外部指令記憶體 (dpram 指令端) 溝通
    output wire                   rom_ce_o,
    output wire [`ADDR_WIDTH-1:0] rom_addr_o,
    input  wire [`DATA_WIDTH-1:0] rom_data_i
);

    // 1 KB 2-Way Set-Associative I-Cache: 32 Sets x 2 Ways x 4 Words (16 Bytes/Line)
    // pc[31:9] = 23-bit Tag, pc[8:4] = 5-bit Index, pc[3:2] = 2-bit Word Offset
    localparam NUM_SETS = 32;

    reg        valid_array [0:1][0:NUM_SETS-1];
    reg [22:0] tag_array   [0:1][0:NUM_SETS-1];
    reg [31:0] data_array  [0:1][0:NUM_SETS-1][0:3];
    reg        lru_array   [0:NUM_SETS-1]; // 0 = Way 0 較久未用, 1 = Way 1 較久未用

    wire [22:0] pc_tag      = pc_i[31:9];
    wire [4:0]  pc_index    = pc_i[8:4];
    wire [1:0]  pc_offset   = pc_i[3:2];

    wire [22:0] snoop_tag   = ram_addr_i[31:9];
    wire [4:0]  snoop_index = ram_addr_i[8:4];

    reg  [22:0] miss_tag;
    reg  [4:0]  miss_index;
    reg         miss_way;
    reg  [1:0]  refill_cnt;
    reg  [7:0]  wait_cnt;
    reg         just_refilled;

    // 效能統計計數器
    reg  [63:0] hit_cnt;
    reg  [63:0] miss_cnt;

    // ================================================================================
    // Finite State Machine (比照講義 3.FSM 狀態機三段式寫法)
    //
    localparam [1:0] S_IDLE   = 2'b00;
    localparam [1:0] S_WAIT   = 2'b01;
    localparam [1:0] S_REFILL = 2'b10;
    reg [1:0] S, S_nxt;

    // 雙路平行比對 Tag
    wire hit_way0 = (S == S_IDLE) && valid_array[0][pc_index] && (tag_array[0][pc_index] == pc_tag);
    wire hit_way1 = (S == S_IDLE) && valid_array[1][pc_index] && (tag_array[1][pc_index] == pc_tag);
    wire hit      = hit_way0 | hit_way1;

    // 決定替換路：優先填空格，滿了再踢 LRU 指定的那一路
    wire victim_way = !valid_array[0][pc_index] ? 1'b0 :
                      !valid_array[1][pc_index] ? 1'b1 :
                                                  lru_array[pc_index];

    wire snoop_hit_refill = ram_we_i && (miss_index == snoop_index) && (miss_tag == snoop_tag);
    wire is_wait_done     = ~|wait_cnt;     // 倒數計數歸零 (比照 mul.v)
    wire is_refill_done   = &refill_cnt;    // refill_cnt == 2'd3
    wire bypass_ready     = (wait_cnt >= MEM_LATENCY);

    always @(posedge clk_i) begin
        if (rst_i | ~ce_i | flush_i | ~ICACHE_ENABLE)
            S <= S_IDLE;
        else
            S <= S_nxt;
    end

    always @(*) begin
        case (S)
            S_IDLE: begin
                if (!hit)
                    S_nxt = (MEM_LATENCY == 8'd0) ? S_REFILL : S_WAIT;
                else
                    S_nxt = S_IDLE;
            end
            S_WAIT: begin
                if (snoop_hit_refill)
                    S_nxt = S_IDLE;
                else
                    S_nxt = is_wait_done ? S_REFILL : S_WAIT;
            end
            S_REFILL: begin
                if (snoop_hit_refill || is_refill_done)
                    S_nxt = S_IDLE;
                else
                    S_nxt = S_REFILL;
            end
            default:
                S_nxt = S_IDLE;
        endcase
    end

    // ================================================================================
    // Computation & Cache Array Update
    //
    integer i;
    always @(posedge clk_i) begin
        if (rst_i == 1'b1) begin
            for (i = 0; i < NUM_SETS; i = i + 1) begin
                valid_array[0][i] <= 1'b0;
                valid_array[1][i] <= 1'b0;
                lru_array[i]      <= 1'b0;
            end
            miss_tag      <= 23'd0;
            miss_index    <= 5'd0;
            miss_way      <= 1'b0;
            refill_cnt    <= 2'd0;
            wait_cnt      <= 8'd0;
            just_refilled <= 1'b0;
            hit_cnt       <= 64'd0;
            miss_cnt      <= 64'd0;
        end else if (!ICACHE_ENABLE) begin
            // 對照組模式：關閉快取，每筆取指模擬外部記憶體延遲
            if (flush_i || (ce_i == 1'b0)) begin
                wait_cnt <= 8'd0;
            end else if (!bypass_ready) begin
                wait_cnt <= wait_cnt + 8'd1;
            end else if (!stall_pc_i) begin
                wait_cnt <= 8'd0;
                miss_cnt <= miss_cnt + 64'd1;
            end
        end else begin
            if (S == S_IDLE) begin
                if (flush_i) begin
                    just_refilled <= 1'b0;
                end else if (ce_i == 1'b1) begin
                    if (hit) begin
                        if (!stall_pc_i) begin
                            lru_array[pc_index] <= hit_way0 ? 1'b1 : 1'b0;
                            if (!just_refilled) begin
                                hit_cnt <= hit_cnt + 64'd1;
                            end
                            just_refilled <= 1'b0;
                        end
                    end else begin
                        // Miss：先清掉目標路 valid，避免中途被 flush 留下殘缺資料
                        valid_array[victim_way][pc_index] <= 1'b0;
                        miss_tag      <= pc_tag;
                        miss_index    <= pc_index;
                        miss_way      <= victim_way;
                        refill_cnt    <= 2'd0;
                        wait_cnt      <= (MEM_LATENCY > 8'd0) ? (MEM_LATENCY - 8'd1) : 8'd0;
                        just_refilled <= 1'b0;
                        miss_cnt      <= miss_cnt + 64'd1;
                    end
                end
            end else if (S == S_WAIT) begin
                if (flush_i || snoop_hit_refill) begin
                    wait_cnt      <= 8'd0;
                    just_refilled <= 1'b0;
                end else if (!is_wait_done) begin
                    wait_cnt <= wait_cnt - 8'd1;
                end else begin
                    refill_cnt <= 2'd0;
                end
            end else if (S == S_REFILL) begin
                if (flush_i || snoop_hit_refill) begin
                    refill_cnt    <= 2'd0;
                    just_refilled <= 1'b0;
                end else begin
                    data_array[miss_way][miss_index][refill_cnt] <= rom_data_i;
                    if (is_refill_done) begin
                        tag_array[miss_way][miss_index]   <= miss_tag;
                        valid_array[miss_way][miss_index] <= 1'b1;
                        lru_array[miss_index]             <= ~miss_way;
                        refill_cnt                        <= 2'd0;
                        just_refilled                     <= 1'b1;
                    end else begin
                        refill_cnt <= refill_cnt + 2'd1;
                    end
                end
            end

            // 資料寫入記憶體時，同步檢查雙路以維持一致性 (fence.i)
            if (ram_we_i) begin
                if (valid_array[0][snoop_index] && (tag_array[0][snoop_index] == snoop_tag))
                    valid_array[0][snoop_index] <= 1'b0;
                if (valid_array[1][snoop_index] && (tag_array[1][snoop_index] == snoop_tag))
                    valid_array[1][snoop_index] <= 1'b0;
            end
        end
    end

    // ================================================================================
    // Output signals (比照講義 exe_type_m 的 req & ~ready 停頓握手)
    //
    wire ready = ICACHE_ENABLE ? hit : bypass_ready;

    assign stallreq_o = (ce_i & ~ready & ~flush_i);

    assign inst_o = (ce_i != 1'b1) ? `NOP :
        ICACHE_ENABLE ? (hit ? (hit_way0 ? data_array[0][pc_index][pc_offset]
                                         : data_array[1][pc_index][pc_offset]) : `NOP)
                      : (bypass_ready ? rom_data_i : `NOP);

    assign rom_ce_o   = ICACHE_ENABLE ? (S == S_REFILL) : ce_i;
    assign rom_addr_o = ICACHE_ENABLE ? {miss_tag, miss_index, refill_cnt, 2'b00} : pc_i;

    // 模擬結束時印出統計數據
    // synthesis translate_off
    final begin
        if (ICACHE_ENABLE && (hit_cnt + miss_cnt) > 0) begin
            $display("========================================");
            $display("[ICache] Mode          : 2-Way Set-Associative (1KB)");
            $display("[ICache] Mem Latency   : %0d cycles", MEM_LATENCY);
            $display("[ICache] Total Fetches : %0d", hit_cnt + miss_cnt);
            $display("[ICache] Hits          : %0d", hit_cnt);
            $display("[ICache] Misses        : %0d", miss_cnt);
            $display("[ICache] Hit Rate      : %0.2f %%", (100.0 * hit_cnt) / (hit_cnt + miss_cnt));
            $display("========================================");
        end else if (!ICACHE_ENABLE && miss_cnt > 0) begin
            $display("========================================");
            $display("[ICache] Mode          : Bypass (No I-Cache)");
            $display("[ICache] Mem Latency   : %0d cycles", MEM_LATENCY);
            $display("[ICache] Total Fetches : %0d", miss_cnt);
            $display("========================================");
        end
    end
    // synthesis translate_on

endmodule
