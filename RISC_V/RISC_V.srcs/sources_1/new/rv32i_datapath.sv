`timescale 1ns / 1ps

module rv32i_datapath (
    // clk, rst
    input logic clk,
    input logic rst_n,

    // from Control Unit
    input logic       reg_write,
    input logic [3:0] alu_control,

    // from Instruction Memory
    input logic [4:0] rs1,
    input logic [4:0] rs2,
    input logic [4:0] rd,

    // from instruction
    input logic [2:0] funct3,

    // to Program Counter
    output logic b_taken
);

    logic [31:0] alu_result, rs1_data, rs2_data;

    // Register File
    rv32i_register_file U_RV32I_REG_FILE (
        // clk, rst
        .clk       (clk),
        .rst_n     (rst_n),
        // from Control Unit
        .reg_write (reg_write),
        // from Instruction Memory
        .rs1       (rs1),
        .rs2       (rs2),
        .rd        (rd),
        // After ALU
        .write_data(alu_result),
        // register file output
        .rs1_data  (rs1_data),
        .rs2_data  (rs2_data)
    );

    // ALU Module
    rv32i_ALU U_RV32I_ALU (
        .in1        (rs1_data),
        .in2        (rs2_data),
        .alu_control(alu_control),
        .alu_result (alu_result)
    );

    rv32i_branch_comp U_RV32I_BRANCH_COMP (
        .funct3  (funct3),
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .b_taken (b_taken)
    );
endmodule
