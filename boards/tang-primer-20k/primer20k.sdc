create_clock -name sys_clk -period 37.037 [get_ports {sys_clk}]
create_clock -name ulpi_clk -period 16.667 [get_ports {ulpi_clk}]
create_generated_clock -name clk_48m -source [get_ports {sys_clk}] -master_clock sys_clk -multiply_by 16 -divide_by 9 [get_nets {clk_48m}]
set_clock_groups -asynchronous -group [get_clocks {clk_48m}]
