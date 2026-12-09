project_open cnn_inference
create_timing_netlist
read_sdc
update_timing_netlist
report_clock_fmax_summary -file "output_files/fmax.rpt"
report_timing -setup -npaths 10 -detail full_path -file "output_files/crit_setup_10.rpt"
report_timing -hold -npaths 5 -detail full_path -file "output_files/crit_hold_5.rpt"
delete_timing_netlist
project_close
