`timescale 1ns/1ps
// ALU de 64 bits del divisor.
//   op = 0 -> y = a - b   (paso 1: Residuo - Divisor)
//   op = 1 -> y = a + b   (paso 2b: restaurar Residuo + Divisor)
// neg: bit 65 de signo del resultado.
//   En la resta es el préstamo (a < b sin signo). No basta y[63]: si el
//   divisor es >= 2^31, a - b se desborda en 64 bits (ver arquitectura, sec. 4).
//   En la suma de restauración el resultado siempre es >= 0, así que neg = 0.
module div_alu #(
    parameter int W = 64
) (
    input  logic [W-1:0] a,
    input  logic [W-1:0] b,
    input  logic         op,
    output logic [W-1:0] y,
    output logic         neg
);
    logic [W:0] diff;
    assign diff = {1'b0, a} - {1'b0, b};

    assign y   = op ? (a + b) : diff[W-1:0];
    assign neg = op ? 1'b0    : diff[W];
endmodule
