`timescale 1ns/1ps
// Registro Residuo de 64 bits + bit de signo (rem_neg).
// En la carga, el dividendo de 32 bits queda en la mitad baja.
// "write" guarda el resultado de la ALU y su bit de signo.
// rem_neg es la señal "test" del diagrama.
module remainder_reg #(
    parameter int N = 32
) (
    input  logic           clk,
    input  logic           rst_n,
    input  logic           load,
    input  logic           write,
    input  logic [N-1:0]   din_load,
    input  logic [2*N-1:0] din_alu,
    input  logic           din_neg,
    output logic [2*N-1:0] q,
    output logic           rem_neg
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q       <= '0;
            rem_neg <= 1'b0;
        end else if (load) begin
            q       <= {{N{1'b0}}, din_load};
            rem_neg <= 1'b0;
        end else if (write) begin
            q       <= din_alu;
            rem_neg <= din_neg;
        end
    end
endmodule
