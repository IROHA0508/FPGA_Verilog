`timescale 1ns / 1ps

module rv32i_cpu
    import rv32i_pkg::*;
(
    input logic clk,
    input logic rst,

    input  logic [31:0] inst,
    output logic [31:0] inst_addr,

    input  logic [31:0] data_rdata,
    output logic [31:0] data_addr,
    output logic [31:0] data_wdata,
    output logic [ 2:0] itype,       // instruction type
    output logic        data_we      // data memory write enable

);

    logic       rf_we;
    logic [3:0] alu_control;
    logic       alu_src;
    logic       wb_src;
    logic       wb_mux;
    logic       branch;

    rv32i_control_unit U_RV32I_CONTROl_UNIT (
        .opcode     (inst[6:0]),
        .funct3     (inst[14:12]),
        .funct7     (inst[31:25]),
        .rf_we      (rf_we),
        .branch     (branch),
        .alu_src    (alu_src),      // control alu source in 1
        .alu_control(alu_control),
        .wb_src     (wb_src),
        .itype      (itype),        // instruction type
        .data_we    (data_we)       // data memory write enable
    );

    rv32i_datapath U_RV32I_DATAPATH (
        .clk        (clk),
        .rst        (rst),
        .inst       (inst),
        .rf_we      (rf_we),
        .pc         (inst_addr),
        .branch     (branch),
        .alu_control(alu_control),
        .wb_src     (wb_src),
        .data_rdata (data_rdata),   // from data memory
        .alu_src    (alu_src),
        .data_addr  (data_addr),    // to data memory
        .data_wdata (data_wdata)    // to data memory
    );
endmodule
