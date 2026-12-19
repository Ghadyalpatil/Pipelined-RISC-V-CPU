`timescale 1ns/1ps

// Self-checking testbench for riscv_top.
// Feeds a short program one instruction per clock, then checks the
// register file. Prints PASS, or stops with $fatal (non-zero exit) on FAIL.
//
// Run:  iverilog -g2012 -o top_tb.vvp -c sim/files.f tb/top_tb.v
//       vvp top_tb.vvp            (add +vcd to dump top_tb.vcd for GTKWave)
module top_tb;

reg        clk = 1'b0;
reg        rst = 1'b1;
reg [31:0] instruction;

riscv_top dut (
    .clk         (clk),
    .rst         (rst),
    .instruction (instruction)
);

always #5 clk = ~clk; // 100 MHz

// ---------------------------------------------------------------------
// Instruction encoders: build the 32-bit R-type word from its fields.
//   | funct7 | rs2 | rs1 | funct3 | rd | opcode |
//     31..25  24..20 19..15 14..12  11..7  6..0
// ---------------------------------------------------------------------
localparam [31:0] NOP = 32'h0000_0013; // addi x0, x0, 0

function [31:0] r_type(input [6:0] f7, input [4:0] rs2, input [4:0] rs1,
                       input [2:0] f3, input [4:0] rd);
    r_type = {f7, rs2, rs1, f3, rd, 7'b0110011};
endfunction

function [31:0] ADD(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
    ADD = r_type(7'b0000000, rs2, rs1, 3'b000, rd);
endfunction
function [31:0] SUB(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
    SUB = r_type(7'b0100000, rs2, rs1, 3'b000, rd);
endfunction
function [31:0] AND(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
    AND = r_type(7'b0000000, rs2, rs1, 3'b111, rd);
endfunction
function [31:0] OR(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
    OR = r_type(7'b0000000, rs2, rs1, 3'b110, rd);
endfunction

// Drive one instruction on the next clock edge
task issue(input [31:0] instr);
    begin
        instruction = instr;
        @(posedge clk); #1;
    end
endtask

integer errors = 0;

task check_reg(input [4:0] r, input [31:0] expected);
    reg [31:0] got;
    begin
        got = (r == 0) ? 32'b0 : dut.rf.registers[r];
        if (got !== expected) begin
            $display("  FAIL x%0d = 0x%08h, expected 0x%08h", r, got, expected);
            errors = errors + 1;
        end else begin
            $display("  ok   x%0d = 0x%08h", r, got);
        end
    end
endtask

initial begin
    if ($test$plusargs("vcd")) begin
        $dumpfile("top_tb.vcd");
        $dumpvars(0, top_tb);
    end

    instruction = NOP;
    repeat (2) @(posedge clk);
    #1 rst = 1'b0;

    // There is no ADDI yet (step 2), so load starting values straight
    // into the register file from the testbench.
    dut.rf.registers[1] = 32'd20;
    dut.rf.registers[2] = 32'd5;
    dut.rf.registers[3] = 32'hF0F0_F0F0;
    dut.rf.registers[4] = 32'h0FF0_0FF0;

    // Independent instructions can go back to back: that's pipelining.
    issue(ADD(5'd5,  5'd1, 5'd2));  // x5  = 20 + 5        = 25
    issue(SUB(5'd6,  5'd1, 5'd2));  // x6  = 20 - 5        = 15
    issue(SUB(5'd7,  5'd2, 5'd1));  // x7  = 5 - 20        = -15
    issue(AND(5'd8,  5'd3, 5'd4));  // x8  = F0F0F0F0 & 0FF00FF0
    issue(ADD(5'd0,  5'd1, 5'd1));  // x0 must stay 0
    issue(OR (5'd9,  5'd3, 5'd4));  // x9  = F0F0F0F0 | 0FF00FF0

    // x10 reads x9, which the OR just above is still computing. With no
    // forwarding, it must wait until the OR has written x9 back:
    // 3 NOPs in between (see lesson 01). Try deleting one and re-running.
    issue(NOP);
    issue(NOP);
    issue(NOP);
    issue(ADD(5'd10, 5'd9, 5'd2));  // x10 = FFF0FFF0 + 5  = FFF0FFF5

    // Drain the pipeline: 4 more cycles so the last instruction reaches WB
    repeat (5) issue(NOP);

    $display("Checking registers:");
    check_reg(5'd0,  32'd0);
    check_reg(5'd5,  32'd25);
    check_reg(5'd6,  32'd15);
    check_reg(5'd7,  -32'sd15);
    check_reg(5'd8,  32'h00F0_00F0);
    check_reg(5'd9,  32'hFFF0_FFF0);
    check_reg(5'd10, 32'hFFF0_FFF5);

    if (errors == 0) begin
        $display("PASS: top_tb");
        $finish;
    end else begin
        $fatal(1, "FAIL: top_tb, %0d error(s)", errors);
    end
end

// Safety net: never hang forever
initial begin
    #10000;
    $fatal(1, "FAIL: top_tb timed out");
end

endmodule
