.org 0x0
.global _start
_start:
    ori  x3,  x0, 4       # x3  = 00000004 (shift amount)
    ori  x1,  x0, 10      # x1  = 0000000a
    ori  x2,  x0, -20     # x2  = ffffffec (-20)
    add  x4,  x1, x2      # x4  = fffffff6 (-10)
    sub  x5,  x1, x2      # x5  = 0000001e (30)
    sll  x6,  x1, x3      # x6  = 000000a0
    slt  x7,  x2, x1      # x7  = 00000001 (有號: -20 < 10)
    sltu x8,  x2, x1      # x8  = 00000000 (無號: ffffffec < a 為假)
    sltu x9,  x1, x2      # x9  = 00000001 (無號: a < ffffffec 為真)
    xor  x10, x1, x5      # x10 = 00000014
    srl  x11, x2, x3      # x11 = 0ffffffe (邏輯右移補 0)
    sra  x12, x2, x3      # x12 = fffffffe (算術右移補 1)
    or   x13, x1, x3      # x13 = 0000000e
    and  x14, x1, x5      # x14 = 0000000a