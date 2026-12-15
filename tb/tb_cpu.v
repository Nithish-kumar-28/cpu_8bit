`timescale 1ns/1ps
module tb_cpu;
    reg        clk   = 1'b0;
    reg        rst_n = 1'b0;
    wire [3:0] pc;
    wire [7:0] acc;
    wire       zero_flag, halted;
    wire [7:0] instr;

    cpu dut (
        .clk(clk), .rst_n(rst_n),
        .pc(pc), .acc(acc),
        .zero_flag(zero_flag), .halted(halted),
        .instr(instr)
    );

    always #5 clk = ~clk;

    // Print one line per clock so you can follow the program
    always @(posedge clk)
        if (rst_n)
            $display("t=%0t pc=%0d instr=%h acc=%0d zero=%b halted=%b",
                     $time, pc, instr, acc, zero_flag, halted);

    initial begin
        $dumpfile("cpu.vcd");
        $dumpvars(0, tb_cpu);
        #22 rst_n = 1'b1;
        wait (halted);
        #20;
        if (acc == 8'd0) $display("PASS: countdown finished, acc = 0");
        else             $display("FAIL: acc = %0d", acc);
        $finish;
    end

    // Safety timeout in case the CPU never halts
    initial begin
        #5000;
        $display("TIMEOUT: CPU did not halt");
        $finish;
    end
endmodule
