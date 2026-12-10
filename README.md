# Implementasi CNN Berbasis FPGA untuk Klasifikasi Nominal Uang Kertas Rupiah

**Nama proyek:** Rupiah-Vision
**Target platform:** Terasic DE10-Standard (Cyclone V SoC FPGA)
**Metode:** Convolutional Neural Network (CNN)
**Hardware precision:** INT8
**Tanggal pembaruan:** 9 Desember 2026

---

## 1. Ringkasan Proyek

Rupiah-Vision merupakan proyek implementasi Convolutional Neural Network (CNN) untuk mengklasifikasikan nominal uang kertas Rupiah berdasarkan citra digital.

Model CNN dikembangkan dan dilatih menggunakan Python, kemudian dikonversi menggunakan Post-Training Quantization (PTQ) INT8 untuk diimplementasikan dalam Verilog HDL dan diintegrasikan ke dalam System-on-Chip (SoC) berbasis prosesor RISC-V Nios-V/m pada FPGA Cyclone V.

Fokus proyek adalah klasifikasi nominal uang kertas, bukan autentikasi keaslian uang.

## 2. Ruang Lingkup

Sistem mencakup tujuh kelas nominal: Rp1.000, Rp2.000, Rp5.000, Rp10.000, Rp20.000, Rp50.000, dan Rp100.000.

| Komponen | Konfigurasi |
|---|---|
| Model | RupiahTinyCNN |
| Input | RGB 32x32 (V3 Full-Frame) |
| Jumlah kelas | 7 |
| Checkpoint | Epoch 98 (5.047 parameter) |
| Quantization | PTQ INT8 |
| Hardware description | Verilog HDL |
| Soft-core SoC | Intel/Altera Nios-V/m (RISC-V) + Avalon-MM |
| FPGA / Board | Cyclone V SoC (`5CSXFC6D6F31C6`) / Terasic DE10-Standard |

## 3. Dataset dan Preprocessing

Dataset terdiri dari **1.142 citra** (Train: 799, Validation: 171, Test: 172) dengan preprocessing V3 full-frame 32x32 RGB. Audit dataset menemukan tujuh `physical_note_id` muncul di lintas split, sehingga hasil evaluasi akurasi masih bersifat eksploratif. Test split tidak digunakan pada PTQ maupun golden vectors.

## 4. Hasil CNN Baseline & Quantization INT8

| Metrik (171 citra validasi) | FP32 (Epoch 98) | INT8 (PTQ) |
|---|---:|---:|
| Validation Accuracy | 67,25% | 67,84% |
| Macro-F1 | 67,26% | 67,92% |

- Prediction agreement FP32 vs INT8: **97,08%** (737.448 MAC/image).
- **14 golden vectors** (2 sampel/kelas) dan parameter shift signed 8-bit diekspor untuk verifikasi bit-accurate RTL.

## 5. Implementasi Verilog, Optimasi Timing, dan Integrasi Nios-V SoC

Seluruh modul akselerator CNN (`conv1`, `maxpool1`, `conv2`, `maxpool2`, `conv3`, `gap`, `fc`, `cnn_inference_core`, `cnn_inference_top`) diimplementasikan dalam Verilog HDL dan dibungkus sebagai peripheral Avalon-MM Slave (`cnn_avalon_ip`, base address `0x0003_0060`) pada Platform Designer (`cnn_soc.qsys`).

### Verifikasi Fungsional (ModelSim)

- **End-to-End CNN (`tb_cnn_inference_e2e`):** **14/14 gambar PASS** (`0` logit mismatches dari 98 nilai INT32, `0` class mismatches, `1.644.131` siklus/gambar).
- **Avalon-MM Custom IP (`tb_cnn_avalon_ip`):** **PASS** (transfer 3.072 piksel via `IOWR`, eksekusi inferensi, pembacaan kelas/logit via `IORD`, conduit `ledout = 0x100`).
- **Nios-V SoC Integration (`cnn_soc_tb`):** Firmware C Nios-V berhasil boot dari `onchip_memory2_0.hex`, mencetak log via JTAG UART, dan menjalankan inferensi pada `cnn_avalon_ip_0`.

### Hasil Implementasi & Timing Closure Quartus (`5CSXFC6D6F31C6`)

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

## 6. Status Jadwal

| Tanggal | Target pekerjaan | Status |
|---|---|---|
| 25 November 2026 | Baseline CNN, PTQ INT8, dan golden vectors | Selesai |
| 2 Desember 2026 | RTL terverifikasi dicoba pada Quartus | Selesai |
| 9 Desember 2026 | Optimasi timing 100 MHz, integrasi Nios-V SoC, dan kompilasi `.sof` DE10-Standard | Selesai (siap uji board) |

## 7. Struktur Repository

~~~text
cnn-fpga-klasifikasi-rupiah/
+-- dataset/                    # Metadata dan dokumentasi dataset
+-- algoritma/                  # Implementasi Python, C, dan MATLAB
+-- verilog/fpga/
|   +-- rtl/                    # Modul CNN INT8 & wrapper Avalon-MM (cnn_avalon_ip.v)
|   +-- testbench/              # Testbench unit, E2E 14 gambar, dan Avalon-MM IP
|   +-- weights/                # Parameter bobot, bias, multiplier & shift (.mif)
|   +-- quartus/                # Proyek uji ROM pada DE10-Standard
|   +-- quartus_cnn/            # Proyek synthesis, timing closure 100 MHz & seed sweep
|   +-- quartus_soc/            # Proyek SoC Nios-V/m + CNN Accelerator + firmware C
|   +-- platform_designer/      # Dokumentasi sistem Qsys / Avalon-MM
+-- docs/                       # arsitektur.md, metodologi.md, register_map.md
+-- output/                     # Laporan dan publikasi
+-- progress/                   # PROGRESS.md
+-- README.md
~~~

## 8. Batasan Sistem

Rupiah-Vision dikembangkan untuk klasifikasi nominal uang kertas berdasarkan citra, bukan untuk menentukan keaslian uang atau mendeteksi uang palsu.
