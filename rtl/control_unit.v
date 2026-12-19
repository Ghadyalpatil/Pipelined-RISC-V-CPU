`timescale 1ns/1ps
`default_nettype none

// Main decoder. Looks at the instruction fields and produces the control
// signals that travel down the pipeline with the instruction.
// Anything it does not recognise (including the NOP, addi x0,x0,0) comes out
// with every write disabled, so it flows through the pipeline harmlessly.
module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg  [3:0] alu_control
);

always @(*) begin
    // Defaults: do nothing
    reg_write   = 1'b0;
    mem_read    = 1'b0;
    mem_write   = 1'b0;
    alu_control = 4'b0000;

    case (opcode)
        7'b0110011: begin // R-type
            case ({funct7, funct3})
                {7'b0000000, 3'b000}: begin reg_write = 1'b1; alu_control = 4'b0000; end // ADD
                {7'b0100000, 3'b000}: begin reg_write = 1'b1; alu_control = 4'b0001; end // SUB
                {7'b0000000, 3'b111}: begin reg_write = 1'b1; alu_control = 4'b0010; end // AND
                {7'b0000000, 3'b110}: begin reg_write = 1'b1; alu_control = 4'b0011; end // OR
                default: ; // not implemented yet: treat as a NOP
            endcase
        end

        // LW/SW are decoded, but the datapath has no immediate or data
        // memory hooked up yet (that is step 2), so they are not used.
        7'b0000011: begin // LW
            reg_write   = 1'b1;
            mem_read    = 1'b1;
            alu_control = 4'b0000; // ADD for address calculation
        end

        7'b0100011: begin // SW
            mem_write   = 1'b1;
            alu_control = 4'b0000; // ADD for address calculation
        end

        default: ; // NOP
    endcase
end

endmodule

`default_nettype wire
