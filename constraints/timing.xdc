# 100 MHz system clock (10.0 ns period) for Zynq-7000 (xc7z007sclg400-1)
create_clock -period 10.000 -name sys_clk [get_ports clk]
