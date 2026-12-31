if (!(Test-Path work)) { vlib work }
vlog -sv rtl/fifo.sv rtl/uart_tx.sv rtl/uart_rx.sv rtl/uart_top.sv tb/fifo_tb.sv tb/uart_tx_tb.sv tb/uart_rx_tb.sv tb/uart_top_tb.sv
foreach ($tb in "fifo_tb","uart_tx_tb","uart_rx_tb","uart_top_tb") {
  $tb
  vsim -c $tb -do "run -all; quit -f" | Select-String "Error|Fatal|done|checked"
}