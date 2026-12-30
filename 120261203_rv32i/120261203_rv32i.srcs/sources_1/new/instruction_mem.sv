`timescale 1ns / 1ps

module instruction_mem (
    input  logic [31:0] inst_addr,
    output logic [31:0] inst
);

    // word align
    logic [31:0] inst_rom[0:15];
    assign inst = inst_rom[inst_addr[31:2]];

    // simulation
    initial begin 
        // ADD x7 = x5 + x6
        inst_rom[0] = 32'h006283b3;
        // SUB x8 = x5 - x6
        inst_rom[1] = 32'h40628433;
        // XOR x8 = x5 ^ x6
        inst_rom[2] = 32'h008144B3;
        // XOR x10 = x1 ^ x31
        inst_rom[3] = 32'h01f09533;
        inst_rom[4] = 32'h404555b3;
        inst_rom[5] = 32'h40225633;
        
        // S type
        // M[x3 + 9] =  x11
        inst_rom[6] = 32'h00B1A4A3;

        // IL type
        //rd = M[rs1 + imm][31:0]
        inst_rom[7] = 32'h0091A603;
    end
endmodule
