`timescale 1ns / 1ps

module rv32i (
    input clk,
    input rst_n,
    // GPO
    output [7:0] GPO,
    // GPI
    input [7:0] GPI
);
    parameter RAM_DEPTH = 256;
    parameter RAM_A_WIDTH = $clog2(RAM_DEPTH) - 1;

    logic [31:0] inst_addr, inst;
    logic [31:0] data_addr;
    logic [31:0] data_wdata;
    logic [31:0] data_rdata;

    // APB BUS signal
    logic [31:0] PADDR;      // to completer
    logic [ 5:0] PSELx;      // to select completer
    logic        PENABLE;    // APB enable
    logic        PWRITE;     // write enable
    logic [31:0] PWDATA;     // from Completer
    logic [ 5:0] PREADY;     // from APB data ram
    logic [31:0] PRDATA0;    // from APB data ram
    logic [31:0] PRDATA1;    // from APB GPO
    logic [31:0] PRDATA2;    // 
    logic [31:0] PRDATA3;    // 
    logic [31:0] PRDATA4;    // 
    logic [31:0] PRDATA5;    // 

    // from / to CPU
    logic        wreq;       // write transfer
    logic [ 2:0] itype;  // instruction type
    logic        rreq;       // read transfer
    logic        READY;      // to CPU


    instruction_mem U_INST_MEM (
        .*
    );

    rv32i_cpu U_RV32I_CPU (
        .*
    );

    apb_requester U_APB_REQ(
        .PCLK(clk),
        .PRESETn(rst_n),

        // APB REQUESTER
        .*,
        .PSELx(PSELx),      // to select completer
        .PREADY(PREADY),     // from completer
        .PRDATA0(PRDATA0),
        .PRDATA1(PRDATA1),
        .PRDATA2(PRDATA2),
        .PRDATA3(PRDATA3),
        .PRDATA4(PRDATA4),
        .PRDATA5(PRDATA5)
    );

    apb_data_mem #(
        .DEPTH(RAM_DEPTH),
        .A_WIDTH(RAM_A_WIDTH)
    ) U_APB_DATA_MEM (
        .PCLK(clk),
        .itype(itype),          // SB/SH/SW, LB/LH/LW/LBU/LHU 구분
        .PADDR(PADDR[RAM_A_WIDTH:0]),
        .PSEL(PSELx[0]),        // from requester
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PWDATA(PWDATA),
        .PREADY(PREADY[0]),     // to requester
        .PRDATA(PRDATA0)
    );

    apb_gpo U_APB_GPO(
        .PCLK(clk),
        .PRESETn(rst_n),      // 0이면 리셋
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PWRITE(PWRITE),
        .PSEL(PSELx[1]),        // top에서 PSELx[1]을 연결
        .PENABLE(PENABLE),
        .PRDATA(PRDATA1),
        .PREADY(PREADY[1]),
        .GPO(GPO)
    );

    apb_gpi U_APB_GPI (
        .PCLK(clk),
        .PRESETn(rst_n),      // 0이면 리셋
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PWRITE(PWRITE),
        .PSEL(PSELx[2]),        // top에서 PSELx[2]을 연결
        .PENABLE(PENABLE),
        .PRDATA(PRDATA2),
        .PREADY(PREADY[2]),
        .GPI(GPI)
    );
endmodule
