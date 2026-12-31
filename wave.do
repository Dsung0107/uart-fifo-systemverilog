add wave -divider "Write side"
add wave /uart_top_tb/wr_en
add wave -radix hex /uart_top_tb/wr_data
add wave -divider "Transmitter"
add wave /uart_top_tb/dut/tx_start
add wave /uart_top_tb/dut/u_tx/state
add wave /uart_top_tb/serial
add wave -divider "Receiver"
add wave /uart_top_tb/dut/u_rx/state
add wave /uart_top_tb/dut/rx_valid
add wave -radix hex /uart_top_tb/dut/rx_data
run 4 us
wave zoom range 0ns 1800ns