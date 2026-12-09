package require -exact qsys 16.1

load_system cnn_soc.qsys
set_instance_parameter_value onchip_memory2_0 initMemContent {1}
set_instance_parameter_value onchip_memory2_0 useNonDefaultInitFile {1}
set_instance_parameter_value onchip_memory2_0 initializationFileName {onchip_memory2_0.hex}
save_system cnn_soc.qsys
