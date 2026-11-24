`timescale 1ns/1ps
// Registro Cociente de 32 bits (desplaza a la izquierda).
// El bit nuevo (q_bit) entra por el bit menos significativo.
module quotient_reg #(
    parameter int N = 32
) (
    input  logic         clk,
    input  logic         rst_n,
    input  logic         clear,
    input  logic         shift_l,
    input  logic         q_bit,
    output logic [N-1:0] q
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)       q <= '0;
        else if (clear)   q <= '0;
        else if (shift_l) q <= {q[N-2:0], q_bit};
    end
endmodule
