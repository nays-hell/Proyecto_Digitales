`timescale 1ns/1ps
// Registro Divisor de 64 bits (desplaza a la derecha).
// En la carga, el divisor de 32 bits queda en la mitad alta.
module divisor_reg #(
    parameter int N = 32
) (
    input  logic           clk,
    input  logic           rst_n,
    input  logic           load,
    input  logic           shift_r,
    input  logic [N-1:0]   din,
    output logic [2*N-1:0] q
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)       q <= '0;
        else if (load)    q <= {din, {N{1'b0}}};
        else if (shift_r) q <= q >> 1;
    end
endmodule
