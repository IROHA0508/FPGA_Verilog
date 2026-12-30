`timescale 1ns / 1ps

module rv32i_ALU
    import rv32i_pkg::*;
(
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    input  logic [ 3:0] alu_control,
    output logic [31:0] alu_result
);

    // R Type
    always_comb begin
        alu_result = 32'd0;
        case (alu_control)
            ADD: begin
                alu_result = in1 + in2;
            end
            SUB: begin
                alu_result = in1 - in2;
            end
            XOR: begin
                alu_result = in1 ^ in2;
            end
            OR: begin
                alu_result = in1 | in2;
            end
            AND: begin
                alu_result = in1 & in2;
            end
            SLL: begin
                alu_result = in1 << in2[4:0];
            end
            SLT: begin
                alu_result = ($signed(in1) < $signed(in2)) ? 32'd1 : 32'd0;
            end
            SLTU: begin
                alu_result = (in1 < in2) ? 32'd1 : 32'd0;
            end
            SRL: begin
                alu_result = in1 >> in2[4:0];
            end
            SRA: begin
                alu_result = $signed(in1) >>> in2[4:0];
            end
        endcase
    end
endmodule
