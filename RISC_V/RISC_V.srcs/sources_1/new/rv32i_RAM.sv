`timescale 1ns / 1ps

module rv32i_RAM(
        input logic clk,
        input logic [31:0] RAM_ADDR
    );
    logic [31:0] RAM [0:255];

    // always_ff @(posedge clk) begin 

    // end
endmodule
