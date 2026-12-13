# FPGA Implementation and Performance Analysis of Multi-Algorithm Floating-Point Multipliers with UART Communication

**Sameer Bhutada and Aarya Patil** · Guided by **Dr. Kanchan S. Tiwari**  
B.E. Electronics and Telecommunication Engineering, 2025–26  
Modern Education Society’s Wadia College of Engineering, Pune · Savitribai Phule Pune University

[Project report (104 pages)](docs/Project-Report.pdf) · [Final presentation (57 slides)](docs/Final-Presentation.pdf) · [VHDL sources](rtl/) · [Testbenches](tb/)

How much FPGA area can a multiplier save if it takes more clock cycles? We compared four architectures on an Artix-7 FPGA and built a Basys 3 demonstration that sends floating-point operands from a computer over UART and returns the product for display.

## Architecture comparison

The report gives the following figures for the individual multiplier designs at a 100 MHz target clock (Chapter 9, Tables 9.5–9.7). Booth uses the fewest LUTs and takes 26 cycles. Of the three designs that take three cycles, Urdhva Tiryagbhyam uses the fewest LUTs and requires four DSP blocks.

| Standalone design | LUTs | Flip-flops | DSP48s | Cycles | Reported power |
|:--|--:|--:|--:|--:|--:|
| [Urdhva Tiryagbhyam](rtl/urdhva_triyagbhayam_multiplier.vhd) | 73 | 174 | 4 | 3 | 43 mW |
| [Nikhilam Sutra](rtl/nikhilam_sutra_multiplier.vhd) | 186 | 223 | 3 | 3 | 54 mW |
| [Array](rtl/array_multiplier.vhd) | 637 | 230 | 0 | 3 | 77 mW |
| [Booth](rtl/booth_multiplier.vhd) | 57 | 81 | 0 | 26 | 20 mW |

## Basys 3 demonstration

```mermaid
flowchart LR
    PC["Python host"] -->|"Two 32-bit operands"| RX["UART RX"]
    subgraph FPGA["Basys 3 · 100 MHz"]
        RX --> MUL["Floating-point multiplier"]
        MUL -->|"BTNC releases result"| TX["UART TX"]
        RX -->|"32 ASCII bytes"| LCD["LCD controller"]
    end
    TX -->|"64-bit product"| PC
    LCD --> Display["16 × 2 LCD"]
```

The [host](host/uart_controller.py) packs two single-precision values in little-endian order. The [FPGA](rtl/uart_transceiver.vhd) receives eight bytes at 9600 baud, computes the result and waits for the center button. The host reads eight result bytes as a double, compares the result with Python and sends two 16-character lines back to the LCD controller.

**How the switches work in this version.** The report and host interface label SW0 through SW3 as Urdhva, Nikhilam, Array and Booth. In the [board RTL](rtl/multi_algorithm_multiplier.vhd), any active switch enables the same [floating-point core](rtl/ieee754_multiplier.vhd). That core uses VHDL’s multiplication operator for the two 24-bit significands. The four architectures in the table have their own standalone testbenches. Changing the switch changes the host’s label while the board keeps using the shared core.

Use finite, normalized, nonzero operands for the demonstration. The core assumes a leading one in each significand and has no dedicated handling for zero, subnormal inputs, infinity or NaN.

## Run the tests

With Python 3 and GHDL on your PATH, run this command from the repository root. The tests run without a board.

```sh
python scripts/simulate.py
```

The runner analyzes the VHDL, elaborates the board top and runs the four self-checking testbenches. Each testbench checks four input pairs, the product, the upper output bits and the one-cycle completion pulse. The runner exits with an error if an assertion fails or a bench misses its pass message within 10 µs of simulation time.

| Check | Result |
|:--|:--|
| Array, Booth, Nikhilam and Urdhva testbenches | All four passed with GHDL 6.1.0 |
| Project creation, reopening, RTL elaboration and XDC parsing | Passed with Vivado 2025.1 |
| End-to-end UART and LCD demonstration | Hardware examples appear in Chapter 8 of the report |

The automated checks cover standalone arithmetic and board elaboration. Reproducing the area and power figures requires a separate implementation run for each design.

## Recreate the Vivado project

In a Vivado command shell, run the following command once from the repository root.

```sh
vivado -mode batch -source scripts/create_project.tcl
```

Open `build/UART_Multiplier/UART_Multiplier.xpr` in Vivado. The project targets `xc7a35tcpg236-1` with `uart_transceiver` as the design top and `tb_booth_multiplier` as the default simulation top. The [Basys 3 constraints](constraints/basys3_constraints.xdc) define the 10 ns clock, UART, buttons, switches, LEDs and LCD connections. Run **Generate Bitstream**, then use **Hardware Manager** to program the board.

## Try a signed multiplication

Connect the programmed Basys 3 over USB. For LCD output, the Pmod CLP uses JB for data and JC for control. Replace `COM3` with the board’s serial port.

```sh
python -m pip install -r host/requirements.txt
python host/uart_controller.py --port COM3 --num1 -2.5 --num2 2.5
```

1. Press BTNU to reset. Turn on SW3 only and enter `3` at the host prompt to follow the example in Figures 8.8–8.9.
2. Confirm the switch setting. After the host sends the operands, press BTNC and then press Enter in the terminal.
3. Check for **−6.25** in the terminal. Keep the host connected through the LCD update so the FPGA receives all 32 display bytes before the next calculation.
