// APB GPO COMPLETER
// 레지스터 2개 : DDR (offset 0x00) , ODR (offset 0x04)
module apb_gpo (
    input  logic        PCLK,
    input  logic        PRESETn,      // 0이면 리셋
    // APB Completer 쪽 포트
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PSEL,        // top에서 PSELx[1]을 연결
    input  logic        PENABLE,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    // 바깥 핀
    output logic [7:0]  GPO
);
    logic [7:0] DDR;   // 1 = 이 핀을 출력으로 사용
    logic [7:0] ODR;   // 출력할 값

    assign PREADY = 1'b1;                       // 기다릴 일이 없음

    // 쓰기 : PSEL, PENABLE, PWRITE가 모두 1인 클럭 엣지에 저장
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            DDR <= 8'h00;                       // 리셋 직후 모든 핀 Z
            ODR <= 8'h00;
        end else if (PSEL && PENABLE && PWRITE) begin
            case (PADDR[3:2])
                2'd0: DDR <= PWDATA[7:0];
                2'd1: ODR <= PWDATA[7:0];
                default: ;
            endcase
        end
    end

    // 읽기 : 주소가 가리키는 레지스터를 그대로 돌려줌
    always_comb begin
        case (PADDR[3:2])
            2'd0:    PRDATA = {24'h0, DDR};
            2'd1:    PRDATA = {24'h0, ODR};
            default: PRDATA = 32'h0;
        endcase
    end

    // 핀마다 삼상 버퍼 하나
    genvar i;
    generate
        for (i = 0; i < 8; i++) begin : g_tri
            assign GPO[i] = DDR[i] ? ODR[i] : 1'bz;
        end
    endgenerate
endmodule