#include "Vdiv.h"
#include <memory>
#include <iostream>
#include <stdlib.h> /* 亂數相關函數 */
#include <time.h>   /* 時間相關函數 */
#include "verilated_vcd_c.h"

vluint64_t main_time = 0; 

double sc_time_stamp()
{
    return (main_time);
}

void one_cycle(Vdiv *dut, VerilatedVcdC* tfp)
{
    dut->clk_i = 1;
    dut->eval();
    main_time += 5;
    tfp->dump(main_time); //dump wave
    dut->clk_i = 0;
    dut->eval();
    main_time += 5;
    tfp->dump(main_time); //dump wave
}

int main(int, char**) {
    Verilated::traceEverOn(true);
    VerilatedVcdC* tfp = new VerilatedVcdC();
    
    Vdiv *dut = new Vdiv("top");
    dut->trace(tfp, 0);
    tfp->open("wave.vcd"); 

    // rst after 5 cycle
    dut->rst_i = 1;
    for(int i=0; i<5; i++) {
        one_cycle(dut, tfp);
    }
    dut->rst_i = 0;
    dut->eval();
    printf("start...\n");
    srand( time(NULL) );
    int caseNum = 10;

    // 連續在每個 clock 餵入一筆測資 (展現 Pipeline 吞吐量優勢)
    int a_arr[10], b_arr[10];
    for (int i = 0; i < caseNum; i++) {
        a_arr[i] = rand() % 200;
        b_arr[i] = rand() % 199 + 1; // 避免除數為 0
    }

    int in_idx = 0;
    int out_idx = 0;
    dut->req_i = 1;

    while (out_idx < caseNum) {
        if (in_idx < caseNum) {
            dut->a_i = a_arr[in_idx];
            dut->b_i = b_arr[in_idx];
            in_idx++;
        }
        one_cycle(dut, tfp);

        if (dut->ready_o) {
            printf("Case %d: a=%d, b=%d => quotient=%d (ans:%d), remainder=%d (ans:%d)\n",
                   out_idx, a_arr[out_idx], b_arr[out_idx],
                   dut->quotient_o, a_arr[out_idx] / b_arr[out_idx],
                   dut->remainder_o, a_arr[out_idx] % b_arr[out_idx]);
            out_idx++;
        }
    }

    dut->req_i = 0;
    one_cycle(dut, tfp);

    printf("Total time=%lu\n", main_time);
    dut->final();
    tfp->close();
    delete dut;
    return 0;
}