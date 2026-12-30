`timescale 1ns / 1ps
module rv32i_register_file (
    // clk, rst
    input logic clk,
    input logic rst_n,

    // from Control Unit
    input logic reg_write,

    // from Instruction Memory
    input logic [ 4:0] rs1,
    input logic [ 4:0] rs2,
    input logic [ 4:0] rd,

    // After ALU
    input logic [31:0] write_data,

    // register file output
    output logic [31:0] rs1_data,
    output logic [31:0] rs2_data
);

    // 레지스터는 1개가 32비트, 총 31개 생성
    // x0 레지스터는 항상 0로 할당
    logic [31:0] register [1:31];

    // 주소에 맞게 레지스터 값 출력
    // x0은 따로 0으로 출력해야함
    assign rs1_data = (rs1 == 5'd0) ? 32'd0 : register[rs1];
    assign rs2_data = (rs2 == 5'd0) ? 32'd0 : register[rs2];

    // Reset
    always_ff @(posedge clk or negedge rst_n) begin 
        if (!rst_n) begin 
            // x[i] 레지스터에 i로 초기화
            for (int i = 1; i < 32; i++) register[i] <= i;

            // reg_write 신호가 있고 AND rd != 0이면 작성
            // rd = 0이면 x0이라 작성 안해야함
        end else if(reg_write && (rd != 0) ) begin
            register[rd] <= write_data;
        end
    end
endmodule
