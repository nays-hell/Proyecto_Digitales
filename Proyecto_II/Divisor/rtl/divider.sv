`timescale 1ns/1ps
// Divisor secuencial sin signo de 32 bits (algoritmo con restauración,
// Patterson & Hennessy cap. 3). Módulo superior: solo conecta los bloques.
module divider #(
    parameter int N = 32
) (
    input  logic         clk,
    input  logic         rst_n,
    input  logic         start,
    input  logic [N-1:0] dividend,
    input  logic [N-1:0] divisor,
    output logic         busy,
    output logic         done,
    output logic [N-1:0] quotient,
    output logic [N-1:0] remainder
);
    logic [2*N-1:0] div_q, rem_q, alu_y;
    logic alu_neg, rem_neg;
    logic load, rem_write, alu_op, div_shift, q_shift, q_bit;

    divisor_reg #(.N(N)) u_divisor (
        .clk(clk), .rst_n(rst_n),
        .load(load), .shift_r(div_shift),
        .din(divisor), .q(div_q)
    );

    remainder_reg #(.N(N)) u_remainder (
        .clk(clk), .rst_n(rst_n),
        .load(load), .write(rem_write),
        .din_load(dividend), .din_alu(alu_y), .din_neg(alu_neg),
        .q(rem_q), .rem_neg(rem_neg)
    );

    quotient_reg #(.N(N)) u_quotient (
        .clk(clk), .rst_n(rst_n),
        .clear(load), .shift_l(q_shift), .q_bit(q_bit),
        .q(quotient)
    );

    div_alu #(.W(2*N)) u_alu (
        .a(rem_q), .b(div_q), .op(alu_op), .y(alu_y), .neg(alu_neg)
    );

    div_control #(.N(N)) u_ctrl (
        .clk(clk), .rst_n(rst_n),
        .start(start), .rem_neg(rem_neg),
        .load(load), .rem_write(rem_write), .alu_op(alu_op),
        .div_shift(div_shift), .q_shift(q_shift), .q_bit(q_bit),
        .busy(busy), .done(done)
    );

    assign remainder = rem_q[N-1:0];
endmodule
