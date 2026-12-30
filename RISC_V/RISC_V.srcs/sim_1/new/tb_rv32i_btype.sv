`timescale 1ns / 1ps
module tb_rv32i_btype;
    logic clk, rst_n;
    rv32i_top #(.MEM_FILE("btype.mem")) dut (.clk(clk), .rst_n(rst_n));
    always #5 clk = ~clk;
    `define REG dut.U_RV32I_CPU.U_RV32I_DATAPATH.U_RV32I_REG_FILE.register
    int err_cnt = 0;
    task automatic check(input string name, input logic [31:0] got, input logic [31:0] exp);
        if (got === exp) $display("[PASS] %-14s = %h", name, got);
        else begin $display("[FAIL] %-14s = %h (expected %h)", name, got, exp); err_cnt++; end
    endtask
    initial begin
        clk = 0; rst_n = 0;
        #12 rst_n = 1;      // 상승 에지(5, 15ns) 사이에서 리셋 해제
        #300;               // 실행되는 명령 약 20개 = 200ns + 여유
        $display("========== B type test ==========");
        check("x10 (skip)",  `REG[10], 32'd10);
        check("x20 = -1",    `REG[20], 32'hFFFF_FFFF);
        check("x21 = 3",     `REG[21], 32'd3);
        check("x22 = 4",     `REG[22], 32'd4);
        check("x26 (loop)",  `REG[26], 32'd28);
        check("x29 = 33",    `REG[29], 32'd33);
        check("x23 (beq 33)",`REG[23], 32'd0);
        check("x24 (bltu33)",`REG[24], 32'd0);
        check("PC (halt)",   dut.PC,   32'h0000_0054);
        if (err_cnt == 0) $display("=== ALL PASS ===");
        else              $display("=== %0d FAIL ===", err_cnt);
        $finish;
    end
endmodule
 