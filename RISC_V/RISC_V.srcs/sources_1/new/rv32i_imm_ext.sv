`timescale 1ns / 1ps
module rv32i_imm_ext
    import rv32i_pkg::*;
(
    input  logic [31:0] inst,
    output logic [31:0] imm_ext
);

    always_comb begin
        imm_ext = 32'b0;
        // opcode = inst[6:0]
        case (inst[6:0])
            OP_BTYPE: begin
                imm_ext = {
                    {19{inst[31]}},
                    inst[31],
                    inst[7],
                    inst[30:25],
                    inst[11:8],
                    1'b0
                };
            end
        endcase
    end
endmodule
