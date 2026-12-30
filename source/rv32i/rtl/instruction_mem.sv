`timescale 1ns / 1ps

module instruction_mem (
    input  logic [31:0] inst_addr,
    output logic [31:0] inst
);

    // word align
    // [강사님 코드에 맞춤 ⑥] 128 word (rv32i_inst_sort.rom 은 100 word 넘게 필요)
    logic [31:0] inst_rom[0:127];
    assign inst = inst_rom[inst_addr[31:2]];

    initial begin
        `ifdef SIM_DEBUG
        // add x7, x5, x6     : x7  = 5 + 6 = 11
        inst_rom[0] = 32'h006283b3;
        // sub x8, x5, x6     : x8  = 5 - 6 = -1 (0xFFFFFFFF)
        inst_rom[1] = 32'h40628433;
        // xor x9, x2, x8     : x9  = 2 ^ -1 = -3 (0xFFFFFFFD)
        inst_rom[2] = 32'h008144B3;
        // sll x10, x1, x31   : x10 = 1 << 31 = 0x80000000
        inst_rom[3] = 32'h01f09533;
        // sra x11, x10, x4   : x11 = 0x80000000 >>> 4 = 0xF8000000
        inst_rom[4] = 32'h404555b3;
        // sra x12, x4, x2    : x12 = 4 >>> 2 = 1
        inst_rom[5] = 32'h40225633;

        // S type
        // sw x11, 9(x3)      : M[3 + 9 = 12..15] = x11 (00 00 00 F8)
        inst_rom[6] = 32'h00B1A4A3;

        // IL type
        // lw x12, 9(x3)      : x12 = M[12..15] = 0xF8000000
        inst_rom[7] = 32'h0091A603;

        // U type LUI
        // lui x14, 0x1234
        inst_rom[8] = 32'h1234_5737;

        // U type AUIPC
        // lui x15, 0x2000_1
        inst_rom[9] = 32'h2000_1797;

        // J type JAL
        // jal x1, 0
        inst_rom[10] = 32'h008000ef;

        // NOP
        // ADDI x0, x0, 0
        inst_rom[11] = 32'h00000013;
        inst_rom[12] = 32'h00000013;

        // B type
        // beq x4, x3, -8     : 4 == 3 아님 -> 안 뜀, PC = 0x24
        inst_rom[13] = 32'hFE320CE3;
        // bne x6, x2, -12    : 6 != 2 -> 뜀, PC = 0x24 - 12 = 0x18 (ROM[6] sw로)
        inst_rom[14] = 32'hFE231AE3;
        `endif
        `ifdef SIM_ROM
            $readmemh("./rtl/rv32i_inst.rom", inst_rom);
        `endif
    end
endmodule
