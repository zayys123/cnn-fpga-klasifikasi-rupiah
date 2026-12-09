# Platform Designer & Nios-V SoC (`quartus_soc`)

Sistem SoC berada pada `verilog/fpga/quartus_soc/` dengan top-level `cnn_soc.qsys`.

## Komponen SoC
- `clk_0`: Clock source 50 MHz (`PIN_AF14`) & reset aktif-rendah (`PIN_AJ4` / `KEY[0]`).
- `intel_niosv_m_0`: Prosesor RISC-V Nios-V/m (`resetSlave = onchip_memory2_0.s1`, offset `0x0000_0000`).
- `onchip_memory2_0`: On-Chip RAM 128 KB (`0x0000_0000 .. 0x0001_FFFF`), diinisialisasi dari `onchip_memory2_0.hex`.
- `jtag_uart_0`: JTAG UART (`0x0003_0040`, IRQ 0) untuk `printf` ke `juart-terminal`.
- `cnn_avalon_ip_0`: Custom IP akselerator CNN Rupiah (`0x0003_0060`) dengan conduit `ledout[9:0]` ke `LEDR[9:0]` DE10-Standard.

## Reproduksi Build
1. Generate sistem Qsys: `qsys-script --script=build_soc.tcl` lalu `qsys-generate cnn_soc.qsys --synthesis=VERILOG`.
2. Build software C (`software/app/main.c`): `niosv-bsp` + `niosv-app` + `cmake --build` untuk menghasilkan `onchip_memory2_0.hex`.
3. Muat `.hex` ke RAM: `qsys-script --script=init_ram_hex.tcl` dan `qsys-generate cnn_soc.qsys --synthesis=VERILOG`.
4. Compile bitstream DE10-Standard: `quartus_sh --flow compile cnn_soc`.
