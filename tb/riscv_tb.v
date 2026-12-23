`timescale 1ns/1ps

// Self-checking test for the R-type path of riscv_top.
// Run from the repo root:
//   iverilog -Wall -s riscv_tb -o riscv_tb.out rtl/*.v tb/riscv_tb.v
//   vvp riscv_tb.out
//
// The CPU has no immediates or loads yet, so x1 and x2 are preloaded here.
// There is no forwarding or stalling, so NOPs separate dependent instructions.
module riscv_tb;

reg clk = 0;
reg [31:0] instruction = 32'b0;
integer errors = 0;
integer i;

localparam NOP = 32'b0;     // opcode 0 decodes to "write nothing"
localparam [9:0] ADD = {7'b0000000, 3'b000};
localparam [9:0] SUB = {7'b0100000, 3'b000};
localparam [9:0] AND = {7'b0000000, 3'b111};
localparam [9:0] OR  = {7'b0000000, 3'b110};

riscv_top uut (.clk(clk), .instruction(instruction));

always #5 clk = ~clk;

function [31:0] rtype(input [9:0] op, input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
    rtype = {op[9:3], rs2, rs1, op[2:0], rd, 7'b0110011};
endfunction

// Change the instruction away from the active clock edge
task issue(input [31:0] instr);
    begin
        @(negedge clk);
        instruction = instr;
    end
endtask

task flush;     // let everything in the pipeline write back
    for (i = 0; i < 5; i = i + 1) issue(NOP);
endtask

task check(input [4:0] r, input [31:0] expected);
    if (uut.rf.registers[r] !== expected) begin
        errors = errors + 1;
        $display("FAIL x%0d = %h, expected %h", r, uut.rf.registers[r], expected);
    end else
        $display("ok   x%0d = %h", r, expected);
endtask

initial begin
    flush;
    uut.rf.registers[1] = 32'd20;
    uut.rf.registers[2] = 32'd5;
    uut.rf.registers[8] = 32'hDEADBEEF;

    // Four independent instructions, one per clock
    issue(rtype(ADD, 5'd3, 5'd1, 5'd2));
    issue(rtype(SUB, 5'd4, 5'd1, 5'd2));
    issue(rtype(AND, 5'd5, 5'd1, 5'd2));
    issue(rtype(OR,  5'd6, 5'd1, 5'd2));
    flush;
    check(5'd3, 32'd25);
    check(5'd4, 32'd15);
    check(5'd5, 32'd4);
    check(5'd6, 32'd21);

    // Uses results from the first group, and gives a negative number
    issue(rtype(SUB, 5'd7, 5'd4, 5'd3));
    // Writing x0 must have no effect: x9 = x0 + x1
    issue(rtype(ADD, 5'd0, 5'd1, 5'd2));
    flush;
    issue(rtype(ADD, 5'd9, 5'd0, 5'd1));
    flush;
    check(5'd7, 32'hFFFFFFF6);
    check(5'd9, 32'd20);
    check(5'd8, 32'hDEADBEEF);  // a register nobody wrote

    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TEST(S) FAILED", errors);
    $finish;
end

endmodule
