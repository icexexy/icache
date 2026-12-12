.text
.global _start
_start:
    li  x1, 0x123489ab     # x1  = 123489ab
    li  x2, 0x00000055     # x2  = 00000055
    li  x3, 0x0000fe80     # x3  = 0000fe80
    li  x5, 0x1000         # x5  = 00001000 (RAM 資料區基底位址)

    # 1. SW & LW
    sw  x1, 0(x5)          # mem[0x1000] = 123489ab
    lw  x6, 0(x5)          # x6  = 123489ab

    # 2. LB & LBU (測 offset 0, 1, 2, 3 與正負符號擴充)
    lb  x7,  0(x5)         # x7  = ffffffab
    lbu x8,  0(x5)         # x8  = 000000ab
    lb  x9,  1(x5)         # x9  = ffffff89
    lbu x10, 2(x5)         # x10 = 00000034
    lb  x11, 3(x5)         # x11 = 00000012

    # 3. LH & LHU (測 offset 0, 2 與正負符號擴充)
    lh  x12, 0(x5)         # x12 = ffff89ab
    lhu x13, 0(x5)         # x13 = 000089ab
    lh  x14, 2(x5)         # x14 = 00001234
    lhu x15, 2(x5)         # x15 = 00001234

    # 4. SB (單獨改寫 byte 1 與 byte 3，確認不蓋掉鄰近 byte)
    sb  x2, 1(x5)          # mem[0x1000] -> 123455ab
    sb  x3, 3(x5)          # mem[0x1000] -> 803455ab
    lw  x16, 0(x5)         # x16 = 803455ab

    # 5. SH (單獨改寫低 16-bit 與高 16-bit)
    sw  x1, 4(x5)          # mem[0x1004] = 123489ab
    sh  x3, 4(x5)          # mem[0x1004] -> 1234fe80
    lw  x17, 4(x5)         # x17 = 1234fe80
    sh  x3, 6(x5)          # mem[0x1004] -> fe80fe80
    lw  x18, 4(x5)         # x18 = fe80fe80

    # 6. Load-Use Hazard (緊接使用剛載入的 x19)
    lbu  x19, 4(x5)        # x19 = 00000080
    addi x20, x19, 1       # x20 = 00000081
.end
