`timescale 1ns / 1ps

module rv32i (
    input clk,
    input rst
);

    logic [31:0] inst_addr, inst;
    logic        data_we;  // data memory write enable
    logic [ 2:0] itype;  // instruction type
    logic [31:0] data_addr;
    logic [31:0] data_wdata;
    logic [31:0] data_rdata;

    instruction_mem U_INST_MEM (
        .inst_addr(inst_addr),
        .inst     (inst)
    );

    rv32i_cpu U_RV32I_CPU (
        .clk       (clk),
        .rst       (rst),
        .inst      (inst),
        .inst_addr (inst_addr),
        .data_addr (data_addr),
        .data_wdata(data_wdata),
        .data_rdata(data_rdata),
        .itype     (itype),
        .data_we   (data_we)
    );

    data_mem #(
        .DEPTH(256)
    ) U_DATA_MEM (
        .clk       (clk),
        .data_we   (data_we),
        .itype     (itype),
        .data_addr (data_addr),
        .data_wdata(data_wdata),
        .data_rdata(data_rdata)
    );
endmodule
