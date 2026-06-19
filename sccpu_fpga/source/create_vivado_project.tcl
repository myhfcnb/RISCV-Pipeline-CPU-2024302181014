# Create a Vivado project for the RISC-V SCCPU FPGA demo.
#
# Usage from Vivado Tcl Console:
#   cd {C:/Users/lenovo/Desktop/sccpu-fpga/sccpu-fpga/sccpu_fpga/source}
#   source create_vivado_project.tcl

set script_dir [file normalize [file dirname [info script]]]
set project_name "rvsccpu_fpga"
set project_dir [file normalize [file join $script_dir ".." "vivado_project"]]
set part_name "xc7a100tcsg324-1"

create_project $project_name $project_dir -part $part_name -force

set_property target_language Verilog [current_project]
set_property simulator_language Verilog [current_project]

set board_parts [get_board_parts -quiet *nexys4_ddr*]
if {[llength $board_parts] > 0} {
    set_property board_part [lindex $board_parts 0] [current_project]
}

set design_sources [list \
    [file join $script_dir "ctrl_encode_def.v"] \
    [file join $script_dir "alu.v"] \
    [file join $script_dir "ctrl.v"] \
    [file join $script_dir "EXT.v"] \
    [file join $script_dir "RF.v"] \
    [file join $script_dir "NPC.v"] \
    [file join $script_dir "PC.v"] \
    [file join $script_dir "SCCPU.v"] \
    [file join $script_dir "imem.v"] \
    [file join $script_dir "FPGATop" "dm.v"] \
    [file join $script_dir "FPGATop" "MIO_BUS.v"] \
    [file join $script_dir "FPGATop" "clk_div.v"] \
    [file join $script_dir "FPGATop" "Multi_CH32.v"] \
    [file join $script_dir "FPGATop" "seg7x16.v"] \
    [file join $script_dir "FPGATop" "RVSCCPU_Top.v"] \
]

import_files -fileset sources_1 -norecurse -force $design_sources
import_files -fileset constrs_1 -norecurse -force [file join $script_dir "constraints" "Nexys4DDR_CPU.xdc"]

set imem_data [file join $script_dir "Test_30_Instr.dat"]
add_files -fileset sources_1 -norecurse $imem_data
set_property USED_IN {synthesis simulation implementation} [get_files $imem_data]

import_files -fileset sim_1 -norecurse -force [file join $script_dir "tb_rvsccpu.v"]

set_property top RVSCCPUSOC_Top [get_filesets sources_1]
set_property top tb_rvsccpu [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Vivado project created at: $project_dir/$project_name.xpr"
puts "Top module: RVSCCPUSOC_Top"
puts "Target part: $part_name"
