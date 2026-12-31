
`timescale 1ns / 1ps

module hazard_unit (
    input  wire [4:0] rs1_d,
    input  wire [4:0] rs2_d,
    input  wire [4:0] rd_e,
    input  wire       result_src_e0, // 1 when EX instruction is LW (result_src_e == 2'b01)
    input  wire       pc_src_e,      // 1 when Branch/Jump is taken in EX stage
    output wire       stall_f,
    output wire       stall_d,
    output wire       flush_d,
    output wire       flush_e
);

    wire lw_stall;

    // Detect Load-Use Data Hazard
    assign lw_stall = result_src_e0 && ((rs1_d == rd_e) || (rs2_d == rd_e)) && (rd_e != 5'd0);

    // Freeze PC and IF/ID pipeline register on Load-Use stall
    assign stall_f = lw_stall;
    assign stall_d = lw_stall;

    // Flush IF/ID on taken branch/jump; flush ID/EX on Load-Use stall OR taken branch/jump
    assign flush_d = pc_src_e;
    assign flush_e = lw_stall || pc_src_e;

endmodule
