#include "os.h"
#include "riscv.h"

void start_kernel(void)
{
    uint32_t old_val, cur_val;

    printf("=== CSR 6 Instructions Test ===\n");

    // 1. CSRRW: mscratch = 0x12345678
    asm volatile("csrrw %0, mscratch, %1" : "=r"(old_val) : "r"(0x12345678));
    cur_val = r_mscratch();
    printf("1. CSRRW : old=%08x, cur=%08x (expect 12345678)\n", old_val, cur_val);

    // 2. CSRRS: mscratch |= 0x0000000F -> 0x1234567F
    asm volatile("csrrs %0, mscratch, %1" : "=r"(old_val) : "r"(0x0000000F));
    cur_val = r_mscratch();
    printf("2. CSRRS : old=%08x, cur=%08x (expect 1234567f)\n", old_val, cur_val);

    // 3. CSRRC: mscratch &= ~0x000000F0 -> 0x1234560F
    asm volatile("csrrc %0, mscratch, %1" : "=r"(old_val) : "r"(0x000000F0));
    cur_val = r_mscratch();
    printf("3. CSRRC : old=%08x, cur=%08x (expect 1234560f)\n", old_val, cur_val);

    // 4. CSRRWI: mscratch = 0x15 (zimm = 21)
    asm volatile("csrrwi %0, mscratch, 0x15" : "=r"(old_val));
    cur_val = r_mscratch();
    printf("4. CSRRWI: old=%08x, cur=%08x (expect 00000015)\n", old_val, cur_val);

    // 5. CSRRSI: mscratch |= 0x0A -> 0x0000001F
    asm volatile("csrrsi %0, mscratch, 0x0A" : "=r"(old_val));
    cur_val = r_mscratch();
    printf("5. CSRRSI: old=%08x, cur=%08x (expect 0000001f)\n", old_val, cur_val);

    // 6. CSRRCI: mscratch &= ~0x05 -> 0x0000001A
    asm volatile("csrrci %0, mscratch, 0x05" : "=r"(old_val));
    cur_val = r_mscratch();
    printf("6. CSRRCI: old=%08x, cur=%08x (expect 0000001a)\n", old_val, cur_val);
}

