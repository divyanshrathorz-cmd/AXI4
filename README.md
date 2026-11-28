
# AXI4-Lite Slave Interface in Verilog

A Verilog RTL project implementing a memory-mapped AXI4-Lite slave with four 32-bit registers.

## Project Structure

```text
AXI4-Lite-Slave/
├── axi4_lite_slave_n.v
├── axi4_lite_slave_tb.v
└── README.md
```

## Overview

This project implements an AXI4-Lite slave interface with five communication channels:

- Write Address (AW)
- Write Data (W)
- Write Response (B)
- Read Address (AR)
- Read Data (R)

The design supports independent write address and write data handshakes, register read/write operations, byte strobes, and response handling.

## Register Map

| Register | Address |
|---|---|
| Register 0 | 0x00 |
| Register 1 | 0x04 |
| Register 2 | 0x08 |
| Register 3 | 0x0C |

Each register is 32 bits wide.

## Features

- AXI4-Lite slave interface
- Four 32-bit memory-mapped registers
- Independent AW and W channel handling
- Byte-level write enable using WSTRB
- Active-low reset
- Read and write response handling
- Invalid address detection
- Response backpressure handling

## Response Codes

| Response | Value |
|---|---|
| OKAY | 2'b00 |
| SLVERR | 2'b10 |

Invalid read addresses return 32'hDEAD_BEEF.

## Testbench

The testbench verifies:

1. Reset operation
2. Read and write operations
3. Independent AW and W handshaking
4. Partial byte writes
5. Invalid write addresses
6. Invalid and unaligned read addresses
7. Read response backpressure

## Simulation

Using Icarus Verilog:

```bash
iverilog -g2012 -s axi4_lite_slave_tb -o sim.out axi4_lite_slave_n.v axi4_lite_slave_tb.v
vvp sim.out
```

A successful simulation should display:

```text
ALL TESTS PASSED.
```

## Tools Used

- Verilog HDL
- Icarus Verilog
- GTKWave (optional)

## Future Improvements

- Add waveform generation
- Expand testbench coverage
- Integrate with an AXI4-Lite master
- FPGA synthesis and hardware testing

## Author

Divyansh Singh Rathore