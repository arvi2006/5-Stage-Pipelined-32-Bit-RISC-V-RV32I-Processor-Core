
`timescale 1ns / 1ps

module forwarding_unit (
    input  wire [4:0] rs1_e,
    input  wire [4:0] rs2_e,
    input  wire [4:0] rd_m,
    input  wire       reg_write_m,
    input  wire [4:0] rd_w,
    input  wire       reg_write_w,
    output reg  [1:0] forward_a_e,
    output reg  [1:0] forward_b_e
);

    // Forwarding logic for ALU Operand A (rs1)
    always @(*) begin
        if (reg_write_m && (rd_m != 5'd0) && (rd_m == rs1_e))
            forward_a_e = 2'b10; // Forward from MEM stage (most recent)
        else if (reg_write_w && (rd_w != 5'd0) && (rd_w == rs1_e))
            forward_a_e = 2'b01; // Forward from WB stage
        else
            forward_a_e = 2'b00; // Use Register File output
    end

    // Forwarding logic for ALU Operand B (rs2)
    always @(*) begin
        if (reg_write_m && (rd_m != 5'd0) && (rd_m == rs2_e))
            forward_b_e = 2'b10; // Forward from MEM stage (most recent)
        else if (reg_write_w && (rd_w != 5'd0) && (rd_w == rs2_e))
            forward_b_e = 2'b01; // Forward from WB stage
        else
            forward_b_e = 2'b00; // Use Register File output
    end

endmodule
