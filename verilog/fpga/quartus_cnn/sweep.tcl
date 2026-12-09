load_package flow

project_open cnn_inference
set_global_assignment -name OPTIMIZATION_MODE "HIGH PERFORMANCE EFFORT"
set_global_assignment -name PHYSICAL_SYNTHESIS_REGISTER_RETIMING ON
set_global_assignment -name PHYSICAL_SYNTHESIS_COMBO_LOGIC ON
set_global_assignment -name PHYSICAL_SYNTHESIS_REGISTER_DUPLICATION ON

foreach seed {1 2 3} {
    puts "=== SWEEP SEED $seed ==="
    set_global_assignment -name SEED $seed
    export_assignments
    execute_flow -compile
    file copy -force output_files/cnn_inference.sta.summary output_files/sta_seed${seed}.summary
    file copy -force output_files/cnn_inference.fit.summary output_files/fit_seed${seed}.summary
    file copy -force output_files/cnn_inference.sta.rpt     output_files/sta_seed${seed}.rpt
}

project_close
