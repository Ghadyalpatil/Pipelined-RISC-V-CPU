@echo off
REM Compile and run every testbench. Run from the repo root inside the OSS CAD Suite window.
for %%T in (alu_tb top_tb) do (
    echo === %%T
    iverilog -g2012 -Wall -o %%T.vvp -c sim/files.f tb/%%T.v || exit /b 1
    vvp -n %%T.vvp || exit /b 1
)
echo All tests passed.
