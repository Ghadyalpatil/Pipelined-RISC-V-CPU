# Lesson 01: How this pipeline is wired

File: [`rtl/riscv_top.v`](../rtl/riscv_top.v)

## What you'll learn
- The five stages and what each one does
- What a pipeline register is, and why control signals travel with the instruction
- Why the design didn't compile before, and how `default_nettype none` catches that class of bug
- Why this core needs 3 NOPs between dependent instructions (the data hazard)

## 1. The five stages

| Stage | Job | In this repo right now |
|---|---|---|
| IF (fetch) | Get the next instruction | The testbench drives `instruction` (PC + memory come in step 2) |
| ID (decode) | Split the instruction into fields, read registers, make control signals | `control_unit` + `register_file` read ports |
| EX (execute) | Do the arithmetic | `alu` |
| MEM (memory) | Loads/stores | Pass-through for now |
| WB (write back) | Write the result into the register file | `register_file` write port |

## 2. Pipeline registers

Between every two stages sits a set of flip-flops named after the stages on
either side: `IF_ID_*`, `ID_EX_*`, `EX_MEM_*`, `MEM_WB_*`. On each rising
clock edge, everything moves one stage to the right.

Without them, an instruction would need the whole path (decode + read +
ALU + write) to finish in one clock. With them, each stage only has to finish
its own small piece, so the clock can be ~5 times faster, and five
instructions are in flight at once.

Key idea: **an instruction carries its own control signals with it.**
Look at `ID_EX_reg_write` -> `EX_MEM_reg_write` -> `MEM_WB_reg_write`. The
decision "should this instruction write a register?" is made in ID, but
used in WB, three cycles later. By then, ID is decoding a different
instruction. So the decision has to ride along in the pipeline registers,
together with `rd` (*which* register to write).

That's why the register file's write port is connected to `MEM_WB_rd` and
`MEM_WB_reg_write`, not to `rd` and `reg_write` from the decoder.

## 3. The bug that kept it from compiling

`riscv_top` connected the control unit like this:

```verilog
control_unit cu( .instruction(IF_ID_instr), .alu_op(alu_op), ... );
```

but `control_unit` has no ports called `instruction` or `alu_op`. Its ports
are `opcode`, `funct3`, `funct7` and `alu_control`. Same for the ALU
(`.alu_op` vs `alu_control`). Port names in a named connection must match
the module exactly.

The fix: slice the fields out of the instruction in ID
(`wire [6:0] opcode = IF_ID_instr[6:0];` etc.) and connect by the real names.

There was a quieter bug too: `MEM_WB_rd` and friends were *used* (by the
register file) before they were *declared* further down. Verilog may silently
create a 1-bit wire for an undeclared name. A 1-bit `rd` would mean writes
only ever go to x0 or x1.

That's why every RTL file now starts with:

```verilog
`default_nettype none
```

It turns "use of an undeclared name" into a compile error instead of a silent
1-bit wire. Use it in every file you write.

## 4. Reset

Every pipeline register now has a reset branch. Without reset, the flip-flops
start as `x`. An `x` in `MEM_WB_reg_write` could write garbage into the
register file in the first cycles. On reset, `IF_ID_instr` is loaded with a
NOP (`addi x0, x0, 0` = `0x00000013`) and every `*_reg_write` with 0, so the
pipeline starts full of harmless bubbles.

## 5. The data hazard (why 3 NOPs)

In `tb/top_tb.v`:

```
OR  x9,  x3, x4
NOP
NOP
NOP
ADD x10, x9, x2
```

Draw it as a timeline (each column is one clock cycle):

```
cycle:      1    2    3    4    5    6    7    8
OR  x9     IF   ID   EX   MEM  WB
NOP             IF   ID   EX   MEM  WB
NOP                  IF   ID   EX   MEM  WB
NOP                       IF   ID   EX   MEM  WB
ADD x10                        IF   ID   EX   MEM ...
```

- The OR writes `x9` into the register file at the **end** of cycle 5 (the
  clock edge leaving WB).
- The ADD reads `x9` during **ID**. With 3 NOPs, its ID is cycle 6, after
  the write. Correct value.
- With only 2 NOPs, the ADD's ID is cycle 5, the same cycle as the OR's WB.
  The write happens on the edge at the *end* of cycle 5, but the read
  happened *during* cycle 5, so it sees the old `x9` (zero). Wrong answer.

This is a **read-after-write (RAW) data hazard**: an instruction reads a
register before an older instruction has written it.

Right now we avoid it by making the programmer insert NOPs. That wastes 3
cycles per dependency and is not how a real CPU behaves. In step 3 we'll fix
it in hardware with:
- **forwarding** (also called bypassing): take the result straight from
  `EX_MEM_result` or `MEM_WB_result` back into the ALU inputs, and
- a **stall** for the one case forwarding can't cover (a load followed by a
  use).

Expect this exact timeline in an interview.

## Exercises
1. In `tb/top_tb.v`, delete one of the three `issue(NOP);` lines before
   `ADD x10`. Run the test. What value does `x10` get, and why that value?
   Put the line back.
2. A common textbook trick is to write the register file on the first half
   of the clock and read on the second half. How many NOPs would that save
   here? (Hint: which cycle would the ADD's ID be allowed to land in?)
3. Add `XOR` to the ALU and control unit (`funct7=0000000`, `funct3=100`)
   and a check for it in both testbenches. This is a good first change to make
   yourself; step 2 will add the rest of the R-type instructions.

## Interview questions this lesson prepares you for
- Why pipeline a processor? What's the trade-off?
- What is stored in a pipeline register, and why the control signals?
- What is a RAW hazard? Draw the timeline.
- How many cycles of stall does a 5-stage pipeline need without forwarding?
