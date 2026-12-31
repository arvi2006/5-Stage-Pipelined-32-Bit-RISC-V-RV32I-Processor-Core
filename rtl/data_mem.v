
`timescale 1ns / 1ps

module data_mem (
    input  wire        clk,
    input  wire        we,
    input  wire [31:0] addr,
    input  wire [31:0] wd,
    output wire [31:0] rd
);

    reg [31:0] ram [0:63];
    integer k;

    initial begin
        for (k = 0; k < 64; k = k + 1)
            ram[k] = 32'd0;
    end

    // Asynchronous read for single-cycle MEM stage latency
    assign rd = ram[addr[7:2]];

    // Synchronous write
    always @(posedge clk) begin
        if (we) begin
            ram[addr[7:2]] <= wd;
        end
    end

endmodule
