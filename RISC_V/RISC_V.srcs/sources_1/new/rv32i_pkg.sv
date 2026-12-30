`timescale 1ns / 1ps

package rv32i_pkg;
    // RISC-V 명령어 타입별 구분
    typedef enum logic [6:0] {
        // 추가적으로 타입들을 더 구분해야함
        OP_RTYPE = 7'b011_0011,
        OP_ITYPE = 7'b001_0011,
        OP_STYPE = 7'b010_0011,
        OP_BTYPE = 7'b110_0011,
        OP_JTYPE = 7'b110_1111
    } opcode_e;

    // R 타입 중에서 명령어 구분
    typedef enum logic [3:0] {
        ADD  = 4'b0_000,
        SUB  = 4'b1_000,
        XOR  = 4'b0_100,
        OR   = 4'b0_110,
        AND  = 4'b0_111,
        SLL  = 4'b0_001,
        SLT  = 4'b0_010,
        SLTU = 4'b0_011,
        SRL  = 4'b0_101,
        SRA  = 4'b1_101
    } rtype_e;
endpackage
