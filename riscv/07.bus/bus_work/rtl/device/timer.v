`include "defines.v"

module timer (
  input  wire        clk_i,
  input  wire        rst_i,

  input  wire        req_i,
  input  wire        we_i,
  input  wire [31:0] addr_i,
  input  wire [31:0] wdata_i,
  output reg  [31:0] rdata_o
);

  localparam [7:0] TIMER_CTRL_ADDR = 8'h00;
  localparam [7:0] TIMER_CNT_ADDR  = 8'h04;
  localparam [7:0] TIMER_CMP_ADDR  = 8'h08;

  reg        en_q;
  reg [31:0] cnt_q;
  reg [31:0] cmp_q;

  wire [7:0] reg_addr = addr_i[7:0];

  // 計數與暫存器寫入（同步時序）
  always @(posedge clk_i) begin
        if (rst_i == `RESET_ENABLE) begin
            en_q  <= 1'b0;
            cnt_q <= 32'd0;
            cmp_q <= 32'd0;
        end else begin
            if (req_i && we_i) begin
                case (addr_i[7:0])
                    8'h00: begin // CTRL: bit0 = enable, bit1 = clear
                        en_q  <= wdata_i[0];
                        cnt_q <= wdata_i[1] ? 32'd0 : (wdata_i[0] ? cnt_q + 32'd1 : cnt_q);
                    end
                    8'h04: begin // CNT: 直接寫入計數值
                        cnt_q <= wdata_i;
                    end
                    8'h08: begin // CMP: 比較值
                        cmp_q <= wdata_i;
                        if (en_q) cnt_q <= cnt_q + 32'd1;
                    end
                    default: begin
                        if (en_q) cnt_q <= cnt_q + 32'd1;
                    end
                endcase
            end else if (en_q) begin
                cnt_q <= cnt_q + 32'd1;
            end
        end
    end

  // 暫存器讀取（配合 bus.v 的組合邏輯 0-cycle 回應）
  always @(*) begin
    if (rst_i == `RESET_ENABLE) begin
      rdata_o = 32'd0;
    end else if (req_i && !we_i) begin
      case (reg_addr)
        TIMER_CTRL_ADDR: rdata_o = {31'd0, en_q};
        TIMER_CNT_ADDR:  rdata_o = cnt_q;
        TIMER_CMP_ADDR:  rdata_o = cmp_q;
        default:         rdata_o = 32'd0;
      endcase
    end else begin
      rdata_o = 32'd0;
    end
  end

endmodule
