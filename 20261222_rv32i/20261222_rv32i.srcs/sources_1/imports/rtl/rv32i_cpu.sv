`timescale 1ns / 1ps

module rv32i_cpu
    import rv32i_pkg::*;
(
    input logic clk,
    input logic rst_n,

    // instrution rom
    input  logic [31:0] inst,
    output logic [31:0] inst_addr,

    // data memroy
    input  logic [31:0] data_rdata,
    output logic [31:0] data_addr,
    output logic [31:0] data_wdata,
    output logic [ 2:0] itype,       // instruction type
    // output logic        data_we      // data memory write enable

    // APB bus protocal
    input logic READY,
    output logic wreq,
    output logic rreq
);

    logic rf_we;
    logic branch;
    logic jal;
    logic jalr;
    logic [3:0] alu_control;
    logic       alu_src;
    logic [2:0] wb_src;

    // Multi Cycle CPU
    logic pc_en;

    rv32i_control_unit U_RV32I_CONTROl_UNIT (
        .clk (clk),
        .rst_n (rst_n),
        .opcode     (inst[6:0]),
        .funct3     (inst[14:12]),
        .funct7     (inst[31:25]),
        .rf_we      (rf_we),
        .branch     (branch),
        .jal(jal),
        .jalr(jalr),
        .alu_src    (alu_src),      // control alu source in 1
        .alu_control(alu_control),
        .wb_src     (wb_src),
        .itype      (itype),        // instruction type
        // .data_we    (data_we),   // APB 로 바뀌면서 data_we 포트가 없어짐

        // Multi Cycle CPU
        .pc_en(pc_en),

        // APB
        .READY(READY),      // from APB requester
        .wreq (wreq),       // to APB requester
        .rreq (rreq)        // to APB requester
    );

    rv32i_datapath U_RV32I_DATAPATH (
        .clk        (clk),
        .rst_n        (rst_n),
        .inst       (inst),
        .rf_we      (rf_we),
        .pc         (inst_addr),
        .branch     (branch),
        .jal(jal),
        .jalr(jalr),
        .alu_control(alu_control),
        .wb_src     (wb_src),
        .data_rdata (data_rdata),   // from data memory
        .alu_src    (alu_src),
        .data_addr  (data_addr),    // to data memory
        .data_wdata (data_wdata),    // to data memory

        // Multi Cycle CPU
        .pc_en(pc_en)
    );
endmodule
