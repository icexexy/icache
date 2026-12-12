# RISC-V SoC 效能優化實驗報告：Branch Predictor 與 I-Cache 導入分析

## 1. 實驗環境與測試參數

本實驗於自行設計之 5-Stage Pipeline RISC-V（RV32IM + Zicsr）處理器核心上，透過 Verilator 進行 RTL 層級模擬，並以業界標準嵌入式基準測試程式 **CoreMark** 評估微架構優化前後的運算效能與正確性。

* **指令集架構**：`rv32imzicsr`（`-mabi=ilp32`）
* **編譯器版本**：`riscv64-unknown-elf-gcc 14.2.0`
* **編譯優化參數**：`-O2 -fno-common -funroll-loops -finline-functions --param max-inline-insns-auto=20 -falign-functions=4 -falign-jumps=4 -falign-loops=4`
* **測試基準設定**：CoreMark 2K Performance Run（`ITERATIONS = 1000`、`CoreMark Size = 666`、`Memory location = STATIC`）
* **基準時脈設定**：`CPU_FREQ_HZ = 5,000,000`（5 MHz）
* **比較對象**：
  * **Baseline**：原始 5-Stage 循序執行核心（無分支預測、無指令快取）
  * **Optimized**：加入 **2-Bit Branch Predictor（BPU）** 與 **1KB 2-Way Set-Associative LRU I-Cache** 之優化核心

---

## 2. CoreMark 效能數據對比

兩個版本在跑完 1,000 次迭代後，四項核心演算法校驗碼（`crclist: 0xe714`、`crcmatrix: 0x1fd7`、`crcstate: 0x8e3a`、`crcfinal: 0xd340`）皆完全一致並通過 `Correct operation validated.` 驗證，確認硬體功能完全正確。

| 效能指標 | Baseline（原始） | Optimized（BPU + I-Cache） |
| :--- | :--- | :--- |
| **Total ticks（總週期）** | 725,601,859 | **408,832,860**（-43.66%） |
| **Total time（整數秒）** | 145 secs | **81 secs**（實際 81.77 s） |
| **Iterations/Sec** | 6（實際 6.89） | **12**（實際 12.23） |
| **CoreMark/MHz** | ~1.38 | **~2.45**（**1.77x 加速**） |

* **週期節省量**：共減少 **316,768,999** 個 clock cycles，整體執行時間縮短 **43.66%**。
* **效能水準定位**：優化後的 **2.45 CoreMark/MHz** 已達到商用嵌入式微控制器等級（與 ARM Cortex-M0+ 的 ~2.42 CoreMark/MHz 相當，並逼近商用 5-stage 核心 SiFive E31 的 ~2.73 CoreMark/MHz）。

---

## 3. 微架構硬體統計分析

在 Optimized 版本的 1,000 次 CoreMark 執行期間（總計 `408,861,198` CPU Cycles），硬體計數器記錄之實際運作表現如下：

### 分支預測器（BPU）
* **總分支指令數（Total Branches）**：`64,019,919`
* **預測命中數（Correct Predictions）**：`57,595,283`
* **預測失誤數（Mispredictions）**：`6,424,636`
* **預測準確率（Accuracy）**：**89.96%**

### 指令快取（I-Cache）
* **快取架構**：1KB 2-Way Set-Associative，採用 LRU 替換策略
* **主記憶體延遲設定（Mem Latency）**：`0 cycles`
* **總取指次數（Total Fetches）**：`320,248,471`
* **命中次數（Hits）**：`318,786,640`
* **失誤次數（Misses）**：`1,461,831`
* **快取命中率（Hit Rate）**：**99.54%**

---

## 4. 結果分析與討論

1. **BPU 為本次效能躍升（1.77x）的核心推手**
   在原始 Baseline 架構中，處理器未配備分支預測器，每當條件分支成立（Taken）時，皆須等到 EXE stage 才能確定跳躍目標，導致管線必須 flush 掉已預取的指令。導入 BPU 後，在超過 6,400 萬次分支中成功預測近九成（89.96%），大幅消除控制冒險（Control Hazard）帶來的管線懲罰。

2. **I-Cache 高命中率與記憶體延遲之關聯**
   1KB 2-Way LRU I-Cache 在 CoreMark 測試中展現了 **99.54%** 的極高命中率，證明其容量與關聯度足以有效涵蓋 CoreMark 的核心迴圈（Working Set）。在目前模擬環境的主記憶體延遲為 `0 cycles` 條件下，I-Cache Hit 與直接存取 RAM 皆為 1 cycle，因此本次數據尚未完全反映 I-Cache 的加速紅利；若將主記憶體延遲調整為真實系統常見的 10～20 cycles，99.54% 的命中率將能避免絕大多數的記憶體等待週期，帶來更顯著的整體加速倍率。

---

## 5. 結論與未來優化方向

本次專題成功在自行設計的 RV32IM 處理器上整合 BPU 與 2-Way LRU I-Cache，不僅通過嚴格的 CoreMark 完整驗證，更將處理器效能由 **1.38 CoreMark/MHz** 提升至 **2.45 CoreMark/MHz（1.77 倍加速）**。後續可進一步延伸之優化方向包含：

* **記憶體延遲敏感度測試**：調整 `Mem Latency`（如 5、10、20 cycles），量化比較有無 I-Cache 的效能差距。
* **BPU 進階升級**：加入 Return Address Stack（RAS）處理函式返回指令，或升級為 GShare 預測器，將準確率推升至 94% 以上。
* **乘除法器與 D-Cache 整合**：優化多週期 MUL/DIV 單元以減少計算停頓，並實作支援 MMIO Bypass 的 Data Cache（D-Cache）以完善完整記憶體階層。
