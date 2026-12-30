`timescale 1ns / 1ps

module rv32i_control_unit
    import rv32i_pkg::*;
(
    // input  logic       clk,
    // input  logic       rst_n,
    input  logic [6:0] funct7,
    input  logic [2:0] funct3,
    input  logic [6:0] opcode,
    output logic       reg_write,
    output logic [3:0] alu_control,
    output logic       branch
);

    // always_ff @(posedge clk or negedge rst_n) begin
    //     if (!rst_n) begin

    //     end else begin

    //     end
    // end

    always_comb begin
        // DEFAULT VALUE
        reg_write   = 1'b0;
        branch      = 1'b0;
        alu_control = 4'b0;
        case (opcode)
            // R type OPCODE : 011_0011
            OP_RTYPE: begin
                reg_write   = 1'b1;
                alu_control = {funct7[5], funct3};
            end
            // I type OPCODE : 001_0011
            OP_ITYPE: begin
                reg_write   = 1'b1;
                alu_control = {funct7[5], funct3};
            end
            // S type OPCODE : 010_0011
            OP_STYPE: begin
                reg_write   = 1'b0;
                alu_control = {funct7[5], funct3};
            end
            // B type OPCODE : 110_0011
            OP_BTYPE: begin
                reg_write   = 1'b0;
                branch      = 1'b1;
                alu_control = ADD;
            end
            // J type OPCODE : 110_1111
            OP_JTYPE: begin
                reg_write   = 1'b1;
                alu_control = {funct7[5], funct3};
            end
        endcase
    end
endmodule
