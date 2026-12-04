`timescale 1ns / 1ps

module tb_rv32i ();
    logic clk = 0, rst= 1;

    always #5 clk = ~clk;

    rv32i U_RV32I (
        .clk(clk),
        .rst(rst)
    );

    initial begin
        #10; 
        rst = 0;
        #100;
        $finish;
    end
endmodule
