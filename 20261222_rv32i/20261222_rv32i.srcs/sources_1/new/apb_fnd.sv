`timescale 1ns / 1ps

module apb_fnd (
    input  logic        PCLK,
    input  logic        PRESETn,  // 0이면 리셋
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PSEL,     // top에서 PSELx[4]을 연결 (0x2000_3000)
    input  logic        PENABLE,
    output logic [31:0] PRDATA,
    output logic        PREADY,

    // fnd 입출력
    output logic [3:0] fnd_com,
    output logic [7:0] fnd_font
);
    // 0 : FND 표시 안함 
    // 1 : FND 표시
    logic CTR;

	logic [3:0] w_fnd_com;
	assign fnd_com = CTR ? w_fnd_com : 4'b1111;

    // BCD에 들어갈 데이터
    logic [15:0] ODR;

    assign PREADY = 1'b1;

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            CTR <= 1'b0;
            ODR <= 16'b0;

			// 값 쓰기
        end else if (PSEL && PENABLE && PWRITE) begin
			case(PADDR[3:2])
				// CTR
				2'd00 : CTR <= PWDATA[0];
				// ODR
				2'd01 : ODR <= PWDATA[15:0];
			endcase
        end
    end

	// 읽기
	always_comb begin 
		PRDATA = 32'd0;
		case(PADDR[3:2]) 
			// CTR
			2'd00 : PRDATA = {31'd0, CTR};
			// ODR
			2'd01 : PRDATA = {16'd0, ODR};
		endcase
	end

    // 기존 부품 재사용 : digit_splitter만 빼고 나머지 그대로
    logic       w_clk_800hz;
    logic [1:0] w_sel;
    logic [3:0] w_digit;

    clk_div_800hz U_CLK_DIV (
        .clk        (PCLK),
        .reset      (~PRESETn),
        .o_clk_800hz(w_clk_800hz)
    );
    counter_4 U_CNT (
        .clk   (w_clk_800hz),
        .reset (~PRESETn),
        .ds_sel(w_sel)
    );

    decoder_2x4 U_DEC (
        .ds_sel (w_sel),
        .fnd_com(w_fnd_com)
    );
    mux_4x1 U_MUX (
        .sel    (w_sel),
        .in0    (ODR[3:0]),
        .in1    (ODR[7:4]),
        .in2    (ODR[11:8]),
        .in3    (ODR[15:12]),
        .mux_out(w_digit)
    );
    bcd U_BCD (
        .bin     (w_digit),
        .fnd_font(fnd_font)
    );
endmodule

// FND Controller 에서 가져옴
module clk_div_800hz (
    input  logic clk,
    input  logic reset,
    output logic o_clk_800hz
);

    //reg [15:0] counter_reg;
    logic [$clog2(62500)-1:0] counter_reg;

    // 상승 엣지 posedge: 0 → 1 상승 경계부분 (rising)
    // 하강 엣지 negedge: 1 → 0 하락 경계부분 (falling)
    // * 반 clock이 필요한 경우 제외하고 모두 상승 edge 기준으로 설계할 것.
    always @(posedge clk) begin
        // reset 상태, reset == 1'b1과 등가
        if (reset) begin
            counter_reg <= 16'd0;
            o_clk_800hz <= 1'b0;
        end else begin
            counter_reg <= counter_reg + 1;
            if (counter_reg == (62_500 - 1)) begin  // synthesis에 '_' 영향 X
                counter_reg <= 16'd0;  // count 0 초기화
                o_clk_800hz <= ~o_clk_800hz;  // clock 반전
            end
        end
    end

endmodule


module counter_4 (
    input  logic       clk,
    input  logic       reset,
    output logic [1:0] ds_sel
);

    // 출력 유지 위해 reg 자료형 사용 (wire 유지 안 됨, 연결용)
    logic [1:0] counter_reg;

    assign ds_sel = counter_reg;

    // 1. reset → 상승 edge (1이면) → counter 초기화
    // 2. clock의 상승 edge가 올 때마다 counter 1씩 증가
    always @(posedge clk, posedge reset) begin  // 반대의 경우 negedge
        // reset == 1'b1과 등가
        if (reset) begin
            counter_reg <= 2'b00;    // '00'을 counter_reg로 출력 할당, '<=' 의미: ??
            // Operation 진행 (상승 edge & !reset)
        end else begin
            counter_reg <= counter_reg + 1;
        end

    end
endmodule

module decoder_2x4 (
    input  logic [1:0] ds_sel,
    output logic [3:0] fnd_com
);
    always @(ds_sel) begin
        case (ds_sel)
		// 0 : 켜짐 1 : 꺼짐
            2'b00: fnd_com = 4'b1110;
            2'b01: fnd_com = 4'b1101;
            2'b10: fnd_com = 4'b1011;
            2'b11: fnd_com = 4'b0111;
        endcase
    end

endmodule

// muxer는 항상 selection bit 필요
module mux_4x1 (
    input  logic [1:0] sel,
    input  logic [3:0] in0,
    input  logic [3:0] in1,
    input  logic [3:0] in2,
    input  logic [3:0] in3,
    output logic [3:0] mux_out
);

    // 합성기에 따라 예외처리될 수 있으므로 sel만 넣지말고 다른 input들도 넣어준다.
    always @(*) begin  // 'always @ (sel, in0, in1, in2, in3) begin'과 동일
        // case 조건문을 통해 Muxer의 동작 기술
        case (sel)
            2'b00: mux_out = in0;
            2'b01: mux_out = in1;
            2'b10: mux_out = in2;
            2'b11: mux_out = in3;
            default:
            mux_out = in0;  // full case여서 default 안 넣어도 됨
        endcase
    end

endmodule

module bcd (
    input  logic [3:0] bin,
    output logic [7:0] fnd_font
);

    // 똑똑하면 assign문 써도 됨
    always @(bin) begin
        case (bin)  // 감시 대상 bin
            4'b0000: fnd_font = 8'hc0;
            4'b0001: fnd_font = 8'hf9;
            4'b0010: fnd_font = 8'ha4;
            4'b0011: fnd_font = 8'hb0;
            4'b0100: fnd_font = 8'h99;
            4'b0101: fnd_font = 8'h92;
            4'b0110: fnd_font = 8'h82;
            4'b0111: fnd_font = 8'hf8;
            4'b1000: fnd_font = 8'h80;
            4'b1001: fnd_font = 8'h90;
            4'b1010: fnd_font = 8'h88;
            4'b1011: fnd_font = 8'h83;
            4'b1100: fnd_font = 8'hc6;
            4'b1101: fnd_font = 8'ha1;
            4'b1110: fnd_font = 8'h86;
            4'b1111: fnd_font = 8'h8e;
            default: fnd_font = 8'hff;
        endcase
    end

endmodule
