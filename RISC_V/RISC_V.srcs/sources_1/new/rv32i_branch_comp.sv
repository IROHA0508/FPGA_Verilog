`timescale 1ns / 1ps
module rv32i_branch_comp
    import rv32i_pkg::*;
(
    input  logic [2:0] funct3,
    input  logic [31:0] rs1_data,
    input  logic [31:0] rs2_data,
    output logic       b_taken
);

    // B Type : 비교기
    always_comb begin
        case (funct3)
            3'b000:  b_taken = (rs1_data == rs2_data);  // BEQ
            3'b001:  b_taken = (rs1_data != rs2_data);  // BNE
            3'b100:  b_taken = ($signed(rs1_data) < $signed(rs2_data));  // BLT
            3'b101:  b_taken = ($signed(rs1_data) >= $signed(rs2_data));  // BGE
            3'b110:  b_taken = (rs1_data < rs2_data);  // BLTU
            3'b111:  b_taken = (rs1_data >= rs2_data);  // BGEU
            default: b_taken = 1'b0;
        endcase
    end
endmodule
