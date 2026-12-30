`timescale 1ns / 1ps

module apb_data_mem #(
    parameter DEPTH = 256,
    parameter A_WIDTH = $clog2(DEPTH) - 1
) (
    input  logic        PCLK,
    input  logic [ 2:0] itype,

    // APB COMPLETER
    input   logic [A_WIDTH : 0] PADDR,      // from requester
    input   logic        PSEL,      // from requester
    input   logic        PENABLE,    //
    input   logic        PWRITE,     //
    input   logic [31:0] PWDATA,     //
    output  logic        PREADY,     //
    output  logic [31:0] PRDATA
);

    logic [7:0] data_ram[0:(DEPTH - 1)];

    assign PREADY = (PSEL && PENABLE);

    // Store
    always_ff @(posedge PCLK) begin
        if (PSEL && PENABLE && PWRITE) begin   // ACCESS 단계에서 한 번만 쓰기
            case (itype)
                // SB
                3'b000: begin
                    data_ram[PADDR] <= PWDATA[7:0];
                end

                // SH
                3'b001: begin
                    data_ram[PADDR+1] <= PWDATA[15:8];
                    data_ram[PADDR]   <= PWDATA[7:0];
                end

                // SW
                3'b010: begin
                    data_ram[PADDR+3] <= PWDATA[31:24];
                    data_ram[PADDR+2] <= PWDATA[23:16];
                    data_ram[PADDR+1] <= PWDATA[15:8];
                    data_ram[PADDR]   <= PWDATA[7:0];
                end
            endcase
        end
    end

    // Load
    always_comb begin
        PRDATA = 32'd0;
        case(itype)
            3'b000: begin   // LB
                PRDATA = {
                    {24{data_ram[PADDR][7]}},
                    data_ram[PADDR]
                };
            end
            3'b001: begin   // LH
                PRDATA = {
                    {16{data_ram[PADDR+1][7]}},
                    data_ram[PADDR+1],
                    data_ram[PADDR]
                };
            end
            3'b010: begin   // LW
                PRDATA = {
                    data_ram[PADDR+3],
                    data_ram[PADDR+2],
                    data_ram[PADDR+1],
                    data_ram[PADDR]
                };
            end
            3'b100: begin   // LBU
                PRDATA = {
                    {24'd0},
                    data_ram[PADDR]
                };
            end
            3'b101: begin   // LHU
                PRDATA = {
                    {16'd0},
                    data_ram[PADDR+1],
                    data_ram[PADDR]
                };
            end
        endcase
    end
endmodule