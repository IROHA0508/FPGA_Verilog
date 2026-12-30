`timescale 1ns / 1ps
module rv32i_top #(
    parameter MEM_FILE = "rtype.mem"
)
(
    input logic clk,
    input logic rst_n
);
    logic [31:0] inst;
    logic [31:0] PC;
    logic [31:0] RAM_ADDR;

    rv32i_instruction_memory # (
        .MEM_FILE(MEM_FILE)
    ) U_RV32I_INST_MEM (
        .inst_addr(PC),
        .inst     (inst)
    );

    rv32i_CPU U_RV32I_CPU (
        .clk     (clk),
        .rst_n   (rst_n),
        .inst    (inst),
        .PC      (PC),
        .RAM_ADDR(RAM_ADDR)
    );

    rv32i_RAM U_RV32I_RAM (
        .clk     (clk),
        .RAM_ADDR(RAM_ADDR)
    );
endmodule
