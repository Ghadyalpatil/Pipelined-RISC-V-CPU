#!/bin/sh
# Compile and run every testbench. Exits non-zero if any test fails.
# Run from the repo root:  ./run_tests.sh
set -e
for tb in alu_tb top_tb; do
    echo "=== $tb"
    iverilog -g2012 -Wall -o "$tb.vvp" -c sim/files.f "tb/$tb.v"
    vvp -n "$tb.vvp"
done
echo "All tests passed."
