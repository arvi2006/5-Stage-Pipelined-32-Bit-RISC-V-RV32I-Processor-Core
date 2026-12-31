`timescale 1ns / 1ps

module tb_riscv_top;

    reg         clk;
    reg         rst_n;
    wire [31:0] debug_pc;
    wire [31:0] debug_alu_result;
    wire [31:0] debug_wb_data;
    wire        debug_mem_write;

    // Instantiate 5-Stage Pipelined RISC-V Core
    riscv_top dut (
        .clk              (clk),
        .rst_n            (rst_n),
        .debug_pc         (debug_pc),
        .debug_alu_result (debug_alu_result),
        .debug_wb_data    (debug_wb_data),
        .debug_mem_write  (debug_mem_write)
    );

    // 100 MHz Clock Generation (10 ns period)
    initial clk = 0;
    always #5 clk = ~clk;

    integer cycle_count = 0;
    integer errors      = 0;

    always @(posedge clk) begin
        if (rst_n) cycle_count <= cycle_count + 1;
    end

    initial begin
        rst_n = 0;
        #25 rst_n = 1;

        // Run for 60 clock cycles (plenty of time for 5-iteration Fibonacci loop + stalls + stores)
        repeat (60) @(posedge clk);

        $display("\n--- Checking RISC-V Execution Results after %0d cycles ---", cycle_count);

        // Verify Register File values (Hierarchical inspection)
        // Expected: x4 = 13 (8th Fibonacci number after 5 loop iterations), x5 = 13 (loaded via LW), x6 = 20 (x5 + 7 after Load-Use stall)
        if (dut.u_reg_file.rf[4] !== 32'd13) begin
            $display("ERROR: x4 expected 13, got %0d", dut.u_reg_file.rf[4]);
            errors = errors + 1;
        end else begin
            $display("PASS : Register x4 = %0d (Fibonacci loop + EX-to-EX forwarding verified)", dut.u_reg_file.rf[4]);
        end

        if (dut.u_reg_file.rf[5] !== 32'd13) begin
            $display("ERROR: x5 expected 13, got %0d", dut.u_reg_file.rf[5]);
            errors = errors + 1;
        end else begin
            $display("PASS : Register x5 = %0d (LW memory load verified)", dut.u_reg_file.rf[5]);
        end

        if (dut.u_reg_file.rf[6] !== 32'd20) begin
            $display("ERROR: x6 expected 20, got %0d", dut.u_reg_file.rf[6]);
            errors = errors + 1;
        end else begin
            $display("PASS : Register x6 = %0d (Load-Use 1-cycle stall + forward verified)", dut.u_reg_file.rf[6]);
        end

        // Verify Data Memory values
        if (dut.u_data_mem.ram[0] !== 32'd13) begin
            $display("ERROR: DataMem[0] expected 13, got %0d", dut.u_data_mem.ram[0]);
            errors = errors + 1;
        end else begin
            $display("PASS : DataMem[0] = %0d", dut.u_data_mem.ram[0]);
        end

        if (dut.u_data_mem.ram[1] !== 32'd20) begin
            $display("ERROR: DataMem[1] expected 20, got %0d", dut.u_data_mem.ram[1]);
            errors = errors + 1;
        end else begin
            $display("PASS : DataMem[1] = %0d", dut.u_data_mem.ram[1]);
        end

        if (errors == 0)
            $display("\n=== RISC-V PIPELINED CORE SIMULATION PASSED WITH 0 ERRORS ===\n");
        else
            $display("\n=== SIMULATION FAILED WITH %0d ERRORS ===\n", errors);

        $finish;
    end

endmodule
