`timescale 1ns / 1ps
import rv32i_pkg::*;
module rv32i_datapath (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] inst,
    input  logic        rf_we,
    input  logic [ 3:0] alu_control,
    input  logic        alu_src,
    output logic [31:0] pc,
    output logic [31:0] data_addr,
    output logic [31:0] data_wdata
);
    logic [31:0] RD1, RD2, alu_result, imm_ext, alu_src_mux;

    rtype_e rtype_dbg;
    assign rtype_dbg  = rtype_e'(alu_control);

    // datapath to data memory
    assign data_addr  = alu_result;
    assign data_wdata = RD2;

    register_file U_REG_FILE (
        .clk  (clk),
        .rf_we(rf_we),  // Register file write enable
        .RA1  (inst[19:15]),  // Register source1 Address : RS1
        .RA2  (inst[24:20]),  // Register source2 Address : RS2
        .WA   (inst[11:7]),  // Register Destination Address : RD
        .WD   (alu_result),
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
        .alu_result (alu_result)
    );

    program_counter U_PC (
        .clk(clk),
        .rst(rst),
        .pc (pc)
    );

endmodule

module register_file (
    input  logic        clk,
    input  logic        rf_we,  // Register file write enable
    input  logic [ 4:0] RA1,    // Register source1 Address : RS1
    input  logic [ 4:0] RA2,    // Register source2 Address : RS2
    input  logic [ 4:0] WA,     // Register Destination Address : RD
    input  logic [31:0] WD,
    output logic [31:0] RD1,    // output RS1 data
    output logic [31:0] RD2     // output RS2 data
);
    logic [31:0] register_file[0:31];

    always_ff @(posedge clk) begin
        if (rf_we) begin
            register_file[WA] <= WD;
        end
    end

    // output combination logic
    assign RD1 = (RA1) ? register_file[RA1] : 32'd0;
    assign RD2 = (RA2) ? register_file[RA2] : 32'd0;

    // simulation
    integer i;
    initial begin
        // init register_file
        for (i = 1; i < 32; i = i + 1) begin
            register_file[i] = i;
        end
    end
endmodule

module alu (
    input  logic [31:0] in1,
    input  logic [31:0] in2,
    input  logic [ 3:0] alu_control,
    output logic [31:0] alu_result
);

    always_comb begin
        alu_result = 32'd0;
        case (alu_control)
            // funct3 : funct7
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

module program_counter (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] pc
);

    logic [31:0] pc_next;

    pc_alu U_PC_ALU (
        .in1      (pc),
        .in2      (32'd4),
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
