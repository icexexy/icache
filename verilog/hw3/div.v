module div#(parameter XLEN = 32)
(
    input wire              clk_i,
    input wire              rst_i,
    input wire[XLEN-1 : 0]  a_i, // 被除數 (Dividend)
    input wire[XLEN-1 : 0]  b_i, // 除數 (Divisor)
    input wire              req_i,
    output reg              ready_o,
    output reg[XLEN-1 : 0]  quotient_o,  // 商數
    output reg[XLEN-1 : 0]  remainder_o  // 餘數
);

wire is_a_zero, is_b_zero;
assign is_a_zero = ~(|a_i);
assign is_b_zero = ~(|b_i);

wire [XLEN-1 : 0] op_a, op_b;
assign op_a = a_i;
assign op_b = b_i;

wire              is_calc_done;
reg  [XLEN-1 : 0] reg32;          // 存放除數 b_i
/* verilator lint_off UNUSEDSIGNAL */
reg  [XLEN*2 : 0] result;         // 65-bit: 高 33-bit 放餘數，低 32-bit 放商數
/* verilator lint_on UNUSEDSIGNAL */
reg  [ 5 : 0]     cnt;

assign is_calc_done = ~|cnt;

wire [XLEN-1 : 0] div_quot, div_rem;
assign div_quot = result[31 : 0];
assign div_rem  = result[63 : 32];

// ================================================================================
// Finite State Machine (完全沿用 t3 架構)
// ================================================================================
localparam S_IDLE = 3'b000;
localparam S_CALC = 3'b001;
localparam S_DONE = 3'b011;
reg [2 : 0] S, S_nxt;

always @(posedge clk_i)
begin
    if (rst_i | ~req_i)
        S <= S_IDLE;
    else
        S <= S_nxt;
end

always @(*)
begin
    case (S)
        S_IDLE:
            S_nxt = (is_a_zero | is_b_zero) ? S_DONE : S_CALC;
        S_CALC:
            S_nxt = (is_calc_done) ? S_DONE : S_CALC;
        S_DONE:
            S_nxt = S_IDLE;
        default:
            S_nxt = S_IDLE;
    endcase
end

// ================================================================================
// Computation (左移試減法)
// ================================================================================
// 1. 先將 65-bit 暫存器整體左移 1 bit
wire [64 : 0] result_shifted = {result[63 : 0], 1'b0};

// 2. 取出左移後的高 33 bits 作為被減數，減去 33-bit 擴展的除數
wire [32 : 0] sub_opa = result_shifted[64 : 32];
wire [32 : 0] sub_opb = {1'b0, reg32};
wire [32 : 0] sub_tmp = sub_opa - sub_opb;

// 3. 若最高位 (borrow/sign bit) sub_tmp[32] == 0，代表「夠減」(sub_opa >= sub_opb)
wire sub_ok = ~sub_tmp[32];

// 4. 夠減：高 33 bits 更新為減完的差值，最低位補 1 (商數 bit = 1)
//    不夠減：保留左移後的值，最低位維持 0 (商數 bit = 0)
wire [64 : 0] result_next = sub_ok ? {sub_tmp, result_shifted[31 : 1], 1'b1} 
                                   : result_shifted;

always @(posedge clk_i)
begin
    if (S == S_IDLE && req_i == 1'b1)
    begin
        if (is_b_zero) // 除以 0 例外處理 (依 RISC-V 規範商全為 1，餘數為被除數)
        begin
            result <= {1'b0, op_a, {XLEN{1'b1}}};
        end
        else if (is_a_zero) // 0 除以任何非零數，商與餘數皆為 0
        begin
            result <= 65'b0;
        end
        else
        begin
            cnt    <= 'd31;
            reg32  <= op_b;
            result <= {1'b0, 32'b0, op_a}; // 初始將被除數放在低 32 bits
        end
    end
    else if (S == S_CALC)
    begin
        cnt    <= cnt - 'd1;
        result <= result_next;
    end
end

// ================================================================================
// Output signals
// ================================================================================
always @(posedge clk_i)
begin
    if (S == S_DONE) begin
        quotient_o  <= div_quot;
        remainder_o <= div_rem;
        ready_o     <= 1'b1;
    end else begin
        quotient_o  <= quotient_o;
        remainder_o <= remainder_o;
        ready_o     <= 1'b0;
    end
end

endmodule
