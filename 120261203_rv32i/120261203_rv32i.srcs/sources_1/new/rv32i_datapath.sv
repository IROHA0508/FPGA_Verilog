`timescale 1ns / 1ps
import rv32i_pkg::*;
module rv32i_datapath (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] inst,
    input  logic        rf_we,        // from control unit
    input logic                     branch,
    input  logic [ 3:0] alu_control,
    input  logic        wb_src,
    input  logic [31:0] data_rdata,   // from data memory
    input  logic        alu_src,
    output logic [31:0] pc,
    output logic [31:0] data_addr,    // to data memory
    output logic [31:0] data_wdata    // to data memory
);
    logic [31:0] RD1, RD2, alu_result, imm_ext, alu_src_mux, wb_mux;
    logic b_taken;

    // datapath to data memory
    assign data_addr  = alu_result;
    assign data_wdata = RD2;

    register_file U_REG_FILE (
        .clk  (clk),
        .rst(rst),
        .rf_we(rf_we),  // Register file write enable
        .RA1  (inst[19:15]),  // Register source1 Address : RS1
        .RA2  (inst[24:20]),  // Register source2 Address : RS2
        .WA   (inst[11:7]),  // Register Destination Address : RD
        .WD   (wb_mux), // write back data from alu
        .RD1  (RD1),  // output RS1 data
        .RD2  (RD2)   // output RS2 data
    );

    imm_extends U_IMM_EXT (
        .inst   (inst),
        .imm_ext(imm_ext)
    );


    mux_2x1 U_ALU_SRC_MUX (
        .sel    (alu_src),
        .in0    (RD2),
        .in1    (imm_ext),
        .mux_out(alu_src_mux)
    );


    alu U_ALU (
        .in1        (RD1),
        .in2        (alu_src_mux),
        .alu_control(alu_control),
        .alu_result (alu_result),
        .b_taken(b_taken)
    );

    mux_wb U_MUX_WB (
        .sel    (wb_src),
        .in0    (alu_result),
        .in1    (data_rdata),
        .mux_out(wb_mux)
    );

    program_counter U_PC (
        .clk(clk),
        .rst(rst),
        .b_taken(b_taken),
        .branch(branch),
        .imm_ext(imm_ext),
        .pc (pc)
    );

endmodule

module register_file (
    input  logic        clk,
    input logic rst,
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
        `ifdef VCS
            if (rst) begin
                for (int i = 1; i< 32; i++) register_file[i] <= i;
            end
            else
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

// S type : ver2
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
            OP_ILTYPE, OP_ITYPE: begin
                imm_ext = {{20{inst[31]}}, inst[31:20]};
            end
            OP_BTYPE : begin
                imm_ext = {{20{inst[31]}}, inst[7], inst[30:25], inst[11:8], 1'b0};
            end
        endcase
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
    input  logic        sel,
    input  logic [31:0] in0,
    input  logic [31:0] in1,
    output logic [31:0] mux_out
);

    always_comb begin
        mux_out = 32'd0;
        case (sel)
            1'b0: mux_out = in0;
            1'b1: mux_out = in1;
        endcase
    end
endmodule

module program_counter (
    input  logic        clk,
    input  logic        rst,
    input logic b_taken,    // compared result from ALU
    input logic branch,     // B-type from control unit
    input logic [31:0] imm_ext,
    output logic [31:0] pc
);

    logic [31:0] pc_next;
    logic [31:0] pc_alu_mux;

    mux_2x1 U_PC_ALUSRC_MUX(
        .sel(b_taken && branch),
        .in0(32'd4),
        .in1(imm_ext),
        .mux_out(pc_alu_mux)
    );

    pc_alu U_PC_ALU (
        .in1      (pc),
        .in2      (pc_alu_mux),
        .pc_result(pc_next)
    );

    register_pc U_PC (
        .clk (clk),
        .rst (rst),
        .pc_d(pc_next),  // next_pc
        .pc_q(pc)        // current_pc
    );
endmodule

module register_pc (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] pc_d,  // next_pc
    output logic [31:0] pc_q   // current_pc
);
    always_ff @(posedge clk, posedge rst) begin
        if (rst) pc_q <= 0;
        else pc_q <= pc_d;
    end
endmodule

module pc_alu (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    output logic [31:0] pc_result
);

    assign pc_result = in1 + in2;
endmodule
