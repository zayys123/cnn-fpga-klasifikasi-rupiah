# Rupiah-Vision: Implementasi CNN Berbasis FPGA untuk Klasifikasi Nominal Uang Kertas Rupiah

**Target platform:** Terasic DE10-Standard (Cyclone V SoC FPGA `5CSXFC6D6F31C6`)
**Arsitektur:** `RupiahTinyCNN` (INT8 PTQ) + Intel/Altera Nios-V/m SoC (Avalon-MM)
**Catatan Progres:** Lihat [`progress/PROGRESS.md`](progress/PROGRESS.md)

---

## 1. Gambaran Umum

Rupiah-Vision adalah sistem klasifikasi 7 nominal uang kertas Rupiah (Rp1.000, Rp2.000, Rp5.000, Rp10.000, Rp20.000, Rp50.000, Rp100.000) berbasis Convolutional Neural Network (CNN) yang diimplementasikan pada perangkat keras FPGA.

Model dilatih menggunakan Python, dikuantisasi ke presisi **INT8** menggunakan Post-Training Quantization (PTQ), diterjemahkan ke dalam **Verilog HDL**, lalu dibungkus sebagai custom peripheral Avalon-MM (`cnn_avalon_ip`) yang dikendalikan oleh prosesor RISC-V **Nios-V/m**.

## 2. Spesifikasi Sistem

| Komponen | Spesifikasi |
|---|---|
| Model & Input | `RupiahTinyCNN`, citra RGB 32x32 (V3 Full-Frame), 5.047 parameter |
| Presisi Hardware | INT8 (bobot & aktivasi), akumulator & logit INT32 |
| Akselerator CNN | Verilog HDL (`conv1`, `maxpool1`, `conv2`, `maxpool2`, `conv3`, `gap`, `fc`) |
| Antarmuka SoC | Avalon-MM Slave 32-bit (`0x0003_0060`), Conduit `ledout[9:0]` |
| Soft-Core Processor | Nios-V/m + On-Chip RAM 128 KB + JTAG UART |
| Board Target | Terasic DE10-Standard (`clk_clk`: `PIN_AF14`, `reset`: `PIN_AJ4`, `LEDR[9:0]`: `PIN_AA24`-`PIN_AC22`) |

## 3. Struktur Repository

~~~text
cnn-fpga-klasifikasi-rupiah/
+-- algoritma/                  # Training Python, PTQ INT8, referensi C & MATLAB
+-- artifacts/                  # Golden vectors & hasil audit kuantisasi
+-- dataset/                    # Metadata dan dokumentasi dataset
+-- docs/                       # arsitektur.md, metodologi.md, register_map.md
+-- output/                     # Laporan dan publikasi
+-- progress/                   # PROGRESS.md (log progres & hasil benchmark)
+-- verilog/fpga/
|   +-- rtl/                    # Modul CNN INT8 & wrapper Avalon-MM (cnn_avalon_ip.v)
|   +-- testbench/              # Testbench unit, E2E 14 gambar, dan Avalon-MM IP
|   +-- weights/mif/            # File memori bobot, bias, multiplier & shift (.mif)
|   +-- quartus/                # Proyek uji ROM pada DE10-Standard
|   +-- quartus_cnn/            # Proyek synthesis & timing closure CNN standalone
|   +-- quartus_soc/            # Proyek SoC Nios-V/m + CNN + firmware C
|   +-- platform_designer/      # Panduan build Platform Designer / Qsys
+-- README.md
~~~

## 4. Panduan Reproduksi & Dokumentasi Teknis

- **Register Map & Conduit LED:** [`docs/register_map.md`](docs/register_map.md)
- **Panduan Build Nios-V SoC & Quartus:** [`verilog/fpga/platform_designer/README.md`](verilog/fpga/platform_designer/README.md)
- **Log Progres & Hasil Pengujian:** [`progress/PROGRESS.md`](progress/PROGRESS.md)

### Alur Build Singkat (Nios-V SoC)
1. Masuk ke `verilog/fpga/quartus_soc/` dan generate sistem Qsys (`build_soc.tcl`).
2. Compile firmware `software/app/main.c` menggunakan `niosv-bsp`, `niosv-app`, dan `cmake` untuk menghasilkan `onchip_memory2_0.hex`.
3. Muat `.hex` ke `onchip_memory2_0` (`init_ram_hex.tcl`) lalu compile proyek Quartus (`quartus_sh --flow compile cnn_soc`).
4. Program `output_files/cnn_soc.sof` ke DE10-Standard via Quartus Programmer dan pantau output melalui `juart-terminal`.

## 5. Batasan Sistem

Proyek ini difokuskan pada klasifikasi nominal uang kertas berdasarkan citra digital dan tidak dirancang untuk mendeteksi keaslian atau uang palsu.
