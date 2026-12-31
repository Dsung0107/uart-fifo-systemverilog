# UART with TX/RX FIFOs in SystemVerilog

An 8N1 UART transmitter and receiver, each buffered by a parameterized synchronous FIFO, with self-checking testbenches and assertions. Verified in simulation with Questa.

## Block diagram

```mermaid
flowchart LR
  wr["wr_en, wr_data"] --> txf["TX FIFO"]
  txf --> utx["uart_tx"]
  utx --> txpin(["tx"])
  rxpin(["rx"]) --> urx["uart_rx"]
  urx --> rxf["RX FIFO"]
  rxf --> rd["rd_data, rx_empty"]
  txpin -. "loopback (testbench only)" .-> rxpin
```

## Design

| File | What it does |
|---|---|
| `rtl/fifo.sv` | Synchronous FIFO with parameterized width and depth (depth must be a power of 2). Pointers carry one extra bit to tell full from empty. Show-ahead read: the oldest item is always on `rd_data`. |
| `rtl/uart_tx.sv` | Transmitter state machine: IDLE, START, DATA, STOP. |
| `rtl/uart_rx.sv` | Receiver with a two-flip-flop synchronizer and mid-bit sampling. Flags bad stop bits, then waits in RECOVER for the line to return high. |
| `rtl/uart_top.sv` | Connects the FIFOs to the transmitter and receiver. |

The clock frequency and baud rate are parameters (`CLK_HZ`, `BAUD`). The defaults are 50 MHz and 115,200 baud. The testbenches use 16 clocks per bit to keep simulations short.

## Verification

| Testbench | What it checks | Random stimulus |
|---|---|---|
| `fifo_tb` | Fill, overfill, drain, and random reads and writes against a queue model | 10,000 cycles, 4,840 reads checked |
| `uart_tx_tb` | Every bit of each frame, sampled mid-bit | 200 bytes |
| `uart_rx_tb` | Received data, lost or extra bytes, bad stop bits | 200 bytes |
| `uart_top_tb` | Full loopback, including filling the RX FIFO while reads are paused | 1,016 bytes |

Five SystemVerilog assertions check FIFO flags and pointers, the idle level of `tx`, and the length of the `valid` pulse.

### Bugs found

1. **False byte after a framing error.** If the line stayed low after a bad stop bit, the receiver treated it as a new start bit and reported a byte that was never sent. The risk was spotted in review and confirmed with a directed test. Fixed by adding the RECOVER state.
2. **The first fix had no effect.** A later `state <= IDLE` overrode `state <= RECOVER` in the same block. Caught by rerunning the testbench.

### Planted bugs

To check that the testbenches can fail, I added three bugs on purpose. All three were caught:

- Removed the `!full` check on FIFO writes
- Broke the start-bit timer in the transmitter, which made it hang
- Removed the `!empty` check on FIFO reads

## Waveform

Loopback of the first two bytes, `A4` and `C6`. Data is sent lowest bit first.

![Loopback waveform](docs/waveform.png)

## Run it

Requires Windows PowerShell and Questa on the PATH.

```
powershell -ExecutionPolicy Bypass -File run_all.ps1
```

To open the waveform after running the tests:

```
vsim -voptargs=+acc uart_top_tb -do wave.do
```

## Limitations

- Simulation only. It has not been synthesized or run on an FPGA.
- If the RX FIFO is full, new bytes are dropped with no overrun flag.
- The receiver samples each bit once, and tolerance to baud rate mismatch has not been tested.
