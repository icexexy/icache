.text
.global _start
_start:
    addi x10, x0, 5        # x10 = 00000005
    addi x11, x0, 5        # x11 = 00000005
    addi x12, x0, -5       # x12 = fffffffb (-5)

    # 1. BEQ (跳) & BNE (不跳)
    beq  x10, x11, L_beq
    addi x20, x0, 99       # 應被 flush 跳過
L_beq:
    bne  x10, x11, L_fail
    addi x1,  x0, 1        # x1 = 00000001

    # 2. BNE (跳)
    bne  x10, x12, L_bne
    addi x20, x0, 99
L_bne:
    addi x2,  x0, 2        # x2 = 00000002

    # 3. BLTU (不跳) & BLT (有號 -5 < 5 跳)
    bltu x12, x10, L_fail
    blt  x12, x10, L_blt
    addi x20, x0, 99
L_blt:
    addi x3,  x0, 3        # x3 = 00000003

    # 4. BGE (有號 -5 >= 5 不跳, 5 >= -5 跳)
    bge  x12, x10, L_fail
    bge  x10, x12, L_bge
    addi x20, x0, 99
L_bge:
    addi x4,  x0, 4        # x4 = 00000004

    # 5. BLTU (無號 5 < fffffffb 跳)
    bltu x10, x12, L_bltu
    addi x20, x0, 99
L_bltu:
    addi x5,  x0, 5        # x5 = 00000005

    # 6. BGEU (無號 5 >= fffffffb 不跳, fffffffb >= 5 跳)
    bgeu x10, x12, L_fail
    bgeu x12, x10, L_bgeu
    addi x20, x0, 99
L_bgeu:
    addi x6,  x0, 6        # x6 = 00000006

    # 7. JAL 呼叫 L_func 並以 JALR 返回
    jal  x15, L_func       # PC=0x64 -> x15 = 00000068
    addi x7,  x16, 10      # PC=0x68 -> 返回後算出 x7 = 0x20 + 10 = 0000002a

    # 8. JALR 奇數偏移 (驗證 LSB 清零: (0x68 + 13) & ~1 = 0x74)
    jalr x17, x15, 13      # PC=0x6c -> x17 = 00000070, 跳往 L_jalr_ok (0x74)
    addi x20, x0, 99       # PC=0x70 -> 應被跳過
L_jalr_ok:
    addi x8,  x0, 8        # PC=0x74 -> x8 = 00000008
    jal  x0,  L_done       # 同時測試 rd = x0 不改寫 x0

L_func:
    addi x16, x0, 0x20     # x16 = 00000020
    jalr x0,  x15, 0       # 返回 0x68

L_fail:
    addi x20, x0, 99

L_done:
    jal  x0,  L_done       # 停在原地結束
.end
