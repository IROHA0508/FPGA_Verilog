`timescale 1ns / 1ps
// APB GPIO Completer : 핀 하나를 출력/입력 둘 다 쓰는 장치
// 레지스터 : DDR (0x00) , ODR (0x04) , IDR (0x08, 읽기 전용)
// DDR[i] = 0 → 출력 (ODR[i]를 핀으로 냄) , DDR[i] = 1 → 입력 (핀을 놓고 바깥 값을 읽음)
module apb_gpio (
    input  logic        PCLK,
    input  logic        PRESETn,  // 0이면 리셋
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PSEL,     // top에서 PSELx[3]을 연결 (0x2000_2000)
    input  logic        PENABLE,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    inout  wire  [ 7:0] GPIO      // 바깥 핀 : 나가기도, 들어오기도 함
);
    logic [7:0] DDR;   // 0 = 출력, 1 = 입력
    logic [7:0] ODR;   // 출력할 값
    logic [7:0] IDR;   // 핀에서 들어온 값 (CPU는 읽기만)
 
    assign PREADY = 1'b1;
 
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            DDR <= 8'hFF;                       // 리셋 직후 모든 핀 입력 (아무것도 몰지 않음)
            ODR <= 8'h00;
        end else if (PSEL && PENABLE && PWRITE) begin
            case (PADDR[3:2])
                2'd0: DDR <= PWDATA[7:0];
                2'd1: ODR <= PWDATA[7:0];
                default: ;                      // IDR(2)는 쓰기 무시
            endcase
        end
    end
 
    // 출력 : DDR이 0인 핀만 ODR을 내보내고, 나머지는 Z로 놓아 줌
    genvar i;
    generate
        for (i = 0; i < 8; i++) begin : g_tri
            assign GPIO[i] = DDR[i] ? 1'bz : ODR[i];
        end
    endgenerate
 
    // 입력 : 핀 → 동기화기(2FF) → IDR
    logic [7:0] gpio_s1, gpio_s2;
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            gpio_s1 <= 8'h00;
            gpio_s2 <= 8'h00;
        end else begin
            gpio_s1 <= GPIO;
            gpio_s2 <= gpio_s1;
        end
    end
    assign IDR = DDR & gpio_s2;                // 입력(DDR=1)인 비트만 통과
 
    always_comb begin
        case (PADDR[3:2])
            2'd0:    PRDATA = {24'h0, DDR};
            2'd1:    PRDATA = {24'h0, ODR};
            2'd2:    PRDATA = {24'h0, IDR};
            default: PRDATA = 32'h0;
        endcase
    end
endmodule
 