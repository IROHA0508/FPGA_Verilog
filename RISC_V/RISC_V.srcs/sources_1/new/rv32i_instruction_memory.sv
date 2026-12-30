`timescale 1ns / 1ps

module rv32i_instruction_memory #(
    parameter MEM_FILE = "rtype.mem"
) 
(
    // rv32에서는 레지스터와 PC 폭이 모두 32로 정함
    input  logic [31:0] inst_addr,
    output logic [31:0] inst
);

    // Instruction은 1개가 32bit
    // 총 128개의 Instruction을 담을 수 있다고 가정
    logic [31:0] inst_mem[0:127];

	// PC 값은 4씩 증가하니까 맨 하위 2비트는 항상 0;
	assign inst = inst_mem[inst_addr[31:2]];

    `ifndef SYNTHESIS
        // 시뮬레이션용
        initial begin
            for (int i = 0; i < 128; i++) inst_mem[i] = 32'h0000_0013;  // 전부 nop으로
            $readmemh(MEM_FILE, inst_mem);                            // 앞부분을 파일로 덮어씀
        end
    `endif
endmodule
