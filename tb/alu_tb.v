`timescale 1ns/1ps

// Self-checking unit test for the ALU.
module alu_tb;

reg  [31:0] a, b;
reg  [3:0]  alu_control;
wire [31:0] result;
wire        zero;

alu uut (
    .a           (a),
    .b           (b),
    .alu_control (alu_control),
    .result      (result),
    .zero        (zero)
);

integer errors = 0;

task check(input [3:0] op, input [31:0] x, input [31:0] y,
           input [31:0] expected, input [8*4-1:0] name);
    begin
        a = x; b = y; alu_control = op;
        #1;
        if (result !== expected || zero !== (expected == 0)) begin
            $display("  FAIL %0s 0x%08h, 0x%08h -> 0x%08h (zero=%b), expected 0x%08h",
                     name, x, y, result, zero, expected);
            errors = errors + 1;
        end
    end
endtask

initial begin
    check(4'b0000, 32'd20,        32'd5,         32'd25,        "ADD");
    check(4'b0000, 32'hFFFF_FFFF, 32'd1,         32'd0,         "ADD"); // wraps
    check(4'b0001, 32'd20,        32'd5,         32'd15,        "SUB");
    check(4'b0001, 32'd5,         32'd20,        -32'sd15,      "SUB");
    check(4'b0001, 32'd7,         32'd7,         32'd0,         "SUB"); // zero flag
    check(4'b0010, 32'hF0F0_F0F0, 32'h0FF0_0FF0, 32'h00F0_00F0, "AND");
    check(4'b0011, 32'hF0F0_F0F0, 32'h0FF0_0FF0, 32'hFFF0_FFF0, "OR");
    check(4'b1111, 32'd1,         32'd2,         32'd0,         "??"); // unused code

    if (errors == 0) begin
        $display("PASS: alu_tb");
        $finish;
    end else begin
        $fatal(1, "FAIL: alu_tb, %0d error(s)", errors);
    end
end

endmodule
