#include "util.h"
#include "soc_reg.h"
#include "kprintf.h"

#define TIMER_BASE 0x300000U
#define TIMER_CTRL (TIMER_BASE + 0x00U)
#define TIMER_CNT  (TIMER_BASE + 0x04U)
#define TIMER_CMP  (TIMER_BASE + 0x08U)

int main(int argc, char **argv)
{
  volatile uint32_t *timer_ctrl = (volatile uint32_t *)TIMER_CTRL;
  volatile uint32_t *timer_cnt  = (volatile uint32_t *)TIMER_CNT;

  // 1. 清除並啟動計時器 (bit0 = enable, bit1 = clear)
  *timer_ctrl = 0x3U;

  // 2. 讓計時器跑一小段迴圈
  for (volatile int i = 0; i < 10; i++) {
  }

  uint32_t c1 = *timer_cnt;

  for (volatile int i = 0; i < 10; i++) {
  }

  uint32_t c2 = *timer_cnt;

  // 3. 停止計時並清零
  *timer_ctrl = 0x2U;
  uint32_t c3 = *timer_cnt;

  printf("Timer test: c1=%d, c2=%d, after_clr=%d\n", c1, c2, c3);
  sim_halt();
  return 0;
}