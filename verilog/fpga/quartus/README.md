
# CNN FPGA - DE10-Standard ROM Board Test

## Target Hardware

| Component | Specification |
|---|---|
| Board | Terasic DE10-Standard |
| FPGA Family | Cyclone V |
| FPGA Device | 5CSXFC6D6F31C6 |
| Clock | 50 MHz |
| Quartus | Prime Lite 25.1std |

## Current Implementation

The current Quartus project implements a ROM board verification interface.

Top-level entity:

- `cnn_rom_board_test_top`

Supporting modules:

- `cnn_rom_test_top`
- `cnn_rom_bank`
- `sync_rom_mif`

The board test interface uses:

- 10 slide switches (SW)
- 4 push buttons (KEY)
- 10 red LEDs (LEDR)
- 6 seven-segment displays (HEX0-HEX5)

### Switch and Button Controls

| Input | Function |
|---|---|
| SW[9:6] | Select ROM |
| SW[5:0] | Select ROM address |
| KEY0 | Increment address page |
| KEY1 | Decrement address page |
| KEY2 | Reset address page and display mode |
| KEY3 | Toggle address/data display |

The address page extends the ROM address range beyond the six lower switch bits.

## ROM Architecture

The ROM bank contains 14 initialized memories.

| Select | Memory |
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
| 12 | FC Weights |
| 13 | FC Bias |

Total:
- 14 MIF files
- 5,143 memory words

## Memory Initialization

MIF files are located in:

```text
../weights/mif/
```

Generate MIF files from the repository root:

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

## Quartus Project

Project files:

- `cnn_fpga.qpf`
- `cnn_fpga.qsf`
- `cnn_fpga.sdc`

Top-level entity:

```text
cnn_rom_board_test_top
```

Open `cnn_fpga.qpf` using Quartus Prime Lite 25.1.

## Pin Assignment

The current project contains:

- 67 physical pin assignments
- 67 I/O standard assignments
- 52 output drive-strength assignments
- 52 output slew-rate assignments

No duplicate physical pin assignments were detected.

The physical pin mapping targets the Terasic DE10-Standard board.

## Full Compilation

Run from the repository root:

```powershell
$Q = 'D:\altera_lite\25.1std\quartus'

Push-Location .\verilog\fpga\quartus

& "$Q\bin64\quartus_sh.exe" --flow compile cnn_fpga

$result = $LASTEXITCODE

Pop-Location

if ($result -eq 0) {
    Write-Output "QUARTUS FULL COMPILATION PASS"
} else {
    Write-Output "QUARTUS FULL COMPILATION FAILED"
}
```

## Programming File

The generated FPGA programming file is:

```text
output_files/cnn_fpga.sof
```

Program the FPGA using:

1. Connect the DE10-Standard board.
2. Open Quartus Programmer.
3. Select the appropriate USB-Blaster hardware.
4. Add `cnn_fpga.sof`.
5. Select the FPGA device.
6. Start programming.

Physical board testing must be performed separately.

## Current Validation Status

| Validation | Status |
|---|---|
| Device Recognition | PASS |
| ROM Generation | PASS |
| ROM Verification | PASS |
| RTL Compilation | PASS |
| Quartus Fitter | PASS |
| Pin Assignment Count | PASS |
| Duplicate Pin Check | PASS |
| I/O Standard Assignment | PASS |
| Output Electrical Configuration | PASS |
| Timing Analyzer | PASS* |
| SOF Generation | PASS |
| Physical FPGA Testing | PENDING |
| Full CNN Inference | PENDING |

*Timing analysis has positive reported slack for the analyzed clock paths. Complete external I/O timing validation remains necessary.

## Implementation Limitations

The current implementation is a ROM board test interface.

It verifies access to the initialized model parameters through physical board inputs and outputs.

It is not yet a complete CNN inference implementation.

The convolution, pooling, GAP, and fully connected engines have not yet been integrated into a single end-to-end FPGA inference system.

Successful Quartus compilation and SOF generation do not establish that the complete CNN inference architecture is operational.

## Next Development Stages

1. Program the DE10-Standard FPGA.
2. Verify ROM selection and address control.
3. Verify ROM data against the original MIF files.
4. Integrate CNN processing modules.
5. Validate intermediate outputs against golden reference data.
6. Implement and validate end-to-end CNN inference.

## Repository Policy

Keep the following files under version control:

- Verilog RTL source files
- Testbenches
- MIF initialization files
- Quartus project files
- Pin assignments and timing constraints
- Reproducible generation and verification scripts

Do not commit temporary Quartus directories:

- `db/`
- `incremental_db/`

The generated `.sof` file does not need to be committed with every source change. It can be distributed through GitHub Releases when necessary.
