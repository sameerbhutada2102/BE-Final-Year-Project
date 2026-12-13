##############################################################################
## Basys 3 Constraints File for UART Transceiver
## Board: Basys 3 (Artix-7 XC7A35T-1CPG236C)
##############################################################################

## Clock signal (100 MHz)
set_property -dict { PACKAGE_PIN W5   IOSTANDARD LVCMOS33 } [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## Reset (BTNU - Up Button)
set_property -dict { PACKAGE_PIN T18  IOSTANDARD LVCMOS33 } [get_ports reset]

## UART Signals
## USB-UART Interface
set_property -dict { PACKAGE_PIN B18  IOSTANDARD LVCMOS33 } [get_ports rx_serial]
set_property -dict { PACKAGE_PIN A18  IOSTANDARD LVCMOS33 } [get_ports tx_serial]

## Center Button (BTNC) - Send Button
set_property -dict { PACKAGE_PIN U18  IOSTANDARD LVCMOS33 } [get_ports send_btn]

## LEDs
## LED0: RX Indicator (3 blinks when data received)
set_property -dict { PACKAGE_PIN U16  IOSTANDARD LVCMOS33 } [get_ports {led[0]}]

## LED1: Operations Done Indicator (4 blinks after operations complete)
set_property -dict { PACKAGE_PIN E19  IOSTANDARD LVCMOS33 } [get_ports {led[1]}]

## LED2: TX Indicator (3 blinks when data transmitted)
set_property -dict { PACKAGE_PIN U19  IOSTANDARD LVCMOS33 } [get_ports {led[2]}]

## Configuration options
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]

## Pmod CLP (Legacy) LCD - Data bus on JB, Control on JC
## JB[1..4,7..10] -> LCD D0..D7
set_property -dict { PACKAGE_PIN A14 IOSTANDARD LVCMOS33 } [get_ports {lcd_data[0]}]
set_property -dict { PACKAGE_PIN A16 IOSTANDARD LVCMOS33 } [get_ports {lcd_data[1]}]
set_property -dict { PACKAGE_PIN B15 IOSTANDARD LVCMOS33 } [get_ports {lcd_data[2]}]
set_property -dict { PACKAGE_PIN B16 IOSTANDARD LVCMOS33 } [get_ports {lcd_data[3]}]
set_property -dict { PACKAGE_PIN A15 IOSTANDARD LVCMOS33 } [get_ports {lcd_data[4]}]
set_property -dict { PACKAGE_PIN A17 IOSTANDARD LVCMOS33 } [get_ports {lcd_data[5]}]
set_property -dict { PACKAGE_PIN C15 IOSTANDARD LVCMOS33 } [get_ports {lcd_data[6]}]
set_property -dict { PACKAGE_PIN C16 IOSTANDARD LVCMOS33 } [get_ports {lcd_data[7]}]

## JC[7..9] -> LCD RS, RW, E
set_property -dict { PACKAGE_PIN L17 IOSTANDARD LVCMOS33 } [get_ports lcd_rs]
set_property -dict { PACKAGE_PIN M19 IOSTANDARD LVCMOS33 } [get_ports lcd_rw]
set_property -dict { PACKAGE_PIN P17 IOSTANDARD LVCMOS33 } [get_ports lcd_e]

## JC[1..2] -> LCD Backlight (A = Anode, K = Cathode/GND)  [REMOVED - Backlight feature disabled]
## set_property -dict { PACKAGE_PIN L18 IOSTANDARD LVCMOS33 } [get_ports lcd_bl]
## set_property -dict { PACKAGE_PIN M18 IOSTANDARD LVCMOS33 } [get_ports lcd_blpwm]

## Switches [0:3] for Multiplication Algorithm Selection
## Switch 0: Urdhva Triyagbhayam (Vedic - Vertically and Crosswise)
## Switch 1: Nikhilam Sutra (Vedic - By the Complement)
## Switch 2: Array Multiplication (Parallel AND-based)
## Switch 3: Booth's Multiplication (Recoded Multiplication)
set_property -dict { PACKAGE_PIN V17 IOSTANDARD LVCMOS33 } [get_ports {sw[0]}]
set_property -dict { PACKAGE_PIN V16 IOSTANDARD LVCMOS33 } [get_ports {sw[1]}]
set_property -dict { PACKAGE_PIN W16 IOSTANDARD LVCMOS33 } [get_ports {sw[2]}]
set_property -dict { PACKAGE_PIN W17 IOSTANDARD LVCMOS33 } [get_ports {sw[3]}]
