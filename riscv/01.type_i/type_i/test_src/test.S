.org 0x0
.global _start
_start:
    addi  x1,  x0, 10      # x1  = 0000000a
    addi  x2,  x1, -20     # x2  = fffffff6 (-10)
    slti  x3,  x2, 0       # x3  = 00000001 (有號: -10 < 0)
    sltiu x4,  x2, 0       # x4  = 00000000 (無號: 0xfffffff6 < 0 為假)
    sltiu x5,  x1, -1      # x5  = 00000001 (無號: 10 < 0xffffffff 為真)
    ori   x6,  x1, 5       # x6  = 0000000f
    andi  x7,  x6, 6       # x7  = 00000006
    xori  x8,  x6, -1      # x8  = fffffff0
    slli  x9,  x1, 4       # x9  = 000000a0
    srli  x10, x8, 4       # x10 = 0fffffff (邏輯右移補 0)
    srai  x11, x8, 4       # x11 = ffffffff (算術右移補 1)