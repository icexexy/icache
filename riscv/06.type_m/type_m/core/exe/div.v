module div#(parameter XLEN = 32)
(
    input wire                clk_i,
    input wire                rst_i,
    input wire                req_i,
    input wire[XLEN-1 : 0]    a_i, // 被除數
    input wire[XLEN-1 : 0]    b_i, // 除數
    output reg                ready_o,
    output reg[XLEN*2-1 : 0]  result_o // {remainder, quotient}
);

    wire is_b_zero = ~(|b_i);

    reg [XLEN-1 : 0]   reg32;
    reg [XLEN*2-1 : 0] result; // [63:32] 餘數, [31:0] 商
    reg [5 : 0]        cnt;
    wire is_calc_done = ~(|cnt);

    localparam S_IDLE = 3'b000;
    localparam S_CALC = 3'b001;
    localparam S_DONE = 3'b011;
    reg [2 : 0] S, S_nxt;

    always @(posedge clk_i) begin
        if (rst_i | ~req_i)
            S <= S_IDLE;
        else
            S <= S_nxt;
    end

    always @(*) begin
        case (S)
            S_IDLE: S_nxt = (is_b_zero) ? S_DONE : S_CALC;
            S_CALC: S_nxt = (is_calc_done) ? S_DONE : S_CALC;
            S_DONE: S_nxt = S_IDLE;
            default: S_nxt = S_IDLE;
        endcase
    end

    // 33-bit 減法避免餘數左移時溢位
    wire [XLEN : 0] rem_shift = result[XLEN*2-1 : XLEN-1];
    wire [XLEN : 0] sub_res   = rem_shift - {1'b0, reg32};

    always @(posedge clk_i) begin
        if (S == S_IDLE && req_i == 1'b1) begin
            if (is_b_zero) begin
                result <= {a_i, {XLEN{1'b1}}}; // 除以 0: rem = a_i, quot = 0xffffffff
            end else begin
                cnt    <= 6'd31;
                reg32  <= b_i;
                result <= {{XLEN{1'b0}}, a_i};
            end
        end else if (S == S_CALC) begin
            cnt <= cnt - 6'd1;
            if (sub_res[XLEN] == 1'b0)
                result <= {sub_res[XLEN-1 : 0], result[XLEN-2 : 0], 1'b1};
            else
                result <= {result[XLEN*2-2 : 0], 1'b0};
        end
    end

    always @(posedge clk_i) begin
        if (S == S_DONE) begin
            result_o <= result;
            ready_o  <= 1'b1;
        end else begin
            result_o <= result_o;
            ready_o  <= 1'b0;
        end
    end
endmodule
