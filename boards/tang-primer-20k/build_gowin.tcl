# build_gowin.tcl : Gowin EDA CLI build for Tang Primer 20K (GW2A-LV18PG256C8/I7)
# Usage (from 02.usb_hid_host2/): gw_sh boards/tang-primer-20k/build_gowin.tcl
set_device GW2A-LV18PG256C8/I7 -device_version C
set_option -synthesis_tool gowinsynthesis
set_option -top_module usb_hid_host_primer20k
set_option -output_base_name tang_primer_20k
set_option -verilog_std sysv2017
set_option -use_mspi_as_gpio 1
set_option -use_sspi_as_gpio 1
set_option -use_ready_as_gpio 1
set_option -use_done_as_gpio 1
set_option -use_i2c_as_gpio 1
set_option -use_cpu_as_gpio 1

set_option -include_path {rtl;third_party/serv/rtl;boards/tang-primer-20k}

add_file -type verilog "boards/tang-primer-20k/defines.v"
add_file -type verilog "third_party/serv/rtl/serv_aligner.v"
add_file -type verilog "third_party/serv/rtl/serv_alu.v"
add_file -type verilog "third_party/serv/rtl/serv_bufreg.v"
add_file -type verilog "third_party/serv/rtl/serv_bufreg2.v"
add_file -type verilog "third_party/serv/rtl/serv_compdec.v"
add_file -type verilog "third_party/serv/rtl/serv_csr.v"
add_file -type verilog "third_party/serv/rtl/serv_ctrl.v"
add_file -type verilog "third_party/serv/rtl/serv_debug.v"
add_file -type verilog "third_party/serv/rtl/serv_decode.v"
add_file -type verilog "third_party/serv/rtl/serv_immdec.v"
add_file -type verilog "third_party/serv/rtl/serv_mem_if.v"
add_file -type verilog "third_party/serv/rtl/serv_rf_if.v"
add_file -type verilog "third_party/serv/rtl/serv_rf_ram.v"
add_file -type verilog "third_party/serv/rtl/serv_rf_ram_if.v"
add_file -type verilog "third_party/serv/rtl/serv_state.v"
add_file -type verilog "third_party/serv/rtl/serv_top.v"
add_file -type verilog "third_party/serv/rtl/serv_rf_top.v"

add_file -type verilog "rtl/serv_8bit_bram.v"
add_file -type verilog "rtl/usb_sie_phy.v"
add_file -type verilog "rtl/host_out_regs.v"
add_file -type verilog "rtl/uart_tx_mini.v"
add_file -type verilog "rtl/usb_hid_host_min.v"
add_file -type verilog "rtl/usb_hid_host.v"

add_file -type verilog "boards/tang-primer-20k/usb3317.v"
add_file -type verilog "boards/tang-primer-20k/top.v"
add_file -type cst     "boards/tang-primer-20k/primer20k.cst"
add_file -type sdc     "boards/tang-primer-20k/primer20k.sdc"

run all
