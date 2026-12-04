`timescale 1ns / 1ps
module rv32i_control_unit
    import rv32i_pkg::*;
(
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
    output logic       rf_we,
    output logic       alu_src,      // control alu source in 1
    output logic [3:0] alu_control,
    output logic [2:0] itype,        // instruction type
    output logic       data_we       // data memory write enable
);

`ifdef SIM_DEBUG
    opcode_e opcode_dbg;
    rtype_e  rtype_dbg;
    stype_e  stype_dbg;
    assign opcode_dbg = opcode_e'(opcode);
    assign rtype_dbg  = rtype_e'(alu_control);
    assign stype_dbg  = stype_e'(funct3);
`endif

    always_comb begin
        rf_we       = 1'b0;
        alu_control = 4'b0_000;
        alu_src     = 1'b0;
        itype       = 3'b000;
        data_we     = 1'b0;
        case (opcode)
            OP_RTYPE: begin
                rf_we       = 1'b1;
                alu_control = {funct7[5], funct3};
                alu_src     = 1'b0;
                itype       = 3'b000;
                data_we     = 1'b0;
            end
            OP_STYPE: begin
                rf_we       = 1'b0;
                alu_control = ADD;
                alu_src     = 1'b1;
                itype       = funct3;  // Sb, SH, SW
                data_we     = 1'b1;
            end
        endcase
    end
endmodule
