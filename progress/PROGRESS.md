# Progress Pengembangan — Rupiah-Vision

**Terakhir diperbarui:** 10 Desember 2026

## Ringkasan Status

| Tanggal | Milestone | Status |
|---|---|---|
| 25 November 2026 | Baseline CNN 32x32 (Epoch 98), PTQ INT8, dan 14 Golden Vectors | Selesai |
| 2 Desember 2026 | Implementasi RTL Verilog semua layer CNN dan verifikasi ModelSim | Selesai |
| 9 Desember 2026 | Timing closure 100 MHz (CNN), integrasi Nios-V/m SoC, dan bitstream `.sof` | Selesai |
| Berikutnya | Pengujian fisik bitstream `cnn_soc.sof` di board Terasic DE10-Standard | Menunggu uji board |

---

## 1. Baseline Model & Quantization INT8

- **Model:** `RupiahTinyCNN` (input RGB 32x32, 7 kelas nominal, 5.047 parameter, 737.448 MAC/image).
- **Dataset:** 1.142 citra (Train: 799, Val: 171, Test: 172).
- **Evaluasi Validasi (171 citra):**
  - FP32 (Epoch 98): Accuracy **67,25%**, Macro-F1 **67,26%**.
  - INT8 (PTQ): Accuracy **67,84%**, Macro-F1 **67,92%** (agreement **97,08%**).
- **Golden Vectors:** 14 sampel validasi (2 per kelas) beserta bobot, bias, multiplier, dan shift `.mif` telah diekspor.

## 2. Verifikasi Fungsional RTL (ModelSim)

- **End-to-End CNN (`tb_cnn_inference_e2e`):** **14/14 gambar PASS** (`0` logit mismatches dari 98 nilai INT32, `0` class mismatches, `1.644.131` siklus/gambar).
- **Avalon-MM Custom IP (`tb_cnn_avalon_ip`):** **PASS** (transfer 3.072 piksel via `IOWR`, eksekusi inferensi, pembacaan kelas/logit via `IORD`, conduit `ledout = 0x100`).
- **Nios-V SoC (`cnn_soc_tb`):** Firmware C (`main.c`) berhasil boot dari `onchip_memory2_0.hex`, mencetak log via JTAG UART, mengirim 3.072 piksel ke `cnn_avalon_ip_0` (`0x0003_0060`), dan menjalankan inferensi tanpa error.

## 3. Hasil Implementasi & Timing Closure Quartus (`5CSXFC6D6F31C6`)

| Metrik | CNN Standalone Baseline | CNN Standalone Final (Seed 3) | Full Nios-V SoC (`cnn_soc`) |
|---|---|---|---|
| **ALM** | 1.633 / 41.910 (4%) | **1.391 / 41.910 (3%)** | **3.595 / 41.910 (9%)** |
| **Total Registers** | 1.084 | **1.822** | **4.665** |
| **M10K RAM Blocks** | 30 / 553 (5%) | **30 / 553 (5%)** | **163 / 553 (29%)** |
| **DSP Blocks** | 20 / 112 (18%) | **14 / 112 (13%)** | **14 / 112 (13%)** |
| **Target Clock SDC** | 50 MHz (20 ns) | **100 MHz (10 ns)** | **50 MHz (20 ns)** |
| **Setup Slack (Slow 85C)** | +2,762 ns | **+1,210 ns (PASS)** | **+8,009 ns (PASS)** |
| **Hold Slack (Fast 0C)** | +0,168 ns | **+0,160 ns (PASS)** | **+0,097 ns (PASS)** |
| **Fmax (Slow 85C / 0C)** | 58,01 MHz / - | **113,77 MHz / 112,25 MHz** | ~83,4 MHz (target 50 MHz) |
| **Latensi Inferensi** | 31,77 ms @ 50 MHz | **16,44 ms @ 100 MHz (60,8 fps)** | **32,88 ms @ 50 MHz (30,4 fps)** |

Optimasi yang diterapkan: pipelining *requantization* (`requant_relu_uint8_pipe.v`), penghapusan pembagi kombinasional `lpm_divide`, pipelining perkalian pada `fc_engine.v`, *Physical Synthesis Register Retiming*, dan *seed sweep* (Seed 1-3).

## 4. Langkah Berikutnya

1. Program bitstream `verilog/fpga/quartus_soc/output_files/cnn_soc.sof` ke board Terasic DE10-Standard menggunakan Quartus Programmer.
2. Verifikasi output klasifikasi pada `juart-terminal` dan indikator `LEDR[9:0]`.
