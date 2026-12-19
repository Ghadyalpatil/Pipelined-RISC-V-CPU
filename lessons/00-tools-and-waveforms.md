# Lesson 00: Tools, tests and waveforms

## What you'll learn
- What a simulator actually does with your Verilog
- How to run this repo's tests on Windows
- What a *self-checking* testbench is, and why it beats `$display` and eyeballing
- How to open a waveform and read it

## 1. Two steps: compile, then run

Icarus Verilog works like a C compiler plus a runner:

```
iverilog  ->  turns .v files into a simulation program (.vvp)
vvp       ->  runs that program; time advances, signals change, $display prints
```

The repo lists the design files once in `sim/files.f`, so every testbench
compiles against the same RTL:

```
iverilog -g2012 -Wall -o top_tb.vvp -c sim/files.f tb/top_tb.v
vvp top_tb.vvp
```

- `-g2012` lets us use SystemVerilog-2012 features (handy later for assertions).
- `-Wall` turns on warnings. Treat warnings as bugs until proven otherwise.
- `-c sim/files.f` reads the list of RTL files from that file.

Or just run everything:

- Windows (inside the OSS CAD Suite window, from the repo folder): `run_tests.bat`
- Linux / GitHub: `./run_tests.sh`

GitHub runs `run_tests.sh` on every push and pull request
(`.github/workflows/sim.yml`), so a red cross on a PR means a test broke.

## 2. Self-checking testbenches

The old `top_tb.v` printed "HELLO WORLD". The old `alu_tb.v` printed results
for you to check by eye. Both have the same problem: nothing tells you when
something breaks.

A self-checking testbench knows the expected answer and compares:

```verilog
if (got !== expected) begin
    $display("  FAIL x%0d = 0x%08h, expected 0x%08h", r, got, expected);
    errors = errors + 1;
end
```

At the end it prints `PASS` or calls `$fatal`, which makes `vvp` exit with an
error code. That exit code is what lets GitHub (and you) know automatically.

Notice `!==` instead of `!=`. In Verilog, a signal can be `x` (unknown) or `z`
(floating). `x != 5` evaluates to `x`, which an `if` treats as false, so a
broken signal would silently pass. `!==` compares bit by bit including `x`
and `z`, so an unknown value counts as a failure. Always use `===` / `!==`
in testbenches.

## 3. Waveforms

When a test fails, you want to *see* the signals over time.

```
vvp top_tb.vvp +vcd
gtkwave top_tb.vcd
```

`+vcd` tells the testbench to dump every signal into `top_tb.vcd`
(look for `$test$plusargs("vcd")` in `tb/top_tb.v`).

In GTKWave:
1. In the top-left tree, expand `top_tb` then `dut`.
2. Click `dut`, then drag `clk`, `IF_ID_instr`, `ID_EX_rd`, `EX_MEM_rd`,
   `MEM_WB_rd` and `MEM_WB_result` into the signal pane.
3. Click the "Zoom Fit" button in the toolbar so the whole run fits on screen.
4. Right-click a 32-bit signal, choose *Data Format > Hex*.

You should see each instruction's `rd` move one stage right on every rising
clock edge. That diagonal staircase *is* the pipeline.

## Exercises
1. Run `run_tests.bat` and confirm both tests print `PASS`.
2. In `tb/alu_tb.v`, change one expected value so it's wrong. Re-run. What
   does the output look like? What exit code did you get (`echo %errorlevel%`)?
   Put it back.
3. Open the waveform and find the clock cycle where `x10` gets written.
   Which signal tells you a write is happening?
