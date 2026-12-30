// APB GPI Completer - 입력 동기화기(2FF) 추가판
// 레지스터 2개 : DDR (offset 0x00, CPU가 씀) , IDR (offset 0x04, 읽기 전용)
module apb_gpi (
    input  logic        PCLK,
    input  logic        PRESETn,     // 0이면 리셋
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PSEL,        // top에서 PSELx[2]를 연결 (0x2000_1000)
    input  logic        PENABLE,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    input  logic [7:0]  GPI          // 바깥 핀 (슬라이드 스위치)
);
    logic [7:0] DDR;   // 1 = 이 핀의 입력을 받음
    logic [7:0] IDR;   // 핀에서 들어온 값 (CPU는 읽기만)

    assign PREADY = 1'b1;

    // 쓰기 : CPU가 쓸 수 있는 것은 DDR 하나뿐, IDR은 입력만 받음
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)                                   DDR <= 8'h00;
        else if (PSEL && PENABLE && PWRITE && PADDR[3:2] == 2'd0)
                                                      DDR <= PWDATA[7:0];
    end

    // 핀 → 동기화기(플립플롭 2개) → IDR
    // metastable 방지
    logic [7:0] gpi_s1, gpi_s2;
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            gpi_s1 <= 8'h00;
            gpi_s2 <= 8'h00;
        end else begin
            gpi_s1 <= GPI;        // 1단 : 불안정해질 수 있는 곳
            gpi_s2 <= gpi_s1;     // 2단 : 한 클럭 동안 안정될 시간을 줌
        end
    end
    assign IDR = DDR & gpi_s2;    // DDR이 1인 비트만 통과

    // 읽기
    always_comb begin
        case (PADDR[3:2])
            2'd0:    PRDATA = {24'h0, DDR};
            2'd1:    PRDATA = {24'h0, IDR};
            default: PRDATA = 32'h0;
        endcase
    end
endmodule
