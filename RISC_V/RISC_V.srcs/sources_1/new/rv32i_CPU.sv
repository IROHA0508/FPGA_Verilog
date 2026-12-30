`timescale 1ns / 1ps

module rv32i_CPU (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] inst,
    output logic [31:0] PC,
    output logic [31:0] RAM_ADDR
);
    logic        reg_write;
    logic [ 3:0] alu_control;
    logic        branch;
    logic        b_taken;
    logic [31:0] imm_ext;

    // Program Counter
    rv32i_pc U_RV32I_PC (
        .clk    (clk),
        .rst_n  (rst_n),
        .imm_ext(imm_ext),
        .branch (branch),
        .b_taken(b_taken),
        .PC     (PC)
    );

    // Control Unit
    rv32i_control_unit U_CONTROL_UNIT (
        // .clk        (clk),
        // .rst_n      (rst_n),
        .funct7     (inst[31:25]),
        .funct3     (inst[14:12]),
        .opcode     (inst[6:0]),
        .reg_write  (reg_write),
        .alu_control(alu_control),
        .branch     (branch)
    );

    // Data Path
    rv32i_datapath U_RV32I_DATAPATH (
        // clk, rst
        .clk        (clk),
        .rst_n      (rst_n),
        // from Control Unit
        .reg_write  (reg_write),
        .alu_control(alu_control),
        // from Instruction Memory
        .rs1        (inst[19:15]),
        .rs2        (inst[24:20]),
        .rd         (inst[11:7]),
        // from Instruction
        .funct3     (inst[14:12]),
        // to Program Counter
        .b_taken    (b_taken)
    );

    // Immediate Extend
    rv32i_imm_ext U_RV32I_IMM_EXT (
        .inst   (inst),
        .imm_ext(imm_ext)
    );

endmodule
