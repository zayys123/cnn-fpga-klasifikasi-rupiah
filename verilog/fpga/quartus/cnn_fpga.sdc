
# =========================================================
# CNN FPGA - DE10 STANDARD TIMING CONSTRAINTS
# CLOCK_50 = 50 MHz
# =========================================================

create_clock -name CLOCK_50 -period 20.000 [get_ports {CLOCK_50}]

# Asynchronous external inputs:
# Synchronization is implemented in the RTL.

set_false_path -from [get_ports {SW[*] KEY[*]}]

# Human-visible LED and seven-segment outputs.
# No external synchronous capture clock is used.

set_false_path -to [get_ports {LEDR[*] HEX0[*] HEX1[*] HEX2[*] HEX3[*] HEX4[*] HEX5[*]}]
