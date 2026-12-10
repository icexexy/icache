#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include "Vcounter.h"
#include "verilated_vcd_c.h"

vluint64_t main_time = 0;

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);

    VerilatedVcdC* tfp = new VerilatedVcdC();
    Vcounter *top = new Vcounter("top");
    top->trace(tfp, 0);
    tfp->open("wave.vcd");

    // 初始狀態：先給 rst = 1 讓計數器歸零
    top->clk = 0;
    top->rst = 1;

    // 模擬 40 個時間單位（約 20 個完整 clock 週期）
    while (main_time < 40 && !Verilated::gotFinish()) {
        // 每個時間單位反轉一次 clk（0 -> 1 -> 0 -> 1）
        top->clk = !top->clk;

        // 過了前 4 個時間單位後，放開 reset 開始計數
        if (main_time >= 4) {
            top->rst = 0;
        }

        top->eval();
        printf("time=%ld, clk=%d, rst=%d, q=%d\n", main_time, top->clk, top->rst, top->q);
        tfp->dump(main_time);
        main_time++;
    }

    top->final();
    tfp->close();
    delete top;
    delete tfp;
    return 0;
}