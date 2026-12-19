# Pipelined RISC-V CPU

A 5-stage pipelined RISC-V (RV32I) processor in Verilog, built step by step
from a single ALU toward a core that runs compiled C on an FPGA.

**Status:** rung 0. The pipeline (IF, ID, EX, MEM, WB) runs R-type
ADD/SUB/AND/OR and passes its self-checking tests. No hazard handling yet.
See [ROADMAP.md](ROADMAP.md) for what comes next.

## Layout

| Path | What's there |
|---|---|
| `rtl/` | The design (`riscv_top.v` is the top level) |
| `tb/` | Self-checking testbenches |
| `sim/files.f` | The list of RTL files every testbench compiles |
| `lessons/` | Step-by-step notes on RTL and RISC-V, one per change ([start here](lessons/README.md)) |

## Running the tests

You need [Icarus Verilog](https://github.com/YosysHQ/oss-cad-suite-build/releases/latest)
(the OSS CAD Suite bundle includes it, plus GTKWave for waveforms).

- **Windows:** open the OSS CAD Suite window (`start.bat`), `cd` to this repo, run `run_tests.bat`
- **Linux/macOS:** `./run_tests.sh`

To look at waveforms: `vvp top_tb.vvp +vcd`, then `gtkwave top_tb.vcd`.
