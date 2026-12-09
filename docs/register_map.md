# Register Map ? `cnn_avalon_ip`

Base Address default pada SoC Nios-V (`cnn_soc.qsys`): **`0x0003_0060`** (`CNN_AVALON_IP_0_BASE`), lebar bus Avalon-MM Slave 32-bit (`address[2:0]`, *read latency* = 1 siklus).

| Word Offset | Byte Offset | Nama | Akses | Deskripsi Bit |
| :---: | :---: | :--- | :---: | :--- |
| `0` | `0x00` | `CTRL` | W | `[0]`: tulis `1` untuk memulai inferensi (`start` pulsa 1 siklus saat `!busy`, otomatis mereset `done_latch`) |
| `1` | `0x04` | `STATUS` | R | `[0]=busy`, `[1]=done_latch`, `[2]=error`, `[3]=saturated`, `[6:4]=predicted_class` |
| `2` | `0x08` | `IMG_ADDR` | R/W | `[11:0]`: alamat piksel input RAM (`0..3071`) |
| `3` | `0x0C` | `IMG_DATA` | W | `[7:0]`: tulis 1 byte piksel ke `IMG_ADDR`, otomatis increment `IMG_ADDR + 1` |
| `4` | `0x10` | `CYCLE_COUNT` | R | `[31:0]`: jumlah siklus clock inferensi CNN (`1.644.131` siklus) |
| `5` | `0x14` | `PRED_CLASS` | R | `[2:0]`: indeks kelas prediksi (`0..6`) |
| `6` | `0x18` | `LOGIT_ADDR` | R/W | `[2:0]`: pilih indeks kelas logit (`0..6`) sebelum membaca `LOGIT_DATA` |
| `7` | `0x1C` | `LOGIT_DATA` | R | `[31:0]`: nilai logit `INT32` signed untuk kelas pada `LOGIT_ADDR` |

## Pemetaan Conduit LED (`ledout[9:0]`)
- `ledout[9]`: `busy`
- `ledout[8]`: `done_latch`
- `ledout[7]`: `error`
- `ledout[6:3]`: `4'b0000`
- `ledout[2:0]`: `predicted_class[2:0]`
