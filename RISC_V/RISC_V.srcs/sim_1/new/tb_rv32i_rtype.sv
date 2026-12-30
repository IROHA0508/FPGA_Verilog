`timescale 1ns / 1ps

module tb_rv32i_rtype();
    logic clk, rst_n;
    // rv32i_top dut (.clk(clk), .rst_n(rst_n));
    rv32i_top #(.MEM_FILE("rtype.mem")) dut (.clk(clk), .rst_n(rst_n)); 
    always #5 clk = ~clk;                 // 10ns 주기

    `define REG dut.U_RV32I_CPU.U_RV32I_DATAPATH.U_RV32I_REG_FILE.register
    int err_cnt = 0;

    task automatic check(input string name, input int idx, input logic [31:0] exp);
        logic [31:0] got;
        got = `REG[idx];
        if (got === exp) $display("[PASS] %-5s x%0d = %h", name, idx, got);
        else begin
            $display("[FAIL] %-5s x%0d = %h (expected %h)", name, idx, got, exp);
            err_cnt++;
        end
    endtask

    initial begin
        clk   = 0;
        rst_n = 0;
        #12 rst_n = 1;      // 클럭 상승(5, 15ns) 사이에서 리셋 해제

        // rtype.mem 17줄 = 17클럭(170ns). 여유를 두고 200ns 기다림
        #200;

        $display("========== R type test ==========");
        // ---- 1) R type 10개 기본 ----
        check("add",  10, 32'h0000_0003);   // add  x10, x1, x2
        check("sub",  11, 32'hFFFF_FFFF);   // sub  x11, x1, x2
        check("sll",  12, 32'h0000_000C);   // sll  x12, x3, x2
        check("slt",  13, 32'h0000_0001);   // slt  x13, x11, x1
        check("sltu", 14, 32'h0000_0000);   // sltu x14, x11, x1
        check("xor",  15, 32'h0000_0003);   // xor  x15, x5, x6
        check("srl",  16, 32'h0FFF_FFFF);   // srl  x16, x11, x4
        check("sra",  17, 32'hFFFF_FFFF);   // sra  x17, x11, x4
        check("or",   18, 32'h0000_0007);   // or   x18, x5, x6
        check("and",  19, 32'h0000_0004);   // and  x19, x5, x6
        // ---- 2) x0 처리 ----
        check("x0rd", 20, 32'h0000_0000);   // add  x20, x0, x0
        // ---- 3) 0x80000000으로 signed/unsigned 차이 ----
        check("sll",  21, 32'h8000_0000);   // sll  x21, x1, x31
        check("sra",  22, 32'hF800_0000);   // sra  x22, x21, x4
        check("srl",  23, 32'h0800_0000);   // srl  x23, x21, x4
        check("slt",  24, 32'h0000_0001);   // slt  x24, x21, x1
        check("sltu", 25, 32'h0000_0000);   // sltu x25, x21, x1

        if (err_cnt == 0) $display("=== ALL PASS ===");
        else              $display("=== %0d FAIL ===", err_cnt);
        $finish;
    end
endmodule