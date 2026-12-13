"""Elaborate the board design and run the standalone multiplier tests with GHDL."""
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def run(directory, action, *args):
    try:
        result = subprocess.run(
            ["ghdl", action, "--std=08", *args], cwd=directory,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace"
        )
    except FileNotFoundError:
        raise SystemExit("Install GHDL and add it to PATH.") from None
    if result.returncode:
        print(result.stdout)
        raise SystemExit(f"GHDL failed with exit code {result.returncode}")
    return result.stdout


def main():
    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    tests = sorted((ROOT / "tb").glob("tb_*.vhd"))
    if not tests:
        raise SystemExit("No VHDL testbenches found.")
    with tempfile.TemporaryDirectory(dir=build) as work:
        sources = sorted((ROOT / "rtl").glob("*.vhd"))
        run(work, "-a", *sources, *tests)
        run(work, "-e", "uart_transceiver")
        print("Elaborated uart_transceiver", flush=True)
        for test in tests:
            name = test.stem
            run(work, "-e", name)
            output = run(work, "-r", name, "--assert-level=error", "--stop-time=10us")
            if f"{name} PASSED" not in output:
                print(output)
                raise SystemExit(f"{name} failed or timed out")
            print(f"{name} PASSED", flush=True)


if __name__ == "__main__":
    main()
