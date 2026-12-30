`timescale 1ns / 1ps
import rv32i_pkg::*;
module rv32i_datapath (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] inst,
    input  logic        rf_we,        // from control unit
    input logic branch,
    input logic jal,
    input logic jalr,
    input  logic [ 3:0] alu_control,
    input  logic [ 2:0] wb_src,
    input  logic [31:0] data_rdata,   // from data memory
    input  logic        alu_src,
    output logic [31:0] pc,
    output logic [31:0] data_addr,    // to data memory
    output logic [31:0] data_wdata,    // to data memory

    //Multi Cycle CPU
    input logic pc_en       // FETCH PC Contol
);
    // logic [31:0] RD1, RD2, alu_result, imm_ext, alu_src_mux, wb_mux;
    logic [31:0] alu_src_mux, wb_mux;
    logic [31:0] pc_imm, pc_4;
    logic b_taken;

    // Multi Cycle CPU
    logic [31:0] RD1_in, RD1_out;
    logic [31:0] RD2_in, RD2_out;   // Register File
    logic [31:0] imm_ext_in, imm_ext_out;
    logic [31:0] alu_result_in, alu_result_out;
    logic [31:0] exRD2_out;   // Execute File
    logic [31:0] data_rdata_out;


    // datapath to data memory
    assign data_addr  = alu_result_out;
    assign data_wdata = exRD2_out;

    // =============================================================
    // Instruction decode
    register_file U_REG_FILE (
        .clk  (clk),
        .rst_n(rst_n),  // for vcs rst_n active low
        .rf_we(rf_we),  // Register file write enable
        .RA1  (inst[19:15]),  // Register source1 Address : RS1
        .RA2  (inst[24:20]),  // Register source2 Address : RS2
        .WA   (inst[11:7]),  // Register Destination Address : RD
        .WD   (wb_mux), // write back data from alu
        .RD1  (RD1_in),  // output RD1 data
        .RD2  (RD2_in)   // output RD2 data
    );

    // Multi Cycle CPU
    register U_DEC_RD1 (
        .clk(clk),
        .rst_n(rst_n),
        .reg_in(RD1_in),
        .reg_out(RD1_out)
    );

    // Multi Cycle CPU
    register U_DEC_RD2(
        .clk(clk),
        .rst_n(rst_n),
        .reg_in(RD2_in),
        .reg_out(RD2_out)
    );

    imm_extends U_IMM_EXT (
        .inst   (inst),
        .imm_ext(imm_ext_in)
    );

    // Multi Cycle CPU
    register U_DEC_Imm(
        .clk(clk),
        .rst_n(rst_n),
        .reg_in(imm_ext_in),
        .reg_out(imm_ext_out)
    );
    // =============================================================
    // =============================================================
    // Execute
    mux_2x1 U_ALU_SRC_MUX (
        .sel    (alu_src),
        .in0    (RD2_out),
        .in1    (imm_ext_out),
        .mux_out(alu_src_mux)
    );

    alu U_ALU (
        .in1        (RD1_out),
        .in2        (alu_src_mux),
        .alu_control(alu_control),
        .alu_result (alu_result_in),
        .b_taken(b_taken)
    );

    // Multi Cycle CPU
    register U_EXE_ALU(
        .clk(clk),
        .rst_n(rst_n),
        .reg_in(alu_result_in),
        .reg_out(alu_result_out)
    );

    // Multi Cycle CPU
    register U_EXE_RD2(
        .clk(clk),
        .rst_n(rst_n),
        .reg_in(RD2_out),   //from DEC RD2
        .reg_out(exRD2_out)
    );

    // Multi Cycle CPU
    register U_MEM_WB(
        .clk(clk),
        .rst_n(rst_n),
        .reg_in(data_rdata),   //from DEC RD2
        .reg_out(data_rdata_out)
    );

    // =============================================================
    mux_wb U_MUX_WB (
        .sel    (wb_src),
        .in0    (alu_result_in),
        .in1    (data_rdata_out),
        .in2    (imm_ext_out),      // LUI
        .in3    (pc_imm),       // AUIPC
        .in4    (pc_4),         // JAL / JALR
        .mux_out(wb_mux)
    );

    program_counter U_PC (
        .clk(clk),
        .rst_n(rst_n),
        .b_taken(b_taken),
        .branch(branch),
        .jal(jal),
        .jalr(jalr),
        // [강사님 코드에 맞춤 ④] PC 계산은 DEC 레지스터 앞(조합 출력) 값을 사용
        .imm_ext(imm_ext_in),   // imm_extends 출력 (U_DEC_Imm 앞)
        .rd1(RD1_in),           // register file RD1 출력 (U_DEC_RD1 앞)
        .pc_imm (pc_imm),
        .pc_4 (pc_4),
        .pc (pc),

        // Multi Cycle CPU
        .enable(pc_en)
    );
endmodule

module register_file (
    input  logic        clk,
    input logic rst_n,
    input  logic        rf_we,  // Register file write enable
    input  logic [ 4:0] RA1,    // Register source1 Address : RS1
    input  logic [ 4:0] RA2,    // Register source2 Address : RS2
    input  logic [ 4:0] WA,     // Register Destination Address : RD
    input  logic [31:0] WD,
    output logic [31:0] RD1,    // output RS1 data
    output logic [31:0] RD2     // output RS2 data
);
    logic [31:0] register_file[1:31];

    `ifdef SIM_DEBUG
        `ifdef VIVADO
            // simulation
            integer i;
            initial begin
                // init register_file
                for (i = 1; i < 32; i = i + 1) begin
                    register_file[i] = i;
                end
            end
        `endif
    `endif

    always_ff @(posedge clk) begin
        // [강사님 코드에 맞춤 ⑤] 리셋 때 x1~x31 = 1~31 초기화는 SIM_DEBUG 를 켰을 때만
        // (pkg 에서 SIM_DEBUG 가 꺼져 있으므로 실제로는 초기화하지 않음 → 강사님과 같음)
        `ifdef SIM_DEBUG
        `ifdef VCS
            if (!rst_n) begin
                for (int i = 1; i< 32; i++) register_file[i] <= i;
            end
            else
        `endif
        `endif
        if (rf_we && (WA != 5'd0)) begin
                register_file[WA] <= WD;
        end
    end

    // output combination logic
    assign RD1 = (RA1) ? register_file[RA1] : 32'd0;
    assign RD2 = (RA2) ? register_file[RA2] : 32'd0;

    // // simulation
    // integer i;
    // initial begin
    //     // init register_file
    //     for (i = 1; i < 32; i = i + 1) begin
    //         register_file[i] = i;
    //     end
    // end
endmodule

module alu (
    input  logic [31:0] in1,        //rs1
    input  logic [31:0] in2,        //rs2
    input  logic [ 3:0] alu_control,
    output logic [31:0] alu_result,
    output logic b_taken
);

    always_comb begin
        alu_result = 32'd0;
        case (alu_control)
            // funct7[5] : funct3
            ADD: begin  // ADD
                alu_result = in1 + in2;
            end
            SUB: begin  // SUB
                alu_result = in1 - in2;
            end
            XOR: begin  // XOR
                alu_result = in1 ^ in2;
            end
            OR: begin  // OR
                alu_result = in1 | in2;
            end
            AND: begin  // AND
                alu_result = in1 & in2;
            end
            SLL: begin  // SLL
                alu_result = in1 << in2[4:0];
            end
            SRL: begin  // SRL
                alu_result = in1 >> in2[4:0];
            end
            SRA: begin  // SRA
                alu_result = $signed(in1) >>> in2[4:0];
            end
            SLT: begin  // SLT
                alu_result = ($signed(in1) < $signed(in2)) ? 32'd1 : 32'd0;
            end
            SLTU: begin  // SLTU
                alu_result = (in1 < in2) ? 32'd1 : 32'd0;
            end
            default: begin
                alu_result = 32'd0;
            end
        endcase
    end

    // B Type Instruction
    always_comb begin
        b_taken = 1'b0;
        case(alu_control[2:0])
            BEQ : begin
                if (in1 == in2) b_taken = 1'b1;
                else            b_taken = 1'b0;
            end
            BNE : begin
                if (in1 != in2) b_taken = 1'b1;
                else            b_taken = 1'b0;
            end
            BLT : begin
                if ($signed(in1) < $signed(in2)) b_taken = 1'b1;
                else            b_taken = 1'b0;
            end
            BGE : begin
                if ($signed(in1) >= $signed(in2)) b_taken = 1'b1;
                else            b_taken = 1'b0;
            end
            BLTU : begin
                if (in1 < in2) b_taken = 1'b1;
                else            b_taken = 1'b0;
            end
            BGEU: begin
                if (in1 >= in2) b_taken = 1'b1;
                else            b_taken = 1'b0;
            end
        endcase
    end
endmodule

module imm_extends (
    input  logic [31:0] inst,
    output logic [31:0] imm_ext
);
    always_comb begin
        imm_ext = 32'd0;
        case (inst[6:0])
            OP_STYPE: begin
                imm_ext = {{20{inst[31]}}, inst[31:25], inst[11:7]};
            end
            OP_ILTYPE, OP_ITYPE, OP_JLTYPE: begin
                imm_ext = {{20{inst[31]}}, inst[31:20]};
            end
            OP_BTYPE : begin
                imm_ext = {{20{inst[31]}}, inst[7], inst[30:25], inst[11:8], 1'b0};
            end
            OP_ULTYPE, OP_UATYPE: begin
                imm_ext = {inst[31:12], 12'b0};
            end
            OP_JTYPE: begin
                imm_ext = {
                    {11{inst[31]}},
                    inst[31],
                    inst[19:12],
                    inst[20],
                    inst[30:21],
                    1'b0
                };
            end
        endcase
    end
endmodule

// Multi Cycle CPU에서 사용하기 위한 Register
module register(
    input logic clk,
    input logic rst_n,
    input logic [31:0] reg_in,
    output logic [31:0] reg_out
);
    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) reg_out <= 32'b0;
        else reg_out <= reg_in;
    end
endmodule

module mux_2x1 (
    input  logic        sel,
    input  logic [31:0] in0,
    input  logic [31:0] in1,
    output logic [31:0] mux_out
);
    assign mux_out = sel ? in1 : in0;
endmodule

module mux_wb (
    input  logic [ 2:0] sel,
    input  logic [31:0] in0,
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    input  logic [31:0] in3,
    input  logic [31:0] in4,
    output logic [31:0] mux_out
);

    always_comb begin
        mux_out = 32'd0;
        case (sel)
            3'b000: mux_out = in0;
            3'b001: mux_out = in1;
            3'b010: mux_out = in2;
            3'b011: mux_out = in3;
            3'b100: mux_out = in4;
        endcase
    end
endmodule

module program_counter (
    input  logic        clk,
    input  logic        rst_n,
    input logic b_taken,    // compared result from ALU
    input logic branch,     // B-type from control unit
    input logic [31:0] imm_ext,
    input logic [31:0] rd1,
    input logic jal,
    input logic jalr,
    output logic [31:0] pc_imm,
    output logic [31:0] pc_4,
    output logic [31:0] pc,

    // Multi Cycle CPU
    input logic enable      // FETCH pc next output enable
);

    logic [31:0] pc_next_in, pc_next_out, pc_jalr;
    logic [31:0] pc_target;

    mux_2x1 U_PC_JALR_MUX(
        .sel(jalr),
        .in0(pc),
        .in1(rd1),
        .mux_out(pc_jalr)
    );

    pc_alu U_PC_ALU_IMM (
        .in1      (pc_jalr),
        .in2      (imm_ext),
        .pc_result(pc_imm)
    );

    pc_alu U_PC_ALU_4 (
        .in1      (pc),
        .in2      (32'd4),
        .pc_result(pc_4)
    );

    assign pc_target = jalr ? {pc_imm[31:1], 1'b0} : pc_imm;
    mux_2x1 U_PC_SRC_MUX(
        .sel(jal | (b_taken && branch)),
        .in0(pc_4),
        // .in1(pc_imm),
        .in1(pc_target),
        .mux_out(pc_next_in)
    );

    // Multi Cycle CPU
    register EXE_PC_NEXT(
        .clk(clk),
        .rst_n(rst_n),
        .reg_in(pc_next_in),   //from DEC RD2
        .reg_out(pc_next_out)
    );

    register_pc U_PC (
        .clk (clk),
        .rst_n (rst_n),
        .enable(enable),
        .pc_d(pc_next_out),  // next_pc
        .pc_q(pc)           // current_pc
    );
endmodule

module register_pc (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] pc_d,  // next_pc

    // Multi Cycle CPU
    input logic enable,

    output logic [31:0] pc_q   // current_pc
);
    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) pc_q <= 0;
        else if (enable) pc_q <= pc_d;
    end
endmodule

module pc_alu (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    output logic [31:0] pc_result
);

    assign pc_result = in1 + in2;
endmodule
