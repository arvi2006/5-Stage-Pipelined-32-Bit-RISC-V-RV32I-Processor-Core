
`timescale 1ns / 1ps

module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire       funct7_5,   // instr[30]
    output reg        reg_write,
    output reg  [1:0] imm_src,
    output reg        alu_src,
    output reg        mem_write,
    output reg  [1:0] result_src, // 00: ALU, 01: Mem, 10: PC+4
    output reg        branch,
    output reg        jump,
    output reg  [3:0] alu_ctrl
);

    reg [1:0] alu_op;

    // Main Opcode Decoder
    always @(*) begin
        // Default values to avoid latches
        reg_write  = 1'b0;
        imm_src    = 2'b00;
        alu_src    = 1'b0;
        mem_write  = 1'b0;
        result_src = 2'b00;
        branch     = 1'b0;
        jump       = 1'b0;
        alu_op     = 2'b00;

        case (opcode)
            7'b0110011: begin // R-type (ADD, SUB, AND, OR, XOR, SLT, SLL, SRL, SRA)
                reg_write  = 1'b1;
                alu_src    = 1'b0;
                result_src = 2'b00;
                alu_op     = 2'b10;
            end
            7'b0010011: begin // I-type ALU (ADDI, ANDI, ORI, XORI, SLTI, SLLI, SRLI, SRAI)
                reg_write  = 1'b1;
                imm_src    = 2'b00;
                alu_src    = 1'b1;
                result_src = 2'b00;
                alu_op     = 2'b10;
            end
            7'b0000011: begin // Load (LW)
                reg_write  = 1'b1;
                imm_src    = 2'b00;
                alu_src    = 1'b1;
                result_src = 2'b01;
                alu_op     = 2'b00;
            end
            7'b0100011: begin // Store (SW)
                imm_src    = 2'b01;
                alu_src    = 1'b1;
                mem_write  = 1'b1;
                alu_op     = 2'b00;
            end
            7'b1100011: begin // Branch (BEQ, BNE)
                imm_src    = 2'b10;
                alu_src    = 1'b0;
                branch     = 1'b1;
                alu_op     = 2'b01;
            end
            7'b1101111: begin // Jump (JAL)
                reg_write  = 1'b1;
                imm_src    = 2'b11;
                result_src = 2'b10;
                jump       = 1'b1;
            end
            default: begin
                reg_write  = 1'b0;
            end
        endcase
    end

    // ALU Decoder
    wire rtype_sub = (opcode == 7'b0110011) && funct7_5;

    always @(*) begin
        case (alu_op)
            2'b00: alu_ctrl = 4'b0000; // ADD (for LW/SW address calculation)
            2'b01: alu_ctrl = 4'b0001; // SUB (for BEQ/BNE comparison)
            2'b10: begin
                case (funct3)
                    3'b000:  alu_ctrl = rtype_sub ? 4'b0001 : 4'b0000; // SUB / ADD / ADDI
                    3'b001:  alu_ctrl = 4'b0010; // SLL / SLLI
                    3'b010:  alu_ctrl = 4'b0011; // SLT / SLTI
                    3'b011:  alu_ctrl = 4'b0100; // SLTU / SLTIU
                    3'b100:  alu_ctrl = 4'b0101; // XOR / XORI
                    3'b101:  alu_ctrl = funct7_5 ? 4'b0111 : 4'b0110; // SRA / SRL
                    3'b110:  alu_ctrl = 4'b1000; // OR / ORI
                    3'b111:  alu_ctrl = 4'b1001; // AND / ANDI
                    default: alu_ctrl = 4'b0000;
                endcase
            end
            default: alu_ctrl = 4'b0000;
        endcase
    end

endmodule
