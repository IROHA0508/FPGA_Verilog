`timescale 1ns / 1ps
module rv32i_control_unit
    import rv32i_pkg::*;
(
    // Multi Cycle CPU
    // FSM을 위해서 clk, rst 추가
    input logic clk,
    input logic rst_n,

    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
    output logic       rf_we,
    output logic       branch,
    output logic jal,        // jump and link
    output logic jalr,       // jump and link register
    output logic       alu_src,      // control alu source in 1
    output logic [3:0] alu_control,
    output logic [2:0] wb_src,
    output logic [2:0] itype,        // instruction type
    // output logic       data_we,       // data memory write enable

    // Multi Cycle CPU
    output logic pc_en,

    // APB
    input logic READY,      // from APB requester
    output logic wreq,      // to APB requester
    output logic rreq       // to APB requester
);

`ifdef SIGNAL_DEBUG
    // ---- 기존 ----
    opcode_e opcode_dbg;
    rtype_e  rtype_dbg;
    stype_e  stype_dbg;
    iltype_e iltype_dbg;
    btype_e  btype_dbg;

    assign opcode_dbg = opcode_e'(opcode);
    assign rtype_dbg  = rtype_e'(alu_control);
    assign stype_dbg  = stype_e'(funct3);
    assign iltype_dbg = iltype_e'(funct3);
    assign btype_dbg  = btype_e'(funct3);

    // ---- 추가 ----
    itype_e  itype_dbg;      // OP-IMM : ADDI, SLTI, ... SRAI
    wb_src_e wb_src_dbg;     // write back 으로 무엇을 고르는지
    inst_e   inst_dbg;       // 현재 명령어 이름 하나로 보기

    assign itype_dbg  = itype_e'(alu_control);   // OP-IMM 일 때 alu_control = {funct7[5] or 0, funct3}
    assign wb_src_dbg = wb_src_e'(wb_src);

    always_comb begin
        inst_dbg = INST_UNKNOWN;
        case (opcode)
            OP_RTYPE: begin
                case ({funct7[5], funct3})
                    ADD : inst_dbg = INST_ADD;
                    SUB : inst_dbg = INST_SUB;
                    XOR : inst_dbg = INST_XOR;
                    OR  : inst_dbg = INST_OR;
                    AND : inst_dbg = INST_AND;
                    SLL : inst_dbg = INST_SLL;
                    SRL : inst_dbg = INST_SRL;
                    SRA : inst_dbg = INST_SRA;
                    SLT : inst_dbg = INST_SLT;
                    SLTU: inst_dbg = INST_SLTU;
                    default: inst_dbg = INST_UNKNOWN;
                endcase
            end
            OP_ITYPE: begin
                case (funct3)
                    3'b000: inst_dbg = INST_ADDI;
                    3'b010: inst_dbg = INST_SLTI;
                    3'b011: inst_dbg = INST_SLTIU;
                    3'b100: inst_dbg = INST_XORI;
                    3'b110: inst_dbg = INST_ORI;
                    3'b111: inst_dbg = INST_ANDI;
                    3'b001: inst_dbg = INST_SLLI;
                    3'b101: begin
                        if (funct7[5]) inst_dbg = INST_SRAI;
                        else           inst_dbg = INST_SRLI;
                    end
                endcase
            end
            OP_ILTYPE: begin
                case (funct3)
                    LB : inst_dbg = INST_LB;
                    LH : inst_dbg = INST_LH;
                    LW : inst_dbg = INST_LW;
                    LBU: inst_dbg = INST_LBU;
                    LHU: inst_dbg = INST_LHU;
                    default: inst_dbg = INST_UNKNOWN;
                endcase
            end
            OP_STYPE: begin
                case (funct3)
                    SB: inst_dbg = INST_SB;
                    SH: inst_dbg = INST_SH;
                    SW: inst_dbg = INST_SW;
                    default: inst_dbg = INST_UNKNOWN;
                endcase
            end
            OP_BTYPE: begin
                case (funct3)
                    BEQ : inst_dbg = INST_BEQ;
                    BNE : inst_dbg = INST_BNE;
                    BLT : inst_dbg = INST_BLT;
                    BGE : inst_dbg = INST_BGE;
                    BLTU: inst_dbg = INST_BLTU;
                    BGEU: inst_dbg = INST_BGEU;
                    default: inst_dbg = INST_UNKNOWN;
                endcase
            end
            OP_ULTYPE: inst_dbg = INST_LUI;
            OP_UATYPE: inst_dbg = INST_AUIPC;
            OP_JTYPE : inst_dbg = INST_JAL;
            OP_JLTYPE: inst_dbg = INST_JALR;
            default  : inst_dbg = INST_UNKNOWN;
        endcase
    end
`endif

    // Multi Cycle CPU
    state_e c_state;
    state_e n_state;

    // Update State
    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) c_state <= FETCH;
        else     c_state <= n_state;
    end

    // [강사님 코드에 맞춤 ①] 다음 상태(n_state)만 정하는 always_comb 를 따로 분리
    always_comb begin
        n_state = c_state;
        case (c_state)
            FETCH  : n_state = DECODE;
            DECODE : n_state = EXECUTE;
            EXECUTE: begin
                // S형, IL형만 MEM 으로 가고 나머지(모르는 opcode 포함)는 전부 FETCH
                if ((opcode == OP_STYPE) || (opcode == OP_ILTYPE)) n_state = MEM;
                else                                               n_state = FETCH;
            end
            MEM: begin
                // APB requester 가 READY 를 줄 때까지 MEM 에서 기다림
                if (READY) begin
                    if (opcode == OP_ILTYPE) n_state = WB;
                    else                     n_state = FETCH;
                end
            end
            WB     : n_state = FETCH;
            default: n_state = FETCH;
        endcase
    end

    // 출력값 결정 (상태별 제어 신호만)
    always_comb begin
        // Initialize
        pc_en = 0;
        rf_we = 0;
        branch = 0;
        jal = 0;
        jalr = 0;
        alu_src = 0;
        alu_control = 0;
        wb_src = 0;
        itype = 0;
        wreq = 0;
        rreq = 0;

        case(c_state)
            FETCH : begin
                pc_en = 1;
            end
            DECODE : begin
                pc_en = 0;
            end
            EXECUTE : begin
                pc_en = 0;
                case(opcode)
                    OP_RTYPE: begin
                        rf_we       = 1'b1;
                        alu_control = {funct7[5], funct3};
                        alu_src     = 1'b0;
                        wb_src      = 3'b000;
                    end
                    OP_STYPE: begin
                        rf_we       = 1'b0;
                        alu_control = ADD;
                        alu_src     = 1'b1;
                        itype       = funct3;  // SB, SH, SW
                    end
                    OP_ILTYPE: begin
                        // 강사님 코드는 여기서 rf_we = 1 (WB 에서 다시 써서 결과는 같음)
                        // 쓸모없는 쓰기를 막으려고 0 그대로 둠
                        rf_we       = 1'b0;
                        alu_control = ADD;
                        alu_src     = 1'b1;
                        wb_src      = 3'b001;
                        itype       = funct3;  // LB, LBU, LH, LHU, LW
                    end
                    OP_ITYPE: begin
                        rf_we  = 1'b1;
                        if (funct3 != 3'b101) alu_control = {1'b0, funct3};
                        else                  alu_control = {funct7[5], funct3};  // SRLI / SRAI
                        alu_src = 1'b1;
                        wb_src  = 3'b000;
                        itype   = funct3;
                    end
                    OP_BTYPE: begin
                        branch      = 1'b1;
                        alu_control = {1'b0, funct3};
                        alu_src     = 1'b0;
                    end
                    OP_ULTYPE, OP_UATYPE: begin
                        rf_we       = 1'b1;
                        alu_control = ADD;
                        if (opcode == OP_ULTYPE) wb_src = 3'b010;  // LUI
                        else                     wb_src = 3'b011;  // AUIPC
                    end
                    OP_JTYPE, OP_JLTYPE: begin
                        rf_we       = 1'b1;
                        jal         = 1'b1;
                        jalr        = (opcode == OP_JLTYPE);
                        alu_control = ADD;
                        wb_src      = 3'b100;
                    end
                endcase
            end
            MEM : begin
                // [강사님 코드에 맞춤 ②]
                // 주소/데이터는 requester 가 IDLE 에서 PADDR, PWDATA 로 저장하므로
                // ALU 로 주소를 계속 붙잡을 필요가 없다 → alu_src = 0, alu_control = ADD (기본값)
                itype = funct3;        // SB/SH/SW, LB/LH/LW/LBU/LHU
                // [강사님 코드에 맞춤 ③] READY 가 온 클럭에는 요청을 내림
                // (안 내리면 requester 가 ACCESS → SETUP 으로 같은 전송을 한 번 더 시작함)
                if (!READY) begin
                    if (opcode == OP_STYPE) wreq = 1'b1;  // S형 : 쓰기 요청
                    else                    rreq = 1'b1;  // IL형 : 읽기 요청
                end
            end
            WB : begin
                rf_we  = 1'b1;
                wb_src = 3'b001;       // MEM WB 레지스터(읽은 값)
                itype  = funct3;
            end
        endcase
    end
endmodule
