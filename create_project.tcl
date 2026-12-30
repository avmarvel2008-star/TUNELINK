# Creates the Vivado project from the files in this folder
set dir [file normalize [file dirname [info script]]]
create_project tunelink2 $dir/vivado -part xc7a12ticsg325-1L
add_files [glob $dir/src/*.v]
add_files -fileset sim_1 [concat [glob $dir/sim/*.v] [glob $dir/sim/*.vh]]
add_files -fileset constrs_1 $dir/constraints/timing.xdc
set_property file_type {Verilog Header} [get_files send.vh]
set_property top tunelink2_top [current_fileset]
set_property top tb_check [get_filesets sim_1]
update_compile_order -fileset sim_1
