`timescale 1ns/1ps
`default_nettype none

// ALU control encoding (produced by control_unit, consumed here):
//   0000 ADD   0001 SUB   0010 AND   0011 OR
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_control,
    output reg  [31:0] result,
    output wire        zero
);

always @(*) begin
    case (alu_control)
        4'b0000: result = a + b;
        4'b0001: result = a - b;
        4'b0010: result = a & b;
        4'b0011: result = a | b;
        default: result = 32'b0;
    endcase
end

assign zero = (result == 32'b0);

endmodule

`default_nettype wire
