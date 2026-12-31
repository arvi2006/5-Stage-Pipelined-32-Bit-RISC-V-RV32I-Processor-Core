
`timescale 1ns / 1ps

module riscv_top (
    input  wire        clk,
    input  wire        rst_n,
    output wire [31:0] debug_pc,
    output wire [31:0] debug_alu_result,
    output wire [31:0] debug_wb_data,
    output wire        debug_mem_write
);

    // =========================================================================
    // Pipeline Interconnect Wires
    // =========================================================================
    // IF Stage
    reg  [31:0] pc_f;
    wire [31:0] pc_next_f, pc_plus4_f, instr_f;

    // ID Stage
    reg  [31:0] instr_d, pc_d, pc_plus4_d;
    wire [31:0] rd1_d, rd2_d, imm_ext_d;
    wire        reg_write_d, alu_src_d, mem_write_d, branch_d, jump_d;
    wire [1:0]  imm_src_d, result_src_d;
    wire [3:0]  alu_ctrl_d;
    wire [4:0]  rs1_d, rs2_d, rd_d;

    // EX Stage
    reg         reg_write_e, alu_src_e, mem_write_e, branch_e, jump_e;
    reg  [1:0]  result_src_e;
    reg  [3:0]  alu_ctrl_e;
    reg  [31:0] rd1_e, rd2_e, pc_e, imm_ext_e, pc_plus4_e;
    reg  [4:0]  rs1_e, rs2_e, rd_e;
    reg  [2:0]  funct3_e;
    wire [31:0] src_a_e, src_b_e, write_data_e, alu_result_e, pc_target_e;
    wire        zero_e, eq_e, pc_src_e, branch_taken_e;
    (* max_fanout = 16 *) wire pc_src_e_fast;
    wire [1:0]  forward_a_e, forward_b_e;

    // MEM Stage
    reg         reg_write_m, mem_write_m;
    reg  [1:0]  result_src_m;
    reg  [31:0] alu_result_m, write_data_m, pc_plus4_m;
    reg  [4:0]  rd_m;
    wire [31:0] read_data_m;

    // WB Stage
    reg         reg_write_w;
    reg  [1:0]  result_src_w;
    reg  [31:0] alu_result_w, read_data_w, pc_plus4_w;
    reg  [4:0]  rd_w;
    wire [31:0] result_w;

    // Hazard Control Wires
    wire        stall_f, stall_d, flush_d, flush_e;

    // =========================================================================
    // STAGE 1: INSTRUCTION FETCH (IF)
    // =========================================================================
    assign pc_plus4_f = pc_f + 32'd4;
    assign pc_next_f  = pc_src_e ? pc_target_e : pc_plus4_f;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pc_f <= 32'd0;
        else if (!stall_f)
            pc_f <= pc_next_f;
    end

    instr_mem u_instr_mem (
        .addr (pc_f),
        .rd   (instr_f)
    );

    // IF/ID Pipeline Register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush_d) begin
            instr_d    <= 32'h00000013; // NOP
            pc_d       <= 32'd0;
            pc_plus4_d <= 32'd0;
        end else if (!stall_d) begin
            instr_d    <= instr_f;
            pc_d       <= pc_f;
            pc_plus4_d <= pc_plus4_f;
        end
    end

    // =========================================================================
    // STAGE 2: INSTRUCTION DECODE (ID)
    // =========================================================================
    assign rs1_d = instr_d[19:15];
    assign rs2_d = instr_d[24:20];
    assign rd_d  = instr_d[11:7];

    control_unit u_control_unit (
        .opcode     (instr_d[6:0]),
        .funct3     (instr_d[14:12]),
        .funct7_5   (instr_d[30]),
        .reg_write  (reg_write_d),
        .imm_src    (imm_src_d),
        .alu_src    (alu_src_d),
        .mem_write  (mem_write_d),
        .result_src (result_src_d),
        .branch     (branch_d),
        .jump       (jump_d),
        .alu_ctrl   (alu_ctrl_d)
    );

    reg_file u_reg_file (
        .clk   (clk),
        .rst_n (rst_n),
        .we3   (reg_write_w),
        .a1    (rs1_d),
        .a2    (rs2_d),
        .a3    (rd_w),
        .wd3   (result_w),
        .rd1   (rd1_d),
        .rd2   (rd2_d)
    );

    imm_gen u_imm_gen (
        .instr   (instr_d),
        .imm_src (imm_src_d),
        .imm_ext (imm_ext_d)
    );

    // ID/EX Pipeline Register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush_e) begin
            reg_write_e  <= 1'b0;
            alu_src_e    <= 1'b0;
            mem_write_e  <= 1'b0;
            branch_e     <= 1'b0;
            jump_e       <= 1'b0;
            result_src_e <= 2'b00;
            alu_ctrl_e   <= 4'b0000;
            rd1_e        <= 32'd0;
            rd2_e        <= 32'd0;
            pc_e         <= 32'd0;
            imm_ext_e    <= 32'd0;
            pc_plus4_e   <= 32'd0;
            rs1_e        <= 5'd0;
            rs2_e        <= 5'd0;
            rd_e         <= 5'd0;
            funct3_e     <= 3'd0;
        end else begin
            reg_write_e  <= reg_write_d;
            alu_src_e    <= alu_src_d;
            mem_write_e  <= mem_write_d;
            branch_e     <= branch_d;
            jump_e       <= jump_d;
            result_src_e <= result_src_d;
            alu_ctrl_e   <= alu_ctrl_d;
            rd1_e        <= rd1_d;
            rd2_e        <= rd2_d;
            pc_e         <= pc_d;
            imm_ext_e    <= imm_ext_d;
            pc_plus4_e   <= pc_plus4_d;
            rs1_e        <= rs1_d;
            rs2_e        <= rs2_d;
            rd_e         <= rd_d;
            funct3_e     <= instr_d[14:12];
        end
    end

    // =========================================================================
    // STAGE 3: EXECUTE (EX)
    // =========================================================================
    // 3-to-1 Forwarding Muxes
    assign src_a_e = (forward_a_e == 2'b10) ? alu_result_m :
                     (forward_a_e == 2'b01) ? result_w     : rd1_e;

    assign write_data_e = (forward_b_e == 2'b10) ? alu_result_m :
                          (forward_b_e == 2'b01) ? result_w     : rd2_e;

    assign src_b_e = alu_src_e ? imm_ext_e : write_data_e;

    alu u_alu (
        .a        (src_a_e),
        .b        (src_b_e),
        .alu_ctrl (alu_ctrl_e),
        .result   (alu_result_e),
        .zero     (zero_e)
    );

    // Fast Parallel Branch Resolution (bypasses 32-bit ALU SUB carry chain & zero_e tree)
    assign eq_e           = (src_a_e == write_data_e);
    assign branch_taken_e = (funct3_e == 3'b000) ? eq_e : ~eq_e;
    assign pc_src_e_fast  = (branch_e && branch_taken_e) || jump_e;
    assign pc_src_e       = pc_src_e_fast;
    assign pc_target_e    = pc_e + imm_ext_e;

    // EX/MEM Pipeline Register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            reg_write_m  <= 1'b0;
            mem_write_m  <= 1'b0;
            result_src_m <= 2'b00;
            alu_result_m <= 32'd0;
            write_data_m <= 32'd0;
            pc_plus4_m   <= 32'd0;
            rd_m         <= 5'd0;
        end else begin
            reg_write_m  <= reg_write_e;
            mem_write_m  <= mem_write_e;
            result_src_m <= result_src_e;
            alu_result_m <= alu_result_e;
            write_data_m <= write_data_e;
            pc_plus4_m   <= pc_plus4_e;
            rd_m         <= rd_e;
        end
    end

    // =========================================================================
    // STAGE 4: MEMORY ACCESS (MEM)
    // =========================================================================
    data_mem u_data_mem (
        .clk  (clk),
        .we   (mem_write_m),
        .addr (alu_result_m),
        .wd   (write_data_m),
        .rd   (read_data_m)
    );

    // MEM/WB Pipeline Register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            reg_write_w  <= 1'b0;
            result_src_w <= 2'b00;
            alu_result_w <= 32'd0;
            read_data_w  <= 32'd0;
            pc_plus4_w   <= 32'd0;
            rd_w         <= 5'd0;
        end else begin
            reg_write_w  <= reg_write_m;
            result_src_w <= result_src_m;
            alu_result_w <= alu_result_m;
            read_data_w  <= read_data_m;
            pc_plus4_w   <= pc_plus4_m;
            rd_w         <= rd_m;
        end
    end

    // =========================================================================
    // STAGE 5: WRITE-BACK (WB)
    // =========================================================================
    assign result_w = (result_src_w == 2'b01) ? read_data_w :
                      (result_src_w == 2'b10) ? pc_plus4_w  : alu_result_w;

    // =========================================================================
    // HAZARD & FORWARDING CONTROLLERS
    // =========================================================================
    forwarding_unit u_forwarding_unit (
        .rs1_e       (rs1_e),
        .rs2_e       (rs2_e),
        .rd_m        (rd_m),
        .reg_write_m (reg_write_m),
        .rd_w        (rd_w),
        .reg_write_w (reg_write_w),
        .forward_a_e (forward_a_e),
        .forward_b_e (forward_b_e)
    );

    hazard_unit u_hazard_unit (
        .rs1_d         (rs1_d),
        .rs2_d         (rs2_d),
        .rd_e          (rd_e),
        .result_src_e0 (result_src_e[0]),
        .pc_src_e      (pc_src_e),
        .stall_f       (stall_f),
        .stall_d       (stall_d),
        .flush_d       (flush_d),
        .flush_e       (flush_e)
    );

    // Debug Outputs for Vivado Synthesis & Waveform Inspection
    assign debug_pc         = pc_f;
    assign debug_alu_result = alu_result_m;
    assign debug_wb_data    = result_w;
    assign debug_mem_write  = mem_write_m;

endmodule
