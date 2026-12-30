`timescale 1ns / 1ps

module rv32i_pc (
    input  logic        clk,
    input  logic        rst_n,
    // imm_ext에서 오는 값
    input  logic [31:0] imm_ext,

    // control unit에서 오는 branch 신호
    input logic branch,

    // datapath에서 rs1,rs2,funct3 비교 후 오는 신호
    input logic b_taken,
    output logic [31:0] PC
);
    // 4 증가 ALU 에서 나오는 pc
    logic [31:0] pc_4;

    // imm 증가 ALU 에서 나오는 pc
    logic [31:0] pc_imm;

    // mux에서 나오는 pc
    logic [31:0] pc_mux;

    // mux 신호를 선택하는 selector
    logic mux_sel;

    PC_REG U_PC_REG (
        .clk   (clk),
        .rst_n (rst_n),
        .pc_in (pc_mux),  // current pc
        .pc_out(PC)   // next pc
    );

    // PC 값을 4증가시키는 ALU
    PC_ALU U_PC_ALU_4 (
        .in1          (32'd4),
        .in2          (PC),
        .pc_alu_result(pc_4)
    );

    // PC 값을 Imm_ext 만큼 증가시키는 ALU
    PC_ALU U_PC_ALU_Imm_ext (
        .in1          (imm_ext),
        .in2          (PC),
        .pc_alu_result(pc_imm)
    );

    // pc_4와 pc_imm을 선택하는 MUX
    assign mux_sel = branch && b_taken;
    mux_2x1 U_PC_MUX (
        .sel(mux_sel),
        .in0(pc_4),
        .in1(pc_imm),
        .out(pc_mux)
    );
endmodule

// PC 값을 저장하는 Register
module PC_REG (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] pc_in,  // next pc
    output logic [31:0] pc_out  // current pc
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc_out <= 32'd0;
        end else begin
            pc_out <= pc_in;
        end
    end
endmodule

// PC 값을 변화시키기 위한 ALU
module PC_ALU (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    output logic [31:0] pc_alu_result
);
    assign pc_alu_result = in1 + in2;
endmodule
