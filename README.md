# Rupiah-Vision: Panduan Implementasi CNN Berbasis FPGA untuk Klasifikasi Nominal Uang Rupiah

**Rupiah-Vision** adalah proyek akselerator kecerdasan buatan (*Convolutional Neural Network* / CNN) yang berjalan langsung di atas chip FPGA **Cyclone V** (**Terasic DE10-Standard**) untuk mengenali 7 nominal uang kertas Rupiah (`Rp 1.000`, `Rp 2.000`, `Rp 5.000`, `Rp 10.000`, `Rp 20.000`, `Rp 50.000`, dan `Rp 100.000`).

Sistem ini menggabungkan dua bagian utama di dalam satu chip FPGA (*System-on-Chip*):
1. **Prosesor Nios-V/m (RISC-V):** Bertugas sebagai otak pengatur yang memuat data gambar dan menampilkan hasil ke layar komputer.
2. **Akselerator CNN (`cnn_avalon_ip`):** Rangkaian perangkat keras khusus dalam bahasa Verilog (presisi **INT8**) yang menghitung lapisan konvolusi, *pooling*, dan klasifikasi secara cepat.

> **Catatan:** Seluruh catatan perkembangan proyek, hasil verifikasi simulasi, dan tabel performa *timing* didokumentasikan secara terpisah di [`progress/PROGRESS.md`](progress/PROGRESS.md).

---

## 1. Persiapan Perangkat Keras & Perangkat Lunak

Sebelum mencoba menjalankan proyek ini, pastikan perangkat berikut sudah terpasang di PC Windows:

### A. Perangkat Keras (*Hardware*)
- **Board FPGA:** Terasic DE10-Standard (Cyclone V SoC `5CSXFC6D6F31C6`).
- **Adaptor Daya:** Power supply 12V DC bawaan DE10-Standard.
- **Kabel Data:** Kabel Mini-USB (untuk koneksi **USB-Blaster II** dari port USB-Blaster board ke PC).

### B. Perangkat Lunak (*Software*)
1. **Intel / Altera Quartus Prime Lite Edition (v25.1std atau kompatibel):**
   - Digunakan untuk mensintesis kode Verilog, merakit sistem SoC di **Platform Designer (Qsys)**, dan mengunduh program ke board lewat **Quartus Programmer**.
   - Sudah termasuk **Nios V Command Shell** (berisi *compiler* C RISC-V `cmake`, `niosv-bsp`, `niosv-app`, dan `juart-terminal`).
2. **ModelSim - Intel FPGA Starter Edition (v10.5b):** *(Opsional, hanya jika ingin menjalankan simulasi RTL sebelum uji board)*.
3. **Git for Windows:** Untuk mengunduh (*clone*) repositori ini.
4. **Python 3 (PyTorch, NumPy):** *(Opsional, hanya jika ingin melatih ulang model atau menghasilkan ulang vektor uji di folder `algoritma/python/`)*.

### C. Rekomendasi Spesifikasi PC & Peringatan Kompilasi
> **Peringatan untuk Pengguna dengan Spesifikasi PC/CPU Rendah:**
> Proses kompilasi penuh sistem SoC Nios-V + CNN di Quartus Prime membutuhkan sumber daya komputasi yang cukup tinggi:
> - **Memori (RAM):** **Minimal 16 GB RAM** sangat disarankan. Pada tahap *Fitter* (*Place & Route*), Quartus membutuhkan *peak virtual memory* hingga **~8 GB** dengan total penggunaan RAM sistem mencapai **~12,4 GB**. Pada PC dengan RAM 8 GB, proses ini berisiko mengalami *hang*, *swapping* berat ke disk, atau gagal kompilasi (*Out of Memory*).
> - **Prosesor (CPU) & Penyimpanan:** Menggunakan **Intel Core i5-12500H (12-Core / 16-Thread)** dan **SSD NVMe**, kompilasi penuh memakan waktu **~8 menit**. Pada CPU 4-core generasi lama atau penyimpanan HDD, waktu kompilasi dapat memakan waktu **30–60+ menit** dan meningkatkan suhu CPU secara signifikan.
> - **Tips saat Kompilasi:** Tutup aplikasi berat (seperti *browser* dengan banyak tab) sebelum menjalankan `quartus_sh --flow compile cnn_soc`, pastikan ventilasi/pendingin laptop memadai, atau batasi penggunaan *thread* dengan menambahkan `set_global_assignment -name NUM_PARALLEL_PROCESSORS 4` di `cnn_soc.qsf` jika sistem terasa tidak responsif.

---

## 2. Struktur Folder Proyek

~~~text
cnn-fpga-klasifikasi-rupiah/
+-- algoritma/                  # Kode pelatihan model CNN (Python), kuantisasi INT8, & referensi C/MATLAB
+-- artifacts/                  # Golden vectors (14 gambar uji) & parameter bobot hasil kuantisasi
+-- dataset/                    # Metadata dan dokumentasi struktur dataset
+-- docs/                       # Dokumentasi teknis (arsitektur.md, metodologi.md, register_map.md)
+-- progress/                   # PROGRESS.md (log riwayat pengerjaan & hasil benchmark)
+-- verilog/fpga/
|   +-- rtl/                    # Kode sumber hardware Verilog (akselerator CNN & Avalon-MM IP)
|   +-- testbench/              # File simulasi untuk pengujian di ModelSim
|   +-- weights/mif/            # File memori bobot & bias CNN (.mif) yang ditanam ke FPGA
|   +-- quartus_cnn/            # Proyek Quartus untuk uji modul CNN berdiri sendiri (standalone)
|   +-- quartus_soc/            # Proyek utama Nios-V SoC + Akselerator CNN + Firmware C
|   +-- platform_designer/      # Panduan teknis perakitan sistem Qsys
+-- README.md                   # Halaman panduan utama ini
~~~

---

## 3. Langkah-Langkah Menjalankan Proyek (Dari Nol ke Board FPGA)

### Tahap 1 — Unduh (*Clone*) Repositori
Buka **Windows PowerShell** atau **Command Prompt**, lalu jalankan:

~~~powershell
git clone https://github.com/zayys123/cnn-fpga-klasifikasi-rupiah.git
cd cnn-fpga-klasifikasi-rupiah
~~~

> **Penting:** Pastikan folder repositori disimpan di jalur (*path*) yang **tidak mengandung spasi** (contoh: `D:\GitHub\cnn-fpga-klasifikasi-rupiah`), karena *toolchain* Quartus dan CMake sensitif terhadap spasi pada nama folder.

### Tahap 2 — (Opsional) Uji Simulasi di ModelSim
Jika belum memiliki board fisik dan ingin menguji kebenaran perhitungan perangkat keras:
1. Buka aplikasi **ModelSim - Intel FPGA Starter Edition**.
2. Arahkan direktori kerja (*File > Change Directory*) ke `verilog/fpga/testbench`.
3. Ketik perintah berikut pada kolom **Transcript** di bagian bawah ModelSim:
   ~~~tcl
   vlib work
   vlog ../rtl/*.v tb_cnn_avalon_ip.v
   vsim -gui -suppress 10000,3017,3722 -L altera_mf_ver work.tb_cnn_avalon_ip
   run -all
   ~~~
4. Simulasi dinyatakan berhasil jika pada transkrip muncul pesan **`AVALON CNN IP VERIFICATION PASS`** beserta output `STATUS=0x00000002 | CLASS=0 | CYCLES=1644131 | LED=0x100` *(untuk menguji 14 citra sekaligus, ganti `tb_cnn_avalon_ip` dengan `tb_cnn_inference_e2e`)*.
### Tahap 3 — Membangun Sistem SoC & Program C Nios-V
Tahap ini merakit prosesor Nios-V/m bersama akselerator CNN dan mengompilasi kode program C (`main.c`) ke dalam memori RAM internal FPGA (`onchip_memory2_0.hex`).

1. Buka **Nios V Command Shell** dari menu Start Windows (di dalam folder instalasi Intel FPGA / Quartus Prime 25.1std).
2. Masuk ke direktori `quartus_soc`:
   ~~~bash
   cd /d D:\GitHub\cnn-fpga-klasifikasi-rupiah\verilog\fpga\quartus_soc
   ~~~
3. Bangun sistem hardware Platform Designer (`cnn_soc.qsys`):
   ~~~bash
   set PATH=%QUARTUS_ROOTDIR%\sopc_builder\bin;%PATH%
qsys-script --script=build_soc.tcl
   qsys-generate cnn_soc.qsys --synthesis=VERILOG
   ~~~
4. Kompilasi kode C Nios-V menjadi file memori `.hex`:
   ~~~bash
   niosv-bsp -c -t=hal -s=cnn_soc.sopcinfo software/bsp/settings.bsp
   niosv-app -a=software/app -b=software/bsp -s=software/app/main.c
   cmake -S software/app -B software/app/build -G "Unix Makefiles"
   cmake --build software/app/build
   ~~~
5. Tanamkan file `onchip_memory2_0.hex` hasil kompilasi ke dalam RAM sistem Qsys:
   ~~~bash
   copy /Y software\app\build\onchip_memory2_0.hex onchip_memory2_0.hex
qsys-script --script=init_ram_hex.tcl
   qsys-generate cnn_soc.qsys --synthesis=VERILOG
   ~~~

### Tahap 4 — Kompilasi Desain FPGA (`.sof`) di Quartus Prime
Konfigurasi pin untuk board **Terasic DE10-Standard** sudah disiapkan di file `cnn_soc.qsf` (`clk_clk` pada `PIN_AF14`, tombol reset `KEY[0]` pada `PIN_AJ4`, dan 10 LED merah `LEDR[9:0]` pada `PIN_AA24`–`PIN_AC22`).

Jalankan perintah berikut untuk menghasilkan file konfigurasi FPGA (`cnn_soc.sof`):

~~~bash
quartus_sh --flow compile cnn_soc
~~~

Tunggu proses kompilasi selesai (~8–15 menit pada CPU 12-core, atau 30–60+ menit pada CPU spek rendah) hingga muncul file **`output_files/cnn_soc.sof`**.

### Tahap 5 — Memprogram Board DE10-Standard & Melihat Hasil
1. **Hubungkan Perangkat:**
   - Pasang adaptor 12V DC dan kabel Mini-USB dari port **USB-Blaster** di board DE10-Standard ke PC.
   - Tekan tombol daya merah (**POWER**) pada board hingga lampu indikator board menyala.
2. **Upload Bitstream (`.sof`) ke FPGA:**
   - Buka aplikasi **Quartus Prime**, lalu pilih menu **Tools > Programmer**.
   - Klik **Hardware Setup...**, pilih **DE-SoC [USB-1]** pada *Currently selected hardware*, lalu klik **Close**.
   - Klik **Auto Detect** di panel kiri, pilih perangkat **`5CSXFC6D6`**, lalu klik **OK / Yes**.
   - Klik dua kali tulisan `<none>` pada baris **`5CSXFC6D6`**, lalu pilih file `verilog/fpga/quartus_soc/output_files/cnn_soc.sof`.
   - Centang kotak **Program/Configure** pada baris `5CSXFC6D6`, lalu klik **Start** dan tunggu *Progress* mencapai **100% (Successful)**.
3. **Buka Terminal Serial JTAG UART:**
   - Di jendela **Nios V Command Shell**, jalankan perintah:
~~~bash
juart-terminal
~~~
4. **Jalankan Klasifikasi:**
   - Tekan tombol tekan **`KEY[0]`** di pojok kanan bawah board DE10-Standard untuk mereset prosesor Nios-V dan memulai proses klasifikasi citra uji.

---

## 4. Cara Membaca Hasil Pengujian

### A. Tampilan di Layar Komputer (`juart-terminal`)
Setelah tombol `KEY[0]` ditekan, terminal akan menampilkan ringkasan eksekusi secara otomatis:

~~~text
=== RupiahTinyCNN Nios-V SoC ===
Loading 3072 pixels into CNN accelerator...
Starting inference...
Done!
Status     : 0x00000002
Cycles     : 1644131
Prediction : class 0 (Rp 1.000)
Logits     : [ ... 7 nilai skor kelas ... ]
~~~

**Tabel Kode Kelas Nominal:**

| Kode Kelas (`class`) | Biner (`LEDR[2:0]`) | Nominal Rupiah |
| :---: | :---: | :--- |
| `0` | `000` | Rp 1.000 |
| `1` | `001` | Rp 2.000 |
| `2` | `010` | Rp 5.000 |
| `3` | `011` | Rp 10.000 |
| `4` | `100` | Rp 20.000 |
| `5` | `101` | Rp 50.000 |
| `6` | `110` | Rp 100.000 |

### B. Indikator Lampu LED Fisik (`LEDR[9:0]` pada Board)
Selain di layar komputer, status sistem dapat dipantau langsung melalui deretan 10 lampu LED merah di atas sakelar geser board DE10-Standard:

- **`LEDR[9]` (`busy`):** Menyala sesaat (~33 milidetik) ketika akselerator CNN sedang menghitung, lalu padam setelah selesai.
- **`LEDR[8]` (`done`):** Menyala permanen sebagai tanda proses klasifikasi telah selesai.
- **`LEDR[7]` (`error`):** **Harus tetap padam** (hanya menyala jika terjadi kesalahan internal).
- **`LEDR[2:0]` (`predicted_class`):** Menampilkan nomor kelas hasil klasifikasi dalam bentuk biner 3-bit sesuai tabel di atas.

---

## 5. Cara Menguji dengan Gambar Uang Baru

Pada versi V1, FPGA **tidak menerima file foto mentah (`.jpg`/`.png`) secara langsung**. Karena keterbatasan On-Chip RAM (128 KB) dan spesifikasi antarmuka perangkat keras, akselerator `cnn_avalon_ip` hanya memproses tepat **3.072 byte piksel mentah** berformat **RGB 32×32** (*preprocessing* V3 Full-Frame) yang ditanam di file header C `verilog/fpga/quartus_soc/software/app/test_image_000.h`.

Untuk menguji dengan gambar uang Rupiah lain, ikuti langkah berikut:

1. **Siapkan & Konversi Gambar:**
   - Ambil foto uang kertas (`.jpg`/`.png`) dengan posisi penuh (*full-frame*) dan pencahayaan cukup, atau gunakan sampel lain dari 14 *golden vectors* di folder `artifacts/`.
   - Ubah ukuran gambar menjadi **32×32 piksel RGB** sesuai *preprocessing* V3 Full-Frame pada skrip Python di `algoritma/python/`, lalu simpan 3.072 nilai pikselnya ke `verilog/fpga/quartus_soc/software/app/test_image_000.h` *(pertahankan nama array yang sama agar `main.c` tidak perlu diubah)*.
2. **Kompilasi Ulang Firmware C Nios-V:**
   Buka **Nios V Command Shell**, lalu jalankan:
   ~~~bat
   cd /d D:\GitHub\cnn-fpga-klasifikasi-rupiah\verilog\fpga\quartus_soc
   cmake --build software/app/build --target create-hex
   copy /Y software\app\build\onchip_memory2_0.hex onchip_memory2_0.hex
   ~~~
3. **Perbarui Isi Memori `.sof` Secara Cepat (Tanpa Full Compile):**
   Karena rangkaian perangkat keras tidak berubah (hanya data citra di RAM yang diganti), pembaruan `.sof` cukup dilakukan dalam hitungan detik:
   ~~~bat
   quartus_cdb cnn_soc -c cnn_soc --update_mif
   quartus_asm cnn_soc -c cnn_soc
   ~~~
   *(Catatan: Jika proyek belum pernah dikompilasi penuh di PC tersebut, jalankan `quartus_sh --flow compile cnn_soc` terlebih dahulu.)*
4. **Upload & Uji di Board:**
   Program ulang `output_files/cnn_soc.sof` melalui **Quartus Programmer**, buka `juart-terminal`, lalu tekan tombol **`KEY[0]`** untuk melihat hasil klasifikasi gambar baru tersebut.

---
## 6. Kendala Umum & Solusi (*Troubleshooting*)

| Kendala | Penyebab Umum | Solusi |
| :--- | :--- | :--- |
| **Board tidak muncul di *Hardware Setup*** | Driver USB-Blaster belum terpasang atau kabel tertancap di port USB yang salah | Pastikan kabel tertancap di port Mini-USB berlabel **USB-Blaster** (bukan UART-to-USB) dan cek *Device Manager* Windows. |
| **Tidak ada tulisan muncul di `juart-terminal`** | Program Nios-V sudah selesai berjalan sebelum terminal dibuka | Biarkan `juart-terminal` terbuka, lalu tekan tombol **`KEY[0]`** di board untuk mengulang eksekusi dari awal. |
| **Sistem tidak merespons setelah `Start` di Programmer** | Tombol reset `KEY[0]` aktif-rendah atau *bitstream* belum termuat ke chip FPGA (`5CSXFC6D6`) | Pastikan file `.sof` terpasang pada perangkat **`5CSXFC6D6`** (bukan `SOCVHPS`), lalu tekan **`KEY[0]`** satu kali. |

---

## 7. Dokumentasi Teknis Lanjutan & Batasan Sistem

- **Peta Register Avalon-MM (`0x0003_0060`):** [`docs/register_map.md`](docs/register_map.md)
- **Detail Teknis Perakitan Qsys:** [`verilog/fpga/platform_designer/README.md`](verilog/fpga/platform_designer/README.md)
- **Log Progres & Benchmark Performa:** [`progress/PROGRESS.md`](progress/PROGRESS.md)

**Batasan Sistem:** Rupiah-Vision dirancang untuk mengklasifikasikan nominal uang kertas Rupiah berdasarkan citra digital dan tidak ditujukan untuk mendeteksi keaslian uang atau uang palsu.
