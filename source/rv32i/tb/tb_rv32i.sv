`timescale 1ns / 1ps

module tb_rv32i ();
    logic clk = 0, rst_n= 0;
    logic [7:0] GPI, GPO;

    always #5 clk = ~clk;

    rv32i U_RV32I (
        .clk(clk),
        .rst_n(rst_n),
        .GPI(GPI),
        .GPO(GPO)
    );

    `ifdef VCS
        initial begin
            $fsdbDumpfile("wave.fsdb");
            $fsdbDumpvars(0, tb_rv32i, "+mda");
        end
    `endif
    initial begin
        #10;
        rst_n = 1;
        #20000;
        $finish;
    end
endmodule
