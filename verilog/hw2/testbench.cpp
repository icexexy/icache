#include <stdio.h>
#include <stdlib.h>
#include "Valu_4bit.h"
#include "verilated_vcd_c.h"

vluint64_t main_time = 0;

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);

    VerilatedVcdC* tfp = new VerilatedVcdC();
    Valu_4bit *top = new Valu_4bit("top");
    top->trace(tfp, 0);
    tfp->open("wave.vcd");

    // 測試案例：a = 10 (4'b1010), b = 7 (4'b0111), cin = 0
    top->a_i = 0b1010;
    top->b_i = 0b0111;
    top->cin_i = 0;

    for (int op = 0; op <= 2; op++) {
        top->op_i = op;
        top->eval();
        printf("time=%ld | op=%d | a=%d, b=%d, cin=%d => res=%d (0x%x), cout=%d\n",
               main_time, top->op_i, top->a_i, top->b_i, top->cin_i, top->res_o, top->res_o, top->cout_o);
        tfp->dump(main_time);
        main_time++;
    }

    top->final();
    tfp->close();
    delete top;
    return 0;
}