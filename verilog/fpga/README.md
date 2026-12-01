# FPGA Implementation – CNN Klasifikasi Nominal Rupiah

Direktori ini berisi implementasi hardware CNN untuk klasifikasi nominal uang Rupiah menggunakan FPGA, termasuk RTL Verilog, testbench, bobot model, dan konfigurasi Quartus.

## Target Hardware

| Komponen | Spesifikasi |
|---|---|
| FPGA Board | Terasic DE10-Standard |
| FPGA Family | Cyclone V |
| FPGA Device | 5CSXFC6D6F31C6 |
| Clock | 50 MHz |
| Quartus | Prime Lite 25.1std |

## Directory Structure

```text
verilog/fpga/
├── platform_designer/
├── quartus/
├── rtl/
├── testbench/
├── weights/
└── README.md
```

### Directory Description

- `rtl/`: Modul hardware Verilog untuk CNN, ROM, convolution, pooling, GAP, dan fully connected.
- `testbench/`: Testbench, stimulus, dan script pengujian RTL.
- `weights/`: Bobot, bias, parameter kuantisasi, dan file inisialisasi memori.
- `quartus/`: Project Quartus, konfigurasi pin, timing constraints, dan script persiapan MIF.
- `platform_designer/`: File dan dokumentasi integrasi Platform Designer.

## Current FPGA Implementation

Implementasi Quartus saat ini menggunakan:

**Top-level entity:** `cnn_rom_board_test_top`

Modul yang digunakan dalam project Quartus:

- `cnn_rom_board_test_top`
- `cnn_rom_test_top`
- `cnn_rom_bank`
- `sync_rom_mif`

Board test menyediakan antarmuka untuk membaca isi ROM melalui switch, push button, LEDR, dan seven-segment display pada DE10-Standard.

### ROM Architecture

ROM bank terdiri dari 14 memori yang menyimpan parameter model:

| ROM Select | Memory |
|---|---|
| 0 | Conv1 Weights |
| 1 | Conv1 Bias |
| 2 | Conv1 Requant Multiplier |
| 3 | Conv1 Requant Shift |
| 4 | Conv2 Weights |
| 5 | Conv2 Bias |
| 6 | Conv2 Requant Multiplier |
| 7 | Conv2 Requant Shift |
| 8 | Conv3 Weights |
| 9 | Conv3 Bias |
| 10 | Conv3 Requant Multiplier |
| 11 | Conv3 Requant Shift |
| 12 | Fully Connected Weights |
| 13 | Fully Connected Bias |

Total memori:
- 14 MIF files.
- 5,143 memory words.

## ROM Initialization

File MIF berada di:

```text
weights/mif/
```

Generate MIF:

```powershell
python .\verilog\fpga\quartus\prepare_quartus_mif.py
```

Verifikasi MIF:

```powershell
python .\verilog\fpga\quartus\verify_quartus_mif.py
```

Hasil verifikasi yang diharapkan:

```text
QUARTUS MIF VERIFICATION PASS
ALL 5143 WORDS EXACT MATCH
```

## Quartus Compilation

Project Quartus berada di:

```text
quartus/cnn_fpga.qpf
```

Buka menggunakan Quartus Prime Lite 25.1.

Untuk melakukan kompilasi melalui PowerShell:

```powershell
$Q = 'D:\altera_lite\25.1std\quartus'

Push-Location .\verilog\fpga\quartus

& "$Q\bin64\quartus_sh.exe" --flow compile cnn_fpga

$result = $LASTEXITCODE

Pop-Location

if ($result -eq 0) {
    Write-Output "QUARTUS COMPILATION PASS"
} else {
    Write-Output "QUARTUS COMPILATION FAILED"
}
```

File programming hasil kompilasi:

```text
quartus/output_files/cnn_fpga.sof
```

File `.sof` digunakan untuk pemrograman FPGA melalui Quartus Programmer.

## Current Validation Status

Berdasarkan hasil pengujian terakhir:

| Pengujian | Status |
|---|---|
| Device Recognition | PASS |
| ROM Generation | PASS |
| ROM Verification | PASS |
| RTL Compilation | PASS |
| Quartus Fitter | PASS |
| Pin Assignment | PASS |
| I/O Electrical Configuration | PASS |
| Timing Analyzer | PASS |
| SOF Generation | PASS |
| Physical FPGA Testing | Pending |

Catatan:
- 67 pin telah memiliki physical pin assignment.
- 67 pin telah memiliki I/O standard.
- 52 output telah memiliki konfigurasi drive strength dan slew rate.
- Timing constraints masih perlu dievaluasi lebih lanjut untuk validasi hardware menyeluruh.

## Implementation Limitations

Implementasi saat ini masih berupa ROM board test interface.

Modul convolution, pooling, GAP, dan fully connected belum terintegrasi menjadi satu sistem CNN inference end-to-end pada top-level board.

Dengan demikian, keberhasilan kompilasi Quartus dan pembuatan file `.sof` belum membuktikan bahwa keseluruhan CNN sudah berjalan pada FPGA.

## Next Development Stages

1. Pemrograman dan pengujian ROM pada DE10-Standard.
2. Verifikasi pembacaan seluruh 14 ROM melalui antarmuka board.
3. Integrasi modul CNN inference secara bertahap.
4. Pengujian hasil inferensi terhadap golden reference.
5. Implementasi dan validasi CNN end-to-end pada FPGA.

## Repository Policy

File yang perlu dipertahankan dalam version control:

- RTL Verilog.
- Testbench.
- MIF files.
- Quartus project configuration.
- Timing constraints.
- Script generator dan verifikasi.

Jangan memasukkan direktori sementara Quartus seperti `db/` dan `incremental_db/` ke dalam repository.

File `.sof` tidak wajib dimasukkan ke setiap commit. Gunakan GitHub Release atau artifact terpisah apabila diperlukan.
