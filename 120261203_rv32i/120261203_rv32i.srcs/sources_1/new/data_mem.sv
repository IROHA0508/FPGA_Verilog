`timescale 1ns / 1ps

module data_mem #(
    parameter DEPTH = 256
) (
    input  logic        clk,
    input  logic        data_we,
    input  logic [ 2:0] itype,
    input  logic [31:0] data_addr,
    input  logic [31:0] data_wdata,
    output logic [31:0] data_rdata
);

    logic [7:0] data_ram[0:(DEPTH - 1)];
    assign data_rdata = {
        data_ram[data_addr+3],
        data_ram[data_addr+2],
        data_ram[data_addr+1],
        data_ram[data_addr]
    };

    // Store
    always_ff @(posedge clk) begin
        if (data_we) begin
            case (itype)
                // Sb
                3'b000: begin
                    data_ram[data_addr] <= data_wdata[7:0];
                end

                // SH
                3'b001: begin
                    data_ram[data_addr+1] <= data_wdata[15:8];
                    data_ram[data_addr]   <= data_wdata[7:0];
                end

                // SW
                3'b010: begin
                    data_ram[data_addr+3] <= data_wdata[31:24];
                    data_ram[data_addr+2] <= data_wdata[23:16];
                    data_ram[data_addr+1] <= data_wdata[15:8];
                    data_ram[data_addr]   <= data_wdata[7:0];
                end
            endcase
        end
    end

    // Load
    always_comb begin 
        data_rdata = 32'd0;
        case(itype)
            3'b000: begin   // LB
                data_rdata = {
                    {24{data_ram[data_addr][7]}},
                    data_ram[data_addr]
                };
            end
            3'b010: begin   // LW
                data_rdata = {
                    data_ram[data_addr+3],
                    data_ram[data_addr+2],
                    data_ram[data_addr+1],
                    data_ram[data_addr]
                };
            end
            3'b100: begin   // LBU
                data_rdata = {
                    {24'd0},
                    data_ram[data_addr]
                };
            end
            3'b001: begin   // LH
                data_rdata = {
                    {16{data_ram[data_addr][7]}},
                    data_ram[data_addr+1],
                    data_ram[data_addr]
                };
            end
            3'b101: begin   // LHU
                data_rdata = {
                    {16'd0},
                    data_ram[data_addr+1],
                    data_ram[data_addr]
                };
            end
        endcase
    end
endmodule
