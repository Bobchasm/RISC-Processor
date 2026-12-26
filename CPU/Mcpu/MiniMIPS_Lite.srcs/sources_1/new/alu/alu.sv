`timescale 1ns / 1ps

module alu #(parameter ENABLE_MULTIPLY = 1) (
    input        [31 : 0] A,
    input        [31 : 0] B,
    input        [3  : 0] aluop,
    output logic [31 : 0] alures,
    output logic          ZF,
    output logic          OF
);

    localparam	AND   =	4'b0000;
	localparam	OR    =	4'b0001;
	localparam	XOR   =	4'b0010;
	localparam	NAND  =	4'b0011;
	localparam	NOT   =	4'b0100;
	localparam	SLL   =	4'b0101;
	localparam	SRL   =	4'b0110;
	localparam	SRA   =	4'b0111;
	localparam	MULU  =	4'b1000;
	localparam	MUL   =	4'b1001;
	localparam	ADD   =	4'b1010;
	localparam	ADDU  =	4'b1011;
	localparam	SUB   =	4'b1100;
	localparam	SUBU  =	4'b1101;
	localparam	SLT   =	4'b1110;
	localparam	SLTU  =	4'b1111;


    // 算术组：ADD/ADDU/SUB/SUBU

	logic [31 : 0] b;
    logic sub_mode;  // 是否减法
    logic c_out;
    logic [31:0] arith_result;

    assign sub_mode = (aluop == SUB) || (aluop == SUBU);
    assign b = sub_mode ? ~B : B;

    rca u_rca(
        .A(A),
        .B(b),
        .C_in(sub_mode),
        .S(arith_result),
        .C_out(c_out)
    );

    // 逻辑组：AND/OR/XOR/NAND/NOT

    logic [31 : 0] logic_result;
	always_comb begin
	   case(aluop)
            AND  : logic_result = A & B;
            OR   : logic_result = A | B;
            XOR  : logic_result = A ^ B;
            NAND : logic_result = ~(A & B);
            NOT  : logic_result = ~A;
            default: logic_result = 32'b0;
       endcase
	end

	// 移位组：SLL/SRL/SRA

	logic [31:0] shift_result;
    always_comb begin
        case (aluop)
            SLL : shift_result = A << B[4:0];
            SRL : shift_result = A >> B[4:0];
            SRA : shift_result = $signed(A) >>> B[4:0];
            default: shift_result = 32'b0;
        endcase
    end

    // 乘法组：MULU/MUL

    logic [31:0] mul_result;
    if (ENABLE_MULTIPLY) begin : multiplier
        always_comb begin
            case (aluop)
                MULU: mul_result = A * B;
                MUL : mul_result = $signed(A) * $signed(B);
                default: mul_result = 32'b0;
            endcase
        end
    end else begin : no_multiplier
        assign mul_result = 0;
    end

    // 比较组：SLT/SLTU

    logic [31:0] cmp_result;
    always_comb begin
        case (aluop)
            SLT : cmp_result = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;
            SLTU: cmp_result = (A < B) ? 32'd1 : 32'd0;
            default: cmp_result = 32'b0;
        endcase
    end

    always_comb begin
        case (aluop)
            AND, OR, XOR, NAND, NOT : alures = logic_result;
            SLL, SRL, SRA           : alures = shift_result;
            MULU, MUL               : alures = mul_result;
            SLT, SLTU               : alures = cmp_result;
            ADD, ADDU, SUB, SUBU    : alures = arith_result;
            default                 : alures = 32'b0;
        endcase
    end

    assign ZF = (alures == 32'b0);

    // 溢出判断
    always_comb begin
        case (aluop)
            ADD : OF = (A[31] == b[31]) && (arith_result[31] != A[31]);
            SUB : OF = (A[31] != B[31]) && (arith_result[31] != A[31]);
            default: OF = 1'b0;
        endcase
    end

endmodule
