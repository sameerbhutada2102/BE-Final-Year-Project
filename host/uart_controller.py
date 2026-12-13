"""
UART Controller for FPGA Communication
======================================

This script communicates with the Basys 3 FPGA board via UART.
It sends two 32-bit floating point numbers (IEEE 754) to the FPGA,
which performs multiplication and sends back the 64-bit result.

Requirements:
    - pyserial library (install using: pip install pyserial)
    - Basys 3 board connected via USB
    - FPGA programmed with uart_transceiver design

Usage:
    python uart_controller.py
    
    Or from command line with float arguments:
    python uart_controller.py --port COM3 --num1 25.5 --num2 5.25

Author: Generated for FPGA UART Project
Date: February 26, 2026
"""

import serial
import serial.tools.list_ports
import time
import sys
import argparse
import struct


def format_ieee754_single(hex_str):
    """Format IEEE 754 single precision bit breakdown"""
    bits = int(hex_str, 16)
    sign = (bits >> 31) & 1
    exp = (bits >> 23) & 0xFF
    mant = bits & 0x7FFFFF
    
    return f"S:{sign} E:{exp:08b}({exp:3d}) M:{mant:023b}"


def format_ieee754_double(bits):
    """Format IEEE 754 double precision bit breakdown"""
    sign = (bits >> 63) & 1
    exp = (bits >> 52) & 0x7FF
    mant = bits & 0xFFFFFFFFFFFFF
    
    return f"S:{sign} E:{exp:011b}({exp:4d}) M:{mant:052b}"


class UARTController:
    """Handles UART communication with FPGA board"""
    
    def __init__(self, port=None, baudrate=9600, timeout=5):
        """
        Initialize UART Controller
        
        Args:
            port (str): COM port name (e.g., 'COM3' on Windows, '/dev/ttyUSB0' on Linux)
            baudrate (int): Baud rate (default: 9600)
            timeout (float): Read timeout in seconds (default: 5)
        """
        self.port = port
        self.baudrate = baudrate
        self.timeout = timeout
        self.serial_conn = None
        
    def list_available_ports(self):
        """List all available serial ports"""
        ports = serial.tools.list_ports.comports()
        available_ports = []
        
        print("\n=== Available Serial Ports ===")
        if not ports:
            print("No serial ports found!")
            return available_ports
        
        for port in ports:
            print(f"  {port.device}: {port.description}")
            available_ports.append(port.device)
        print("=" * 30 + "\n")
        
        return available_ports
    
    def connect(self):
        """Establish connection to FPGA"""
        try:
            if not self.port:
                # Auto-detect port
                all_ports = serial.tools.list_ports.comports()
                
                print("\n=== Available Serial Ports ===")
                if not all_ports:
                    print("No serial ports found!")
                    print("=" * 30 + "\n")
                    print("Error: No serial ports available!")
                    return False
                
                for port in all_ports:
                    print(f"  {port.device}: {port.description}")
                print("=" * 30)
                
                # Try to find USB-UART port by description
                for port in all_ports:
                    if 'USB' in port.description:
                        self.port = port.device
                        break
                
                if not self.port:
                    # Fallback to first available port
                    self.port = all_ports[0].device
                
                print(f"\nAuto-selected port: {self.port}")
            
            print(f"Connecting to {self.port} at {self.baudrate} baud...")
            self.serial_conn = serial.Serial(
                port=self.port,
                baudrate=self.baudrate,
                bytesize=serial.EIGHTBITS,
                parity=serial.PARITY_NONE,
                stopbits=serial.STOPBITS_ONE,
                timeout=self.timeout
            )
            
            # Wait for connection to stabilize
            time.sleep(2)
            
            # Clear any pending data
            self.serial_conn.reset_input_buffer()
            self.serial_conn.reset_output_buffer()
            
            print(f"✓ Successfully connected to {self.port}\n")
            return True
            
        except serial.SerialException as e:
            print(f"✗ Connection failed: {e}")
            return False
    
    def disconnect(self):
        """Close serial connection"""
        if self.serial_conn and self.serial_conn.is_open:
            self.serial_conn.close()
            print("\n✓ Disconnected from FPGA")
    
    def send_numbers(self, num1, num2):
        """
        Send two floating point numbers to FPGA as IEEE 754 format
        
        Args:
            num1 (float): First number (IEEE 754 32-bit float)
            num2 (float): Second number (IEEE 754 32-bit float)
        
        Returns:
            bool: True if successful, False otherwise
        """
        try:
            print(f"Sending numbers to FPGA: {num1}, {num2}")

            # Convert floats to IEEE 754 32-bit format
            try:
                float1 = float(num1)
                float2 = float(num2)
            except ValueError:
                print("✗ Error: inputs must be valid floating point numbers")
                return False

            # Pack as IEEE 754 floats, little-endian (4 bytes each) - LSB first for UART
            payload1 = struct.pack('<f', float1)
            payload2 = struct.pack('<f', float2)
            payload = payload1 + payload2
            
            # Display IEEE 754 representation
            ieee754_int1 = struct.unpack('<I', payload1)[0]
            ieee754_int2 = struct.unpack('<I', payload2)[0]
            
            print(f"\n  IEEE 754 Representation (Single Precision - 32-bit):")
            print(f"    Input 1: {float1}")
            print(f"      Hex:    0x{ieee754_int1:08X}")
            print(f"      Bits:   {format_ieee754_single(f'{ieee754_int1:08X}')}")
            print(f"      Bytes:  {payload1.hex()}")
            
            print(f"    Input 2: {float2}")
            print(f"      Hex:    0x{ieee754_int2:08X}")
            print(f"      Bits:   {format_ieee754_single(f'{ieee754_int2:08X}')}")
            print(f"      Bytes:  {payload2.hex()}\n")
            self.serial_conn.write(payload)
            print("  → Sent: 8 bytes (2 x uint32)")
            
            print("\n⏳ Waiting for FPGA to process data...")
            print("   LED0 should blink 3 times (data received)")
            print("   LED1 should blink 4 times (operations complete)")
            print("   Press the center button (BTNC) on the FPGA board to send results back\n")
            
            return True
            
        except Exception as e:
            print(f"✗ Send error: {e}")
            return False
    
    def receive_results(self):
        """
        Receive IEEE 754 floating point result from FPGA
        
        Returns:
            dict: Dictionary containing results or None on error
        """
        try:
            print("⏳ Waiting for results from FPGA...")
            print("   (Make sure you pressed the center button on the board)\n")
            
            # Expect 8 bytes: uint64 (contains bits for IEEE 754 result)
            expected_bytes = 8
            data = self.serial_conn.read(expected_bytes)
            
            if len(data) != expected_bytes:
                print(f"✗ Error: Expected {expected_bytes} bytes, received {len(data)}")
                return None
            
            # Unpack as little-endian uint64 - LSB first from UART
            result_bits = struct.unpack('<Q', data)[0]
            
            # Convert 64-bit result to IEEE 754 double precision
            result_float = struct.unpack('<d', struct.pack('<Q', result_bits))[0]
            
            # Display IEEE 754 representation
            print(f"\n  IEEE 754 Result (Double Precision - 64-bit):")
            print(f"    Value (decimal):  {result_float}")
            print(f"    Hex:              0x{result_bits:016X}")
            print(f"    Bits:             {format_ieee754_double(result_bits)}")
            print(f"    Bytes (LE):       {data.hex()}\n")
            
            # Parse results
            results = {
                'multiplication': result_float
            }
            
            print("✓ Results received successfully!")
            print("   LED2 should blink 3 times (data transmitted)\n")
            
            return results
            
        except Exception as e:
            print(f"✗ Receive error: {e}")
            return None

    def send_lcd_lines(self, line1, line2):
        """
        Send two 16-character ASCII lines for the FPGA LCD display

        Args:
            line1 (str): Line 1 text (will be padded/truncated to 16 chars)
            line2 (str): Line 2 text (will be padded/truncated to 16 chars)
        """
        try:
            line1_fixed = line1[:16].ljust(16)
            line2_fixed = line2[:16].ljust(16)
            payload = (line1_fixed + line2_fixed).encode('ascii', errors='replace')
            self.serial_conn.write(payload)
            print("  → Sent: 32 bytes (LCD ASCII lines)")
            return True
        except Exception as e:
            print(f"✗ LCD send error: {e}")
            return False
    
    def display_results(self, num1, num2, results):
        """
        Display calculation results in a formatted table
        
        Args:
            num1 (float): First operand
            num2 (float): Second operand
            results (dict): Results dictionary
        """
        print("\n" + "=" * 60)
        print("       FPGA FLOATING POINT MULTIPLICATION (IEEE 754)")
        print("=" * 60)
        print(f"\nOperands: A = {num1}, B = {num2}\n")
        print("-" * 60)
        print(f"  Multiplication (A × B)  : {results['multiplication']}")
        print("-" * 60)
        
        # Verification
        print("\n[Verification - Python Calculation]")
        python_result = float(num1) * float(num2)
        print(f"  Python calculation      : {python_result}")
        
        # Show IEEE 754 details of the result
        result_float = results['multiplication']
        result_bits = struct.unpack('<Q', struct.pack('<d', result_float))[0]
        
        print(f"\n[IEEE 754 Double Precision Breakdown]")
        sign_bit = (result_bits >> 63) & 1
        exponent = (result_bits >> 52) & 0x7FF
        mantissa = result_bits & 0xFFFFFFFFFFFFF
        
        print(f"  Bits: {format_ieee754_double(result_bits)}")
        print(f"  Hex:  0x{result_bits:016X}")
        
        if exponent == 0 and mantissa == 0:
            print(f"  Value: {'Positive' if sign_bit == 0 else 'Negative'} Zero")
        elif exponent == 0x7FF and mantissa == 0:
            print(f"  Value: {'Positive' if sign_bit == 0 else 'Negative'} Infinity")
        elif exponent == 0x7FF and mantissa != 0:
            print(f"  Value: NaN (Not a Number)")
        else:
            print(f"  Value: {'Negative' if sign_bit == 1 else 'Positive'} normalized/denormalized number")
        
        print("=" * 60 + "\n")


def get_algorithm_selection():
    """Prompt user to select algorithm using FPGA switches"""
    algorithms = {
        0: {"name": "Urdhva Triyagbhyam (Vedic)", "initials": "UT"},
        1: {"name": "Nikhilam Sutra (Vedic)", "initials": "NS"},
        2: {"name": "Array Multiplier", "initials": "AM"},
        3: {"name": "Booth's Multiplier", "initials": "BM"}
    }
    
    print("\n" + "=" * 60)
    print("   SELECT MULTIPLICATION ALGORITHM")
    print("=" * 60)
    print("\nUse the switches on your Basys 3 board:")
    print("  SW0 (rightmost) = Urdhva Triyagbhyam (Vedic Cross)")
    print("  SW1             = Nikhilam Sutra (Vedic Subtraction)")
    print("  SW2             = Array Multiplier (Traditional)")
    print("  SW3             = Booth's Multiplier (Signed)")
    print("\n⚠️  Turn ON only ONE switch, turn OFF all others!")
    print("=" * 60)
    
    while True:
        choice = input("\nWhich switch did you turn ON? (0/1/2/3): ").strip()
        if choice in ['0', '1', '2', '3']:
            switch_num = int(choice)
            algo_info = algorithms[switch_num]
            print(f"\n✓ Selected: {algo_info['name']}")
            return switch_num, algo_info
        else:
            print("❌ Invalid choice! Please enter 0, 1, 2, or 3.")


def get_user_input():
    """Get two floating point numbers from user input"""
    while True:
        try:
            print("\nEnter two floating point numbers:")
            print("  Range: any valid floating point number")
            print("  Examples: 3.14, 100, 2.5, 0.001\n")
            
            num1_str = input("First number:  ").strip()
            num2_str = input("Second number: ").strip()
            
            # Convert to float
            num1 = float(num1_str)
            num2 = float(num2_str)
            
            return num1, num2
            
        except ValueError:
            print("❌ Invalid input! Please enter valid floating point numbers.")
        except KeyboardInterrupt:
            print("\n\nOperation cancelled by user.")
            sys.exit(0)


def format_decimal(value):
    """Format a float to a compact decimal string for the LCD."""
    text = f"{float(value):.6f}"
    if '.' in text:
        text = text.rstrip('0').rstrip('.')
    return text


def format_lcd_line(label, value_text):
    """Build a 16-character LCD line with a label and value."""
    return f"{label}{value_text}"[:16].ljust(16)


def format_lcd_line_ab(a_text, b_text):
    """Build a 16-character LCD line with A and B values."""
    return f"A={a_text} B={b_text}"[:16].ljust(16)


def main():
    """Main function"""
    # Parse command line arguments
    parser = argparse.ArgumentParser(description='UART Controller for FPGA Communication')
    parser.add_argument('--port', type=str, help='Serial port (e.g., COM3 or /dev/ttyUSB0)')
    parser.add_argument('--baudrate', type=int, default=9600, help='Baud rate (default: 9600)')
    parser.add_argument('--num1', type=float, help='First number (float32)')
    parser.add_argument('--num2', type=float, help='Second number (float32)')
    
    args = parser.parse_args()
    
    print("\n" + "=" * 50)
    print("   FPGA UART Communication - Basys 3")
    print("=" * 50 + "\n")
    
    # Create UART controller
    uart = UARTController(port=args.port, baudrate=args.baudrate)
    
    # Connect to FPGA
    if not uart.connect():
        print("\n❌ Failed to connect to FPGA. Please check:")
        print("  1. Basys 3 board is connected via USB")
        print("  2. Correct COM port is selected")
        print("  3. FPGA is programmed with uart_transceiver design")
        print("  4. No other program is using the COM port")
        return
    
    try:
        # Get algorithm selection first
        switch_num, algo_info = get_algorithm_selection()
        input("\nPress ENTER after setting the switch...")
        
        # Get numbers from command line or user input
        if args.num1 is not None and args.num2 is not None:
            num1, num2 = args.num1, args.num2
            print(f"Using command line arguments: {num1}, {num2}\n")
        else:
            num1, num2 = get_user_input()
        
        # Send numbers to FPGA
        if not uart.send_numbers(num1, num2):
            return
        
        # Wait for user to press button on FPGA
        input("\nPress ENTER after you've pressed the center button (BTNC) on the FPGA board...")
        
        # Receive results
        results = uart.receive_results()
        
        if results:
            uart.display_results(num1, num2, results)

            # Format LCD display - Line1: Algo + inputs, Line2: Result
            algo_initials = algo_info['initials']
            result_value = results['multiplication']
            
            # Line 1: "UT: 2.5x4.0" (algorithm initials + inputs)
            line1 = f"{algo_initials}: {num1}x{num2}"[:16].ljust(16)
            
            # Line 2: "Res: 10" (result - shortened for LCD)
            if abs(result_value) < 1e6:
                result_str = f"{result_value:.5f}".rstrip('0').rstrip('.')  # Show up to 5 decimal places
            else:
                result_str = f"{result_value:.2e}"
            
            line2 = f"Res: {result_str}"[:16].ljust(16)
            
            uart.send_lcd_lines(line1, line2)
            
            # Ask if user wants to continue
            while True:
                response = input("\nDo you want to send another calculation? (yes/no): ").strip().lower()
                if response in ['yes', 'y']:
                    print("\n" + "-" * 50 + "\n")
                    # Get algorithm selection again
                    switch_num, algo_info = get_algorithm_selection()
                    input("\nPress ENTER after setting the switch...")
                    
                    num1, num2 = get_user_input()
                    if uart.send_numbers(num1, num2):
                        input("\nPress ENTER after you've pressed the center button (BTNC) on the FPGA board...")
                        results = uart.receive_results()
                        if results:
                            uart.display_results(num1, num2, results)

                            # Format LCD display
                            algo_initials = algo_info['initials']
                            result_value = results['multiplication']
                            
                            line1 = f"{algo_initials}: {num1}x{num2}"[:16].ljust(16)
                            if abs(result_value) < 1e6:
                                result_str = f"{result_value:.5f}".rstrip('0').rstrip('.')
                            else:
                                result_str = f"{result_value:.2e}"
                            
                            line2 = f"Res: {result_str}"[:16].ljust(16)
                            
                            uart.send_lcd_lines(line1, line2)
                    else:
                        break
                elif response in ['no', 'n']:
                    break
                else:
                    print("Please enter 'yes' or 'no'")
        
    except KeyboardInterrupt:
        print("\n\nOperation cancelled by user.")
    
    finally:
        uart.disconnect()
        print("\nProgram terminated.\n")


if __name__ == "__main__":
    main()
