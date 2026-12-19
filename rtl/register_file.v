`timescale 1ns/1ps
`default_nettype none

// 32 x 32-bit register file.
//  - Two asynchronous (combinational) read ports, used in the ID stage.
//  - One synchronous write port, written by the WB stage on the rising edge.
//  - x0 is hard-wired to zero: reads return 0 and writes to it are ignored.
module register_file (
    input  wire        clk,
    input  wire        rst,
    input  wire        reg_write,
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    input  wire [4:0]  rd,
    input  wire [31:0] write_data,
    output wire [31:0] read_data1,
    output wire [31:0] read_data2
);

reg [31:0] registers [31:0];
integer i;

// Asynchronous read
assign read_data1 = (rs1 == 5'd0) ? 32'b0 : registers[rs1];
assign read_data2 = (rs2 == 5'd0) ? 32'b0 : registers[rs2];

// Synchronous write (and clear everything on reset)
always @(posedge clk) begin
    if (rst) begin
        for (i = 0; i < 32; i = i + 1)
            registers[i] <= 32'b0;
    end else if (reg_write && rd != 5'd0) begin
        registers[rd] <= write_data;
    end
end

endmodule

`default_nettype wire
