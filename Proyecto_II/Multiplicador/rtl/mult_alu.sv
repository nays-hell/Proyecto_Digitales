// ALU de 64 bits: única operación, Producto + Multiplicando (sin selector de operación).
module mult_alu (
    input  logic [63:0] a,    // Producto
    input  logic [63:0] b,    // Multiplicando
    output logic [63:0] sum
);
    assign sum = a + b;
endmodule
