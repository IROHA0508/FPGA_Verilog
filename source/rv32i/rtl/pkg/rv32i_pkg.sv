package rv32i_pkg;
    `define VCS
    `define SIM_ROM
    `define SIGNAL_DEBUG   // control unit 의 *_dbg 파형 신호 켜기

    // OP Code
    typedef enum logic [6:0] {
        OP_RTYPE  = 7'b011_0011,
        OP_BTYPE  = 7'b110_0011,
        OP_STYPE  = 7'b010_0011,
        OP_ILTYPE = 7'b000_0011,
        OP_ITYPE  = 7'b001_0011,
        OP_ULTYPE = 7'b011_0111,
        OP_UATYPE = 7'b001_0111,
        OP_JTYPE  = 7'b110_1111,
        OP_JLTYPE = 7'b110_0111
    } opcode_e;

    // R Type instruction, I Type instruction
    typedef enum logic [3:0] {
        ADD  = 4'b0_000,
        SUB  = 4'b1_000,
        XOR  = 4'b0_100,
        OR   = 4'b0_110,
        AND  = 4'b0_111,
        SLL  = 4'b0_001,
        SRL  = 4'b0_101,
        SRA  = 4'b1_101,
        SLT  = 4'b0_010,
        SLTU = 4'b0_011
    } rtype_e;

    // S Type instruction
    typedef enum logic [2:0] {
        SB = 3'b000,
        SH = 3'b001,
        SW = 3'b010
    } stype_e;

    // IL Type instruction
    typedef enum logic [2:0] {
        LB  = 3'b000,
        LBU = 3'b100,
        LH  = 3'b001,
        LHU = 3'b101,
        LW  = 3'b010
    } iltype_e;

    // B Type instruction
    typedef enum logic [2:0] {
        BEQ  = 3'b000,
        BNE  = 3'b001,
        BLT = 3'b100,
        BGE = 3'b101,
        BLTU  = 3'b110,
        BGEU = 3'b111
    } btype_e;

    // Multi Cycle CPU
    // FSM enum
    typedef enum logic [2:0] {
        FETCH,
        DECODE,
        EXECUTE,
        MEM,
        WB
    } state_e;

    // ---------------- 디버그(파형 표시) 전용 타입 ----------------
    // I Type (OP-IMM) instruction : {funct7[5], funct3}
    // funct7[5] 는 SRAI 를 SRLI 와 구분할 때만 의미가 있다 (control 의 alu_control 과 같은 규칙)
    typedef enum logic [3:0] {
        ADDI  = 4'b0_000,
        SLLI  = 4'b0_001,
        SLTI  = 4'b0_010,
        SLTIU = 4'b0_011,
        XORI  = 4'b0_100,
        SRLI  = 4'b0_101,
        SRAI  = 4'b1_101,
        ORI   = 4'b0_110,
        ANDI  = 4'b0_111
    } itype_e;

    // write back mux 선택 (control unit 의 wb_src)
    typedef enum logic [2:0] {
        WB_ALU   = 3'b000,   // R/I 형 연산 결과
        WB_MEM   = 3'b001,   // load 데이터
        WB_IMM   = 3'b010,   // LUI : imm
        WB_PCIMM = 3'b011,   // AUIPC : pc + imm
        WB_PC4   = 3'b100    // JAL/JALR : pc + 4
    } wb_src_e;

    // 지금 실행 중인 명령어 이름 (RV32I 37개 + 모름)
    typedef enum logic [5:0] {
        INST_UNKNOWN,
        INST_ADD, INST_SUB, INST_XOR, INST_OR, INST_AND,
        INST_SLL, INST_SRL, INST_SRA, INST_SLT, INST_SLTU,
        INST_ADDI, INST_XORI, INST_ORI, INST_ANDI,
        INST_SLLI, INST_SRLI, INST_SRAI, INST_SLTI, INST_SLTIU,
        INST_LB, INST_LH, INST_LW, INST_LBU, INST_LHU,
        INST_SB, INST_SH, INST_SW,
        INST_BEQ, INST_BNE, INST_BLT, INST_BGE, INST_BLTU, INST_BGEU,
        INST_LUI, INST_AUIPC, INST_JAL, INST_JALR
    } inst_e;
endpackage
