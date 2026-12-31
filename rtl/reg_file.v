
`timescale 1ns / 1ps

module reg_file (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        we3,        // Write enable from WB stage
    input  wire [4:0]  a1,         // Read address 1 (rs1)
    input  wire [4:0]  a2,         // Read address 2 (rs2)
    input  wire [4:0]  a3,         // Write address (rd)
    input  wire [31:0] wd3,        // Write data from WB stage
    output wire [31:0] rd1,        // Read data 1
    output wire [31:0] rd2         // Read data 2
);

    reg [31:0] rf [31:1]; // x1 to x31 (x0 is hardwired to 0)
    integer i;

    // Synchronous write on positive clock edge
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 1; i < 32; i = i + 1) begin
                rf[i] <= 32'd0;
            end
        end else if (we3 && (a3 != 5'd0)) begin
            rf[a3] <= wd3;
        end
    end

    // Asynchronous read with built-in WB-to-ID write-first bypass
    assign rd1 = (a1 == 5'd0)               ? 32'd0 :
                 (we3 && (a3 == a1))        ? wd3   : rf[a1];

    assign rd2 = (a2 == 5'd0)               ? 32'd0 :
                 (we3 && (a3 == a2))        ? wd3   : rf[a2];

endmodule
