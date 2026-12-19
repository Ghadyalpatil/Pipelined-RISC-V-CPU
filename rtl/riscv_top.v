`timescale 1ns/1ps
`default_nettype none

// 5-stage pipelined RISC-V core (rung 0: R-type ADD/SUB/AND/OR only).
//
//   IF  -> IF/ID -> ID -> ID/EX -> EX -> EX/MEM -> MEM -> MEM/WB -> WB
//
// For now the testbench drives `instruction` directly (one per clock).
// Step 2 replaces that with a program counter and an instruction memory.
//
// There is NO hazard handling yet: an instruction that reads a register
// written by one of the 3 instructions before it gets a stale value.
// Programs must put 3 NOPs between dependent instructions (see lesson 01).
module riscv_top (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] instruction
);

localparam [31:0] NOP = 32'h0000_0013; // addi x0, x0, 0

/////////////////////////////////////////////////
// IF STAGE + IF/ID PIPELINE REGISTER
/////////////////////////////////////////////////

reg [31:0] IF_ID_instr;

always @(posedge clk) begin
    if (rst) IF_ID_instr <= NOP;
    else     IF_ID_instr <= instruction;
end

/////////////////////////////////////////////////
// ID STAGE: decode + register read
/////////////////////////////////////////////////

wire [6:0] opcode = IF_ID_instr[6:0];
wire [4:0] rd     = IF_ID_instr[11:7];
wire [2:0] funct3 = IF_ID_instr[14:12];
wire [4:0] rs1    = IF_ID_instr[19:15];
wire [4:0] rs2    = IF_ID_instr[24:20];
wire [6:0] funct7 = IF_ID_instr[31:25];

wire        reg_write, mem_read, mem_write;
wire [3:0]  alu_control;
wire [31:0] read_data1, read_data2;

// Forward declarations: driven by the MEM/WB register further down
reg  [31:0] MEM_WB_result;
reg  [4:0]  MEM_WB_rd;
reg         MEM_WB_reg_write;

control_unit cu (
    .opcode      (opcode),
    .funct3      (funct3),
    .funct7      (funct7),
    .reg_write   (reg_write),
    .mem_read    (mem_read),
    .mem_write   (mem_write),
    .alu_control (alu_control)
);

register_file rf (
    .clk        (clk),
    .rst        (rst),
    .reg_write  (MEM_WB_reg_write),   // WB stage writes back...
    .rs1        (rs1),
    .rs2        (rs2),
    .rd         (MEM_WB_rd),          // ...to the rd of the instruction in WB
    .write_data (MEM_WB_result),
    .read_data1 (read_data1),
    .read_data2 (read_data2)
);

/////////////////////////////////////////////////
// ID/EX PIPELINE REGISTER
/////////////////////////////////////////////////

reg [31:0] ID_EX_data1, ID_EX_data2;
reg [4:0]  ID_EX_rd;
reg [3:0]  ID_EX_alu_control;
reg        ID_EX_reg_write;

always @(posedge clk) begin
    if (rst) begin
        ID_EX_data1       <= 32'b0;
        ID_EX_data2       <= 32'b0;
        ID_EX_rd          <= 5'b0;
        ID_EX_alu_control <= 4'b0;
        ID_EX_reg_write   <= 1'b0;
    end else begin
        ID_EX_data1       <= read_data1;
        ID_EX_data2       <= read_data2;
        ID_EX_rd          <= rd;
        ID_EX_alu_control <= alu_control;
        ID_EX_reg_write   <= reg_write;
    end
end

/////////////////////////////////////////////////
// EX STAGE: ALU
/////////////////////////////////////////////////

wire [31:0] alu_result;
wire        alu_zero; // unused until branches arrive in step 2

alu alu_inst (
    .a           (ID_EX_data1),
    .b           (ID_EX_data2),
    .alu_control (ID_EX_alu_control),
    .result      (alu_result),
    .zero        (alu_zero)
);

/////////////////////////////////////////////////
// EX/MEM PIPELINE REGISTER
/////////////////////////////////////////////////

reg [31:0] EX_MEM_result;
reg [4:0]  EX_MEM_rd;
reg        EX_MEM_reg_write;

always @(posedge clk) begin
    if (rst) begin
        EX_MEM_result    <= 32'b0;
        EX_MEM_rd        <= 5'b0;
        EX_MEM_reg_write <= 1'b0;
    end else begin
        EX_MEM_result    <= alu_result;
        EX_MEM_rd        <= ID_EX_rd;
        EX_MEM_reg_write <= ID_EX_reg_write;
    end
end

/////////////////////////////////////////////////
// MEM STAGE (pass-through until loads/stores land in step 2)
/////////////////////////////////////////////////

/////////////////////////////////////////////////
// MEM/WB PIPELINE REGISTER
/////////////////////////////////////////////////

always @(posedge clk) begin
    if (rst) begin
        MEM_WB_result    <= 32'b0;
        MEM_WB_rd        <= 5'b0;
        MEM_WB_reg_write <= 1'b0;
    end else begin
        MEM_WB_result    <= EX_MEM_result;
        MEM_WB_rd        <= EX_MEM_rd;
        MEM_WB_reg_write <= EX_MEM_reg_write;
    end
end

/////////////////////////////////////////////////
// WB STAGE: the register file write above uses MEM_WB_* directly
/////////////////////////////////////////////////

endmodule

`default_nettype wire
