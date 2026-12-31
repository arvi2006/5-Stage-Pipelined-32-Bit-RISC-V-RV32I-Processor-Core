
`timescale 1ns / 1ps

module instr_mem (
    input  wire [31:0] addr,
    output wire [31:0] rd
);

    reg [31:0] rom [0:63];
    integer k;

    initial begin
        for (k = 0; k < 64; k = k + 1)
            rom[k] = 32'h00000013; // Fill unused memory with NOP (addi x0, x0, 0)

        // Built-in RISC-V Assembly Verification Program (Tests RAW Hazards, Load-Use Stall, Loop & Memory):
        // 0x00: addi x1, x0, 5        -> x1 = 5 (Loop counter / Fibonacci N)
        rom[0]  = 32'h00500093;
        // 0x04: addi x2, x0, 1        -> x2 = 1 (Fib a)
        rom[1]  = 32'h00100113;
        // 0x08: addi x3, x0, 1        -> x3 = 1 (Fib b)
        rom[2]  = 32'h00100193;
        // 0x0C: add  x4, x2, x3       -> x4 = x2 + x3 (Back-to-back RAW hazard on x2, x3 -> EX forwarding!)
        rom[3]  = 32'h00310233;
        // 0x10: addi x2, x3, 0        -> x2 = x3
        rom[4]  = 32'h00018113;
        // 0x14: addi x3, x4, 0        -> x3 = x4 (RAW hazard on x4)
        rom[5]  = 32'h00020193;
        // 0x18: addi x1, x1, -1       -> x1 = x1 - 1
        rom[6]  = 32'hfff08093;
        // 0x1C: bne  x1, x0, -16      -> Branch back to 0x0C if x1 != 0 (Tests control hazard flush)
        rom[7]  = 32'hfe0098e3;
        // 0x20: sw   x4, 0(x0)        -> Store final result (13) at Data Mem[0]
        rom[8]  = 32'h00402023;
        // 0x24: lw   x5, 0(x0)        -> Load Data Mem[0] into x5 (13)
        rom[9]  = 32'h00002283;
        // 0x28: addi x6, x5, 7        -> x6 = x5 + 7 = 20 (Immediate Load-Use hazard on x5 -> triggers 1-cycle stall!)
        rom[10] = 32'h00728313;
        // 0x2C: sw   x6, 4(x0)        -> Store 20 at Data Mem[1]
        rom[11] = 32'h00602223;
        // 0x30: jal  x0, 0            -> Infinite halt loop
        rom[12] = 32'h0000006f;
    end

    // Word-aligned instruction fetch
    assign rd = rom[addr[7:2]];

endmodule
