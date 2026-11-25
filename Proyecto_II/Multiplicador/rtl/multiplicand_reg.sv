// Registro Multiplicando (64 bits): carga {32'b0, d} y desplaza 1 bit a la izquierda.
// Prioridad: reset > load > shift_l > mantener
module multiplicand_reg (
    input  logic        clk,
    input  logic        rst_n,    // reset asíncrono, activo en bajo
    input  logic        load,
    input  logic        shift_l,
    input  logic [31:0] d,
    output logic [63:0] q
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)        q <= 64'b0;
        else if (load)     q <= {32'b0, d}; 
        else if (shift_l)  q <= q << 1;
    end
endmodule

