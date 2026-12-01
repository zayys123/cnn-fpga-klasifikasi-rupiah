# CNN FPGA - Quartus ROM Board Test

## Target Hardware

- Board: Terasic DE10-Standard
- FPGA: Cyclone V SX SoC
- Device: 5CSXFC6D6F31C6
- Quartus: Prime Lite 25.1std

## Current Implementation

The current implementation is a board-level ROM verification interface.

Top-level module:
- cnn_rom_board_test_top

Module hierarchy:
- cnn_rom_board_test_top
- cnn_rom_test_top
- cnn_rom_bank
- sync_rom_mif

The ROM bank contains 14 initialized memories:

- Conv1 weights, bias and requantization parameters
- Conv2 weights, bias and requantization parameters
- Conv3 weights, bias and requantization parameters
- Fully connected weights and bias

This implementation verifies ROM access through the DE10-Standard switches, push buttons, LEDs and seven-segment displays.

It is not yet the complete end-to-end CNN inference architecture.

## Memory Initialization

ROM files are located in:

../weights/mif/

- 14 MIF files
- 5,143 memory words

Generate MIF files:

```powershell
python .\verilog\fpga\quartus\prepare_quartus_mif.py
```

Verify MIF contents:

```powershell
python .\verilog\fpga\quartus\verify_quartus_mif.py
```

Expected result:

```text
QUARTUS MIF VERIFICATION PASS
ALL 5143 WORDS EXACT MATCH
```

## Board Configuration

The Quartus project uses the DE10-Standard pin assignments.

| Configuration | Count |
|---|---:|
| Physical pin assignments | 67 |
| I/O standards | 67 |
| Output drive settings | 52 |
| Output slew settings | 52 |
| MIF files | 14 |

Output electrical configuration:
- Drive strength: 4 mA
- Slew rate: 0

Clock configuration:
- Input: CLOCK_50
- Pin: PIN_AF14
- Frequency: 50 MHz
- Period: 20 ns

## Quartus Project

Project files:

- cnn_fpga.qpf
- cnn_fpga.qsf
- cnn_fpga.sdc

Open cnn_fpga.qpf using Quartus Prime 25.1.

## Full Compilation

Run from repository root:

```powershell
$Q = 'D:\altera_lite\25.1std\quartus'

Push-Location .\verilog\fpga\quartus

& "$Q\bin64\quartus_sh.exe" --flow compile cnn_fpga

$compileResult = $LASTEXITCODE

Pop-Location

if ($compileResult -eq 0) {
    Write-Output "QUARTUS FULL COMPILATION PASS"
} else {
    Write-Output "QUARTUS FULL COMPILATION FAILED"
}
```

## Validation Status

- Device recognition: PASS
- ROM generation: PASS
- ROM verification: PASS
- RTL compilation: PASS
- Quartus Fitter: PASS
- Timing Analyzer: PASS
- Setup and hold constraints: PASS
- Full compilation: PASS
- SOF generation: PASS
- Physical FPGA programming: Pending
- Physical ROM verification: Pending
- End-to-end CNN inference: Pending

The latest full compilation completed with 0 errors and 1 warning.

The Timing Analyzer reported:
- CLOCK_50 internal setup analysis: PASS
- CLOCK_50 internal hold analysis: PASS
- 0 errors
- 0 warnings

## Known Limitations

1. The current top-level implements ROM access testing only.
2. Physical FPGA programming and board validation are pending.
3. Full CNN inference integration is not yet implemented.
4. The current timing constraints do not characterize external I/O timing.

## Repository Policy

Keep RTL source files, MIF files, Quartus project configuration and reproducible scripts under version control.

Do not commit Quartus temporary databases or generated compilation directories.
