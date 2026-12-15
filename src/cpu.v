// ---------------------------------------------------------------
// 8-bit single-cycle CPU: ALU + CPU core in one file
// ---------------------------------------------------------------

module alu (
    input  wire [3:0] op,
    input  wire [7:0] a,
    input  wire [7:0] b,
    output reg  [7:0] y,
    output wire       zero
);
    always @(*) begin
        case (op)
            4'h0:    y = b;        // LDI: pass operand through
            4'h1:    y = a + b;    // ADD
            4'h2:    y = a - b;    // SUB
            4'h3:    y = a & b;    // AND
            4'h4:    y = a | b;    // OR
            default: y = 8'd0;
        endcase
    end

    assign zero = (y == 8'd0);
endmodule


module cpu (
    input  wire       clk,
    input  wire       rst_n,
    output reg  [3:0] pc,
    output reg  [7:0] acc,
    output reg        zero_flag,
    output reg        halted,
    output reg  [7:0] instr
);
    // ---------- Program ROM (countdown 5 -> 0, then halt) ----------
    always @(*) begin
        case (pc)
            4'd0:    instr = 8'h05;  // LDI 5
            4'd1:    instr = 8'h21;  // SUB 1
            4'd2:    instr = 8'h64;  // JZ  4
            4'd3:    instr = 8'h51;  // JMP 1
            4'd4:    instr = 8'hF0;  // HLT
            default: instr = 8'hF0;  // HLT
        endcase
    end

    wire [3:0] opcode  = instr[7:4];
    wire [3:0] operand = instr[3:0];

    // ---------- ALU ----------
    wire [7:0] alu_y;
    wire       alu_zero;

    alu u_alu (
        .op  (opcode),
        .a   (acc),
        .b   ({4'b0000, operand}),
        .y   (alu_y),
        .zero(alu_zero)
    );

    // ---------- Execute ----------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc        <= 4'd0;
            acc       <= 8'd0;
            zero_flag <= 1'b0;
            halted    <= 1'b0;
        end else if (!halted) begin
            case (opcode)
                4'h0, 4'h1, 4'h2, 4'h3, 4'h4: begin
                    acc       <= alu_y;
                    zero_flag <= alu_zero;
                    pc        <= pc + 4'd1;
                end
                4'h5: pc <= operand;                                  // JMP
                4'h6: pc <= zero_flag ? operand : (pc + 4'd1);        // JZ
                4'hF: halted <= 1'b1;                                 // HLT
                default: pc <= pc + 4'd1;
            endcase
        end
    end
endmodule
