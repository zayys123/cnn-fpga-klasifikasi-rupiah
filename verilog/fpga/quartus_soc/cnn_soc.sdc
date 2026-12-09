create_clock -name clk_clk -period 20.000 [get_ports {clk_clk}]
derive_pll_clocks
derive_clock_uncertainty

set_false_path -from [get_ports {reset_reset_n}]
set_false_path -to [get_ports {ledout_ledout[*]}]
