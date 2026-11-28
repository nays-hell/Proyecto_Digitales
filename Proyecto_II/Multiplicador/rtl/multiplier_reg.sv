// Registro Multiplicador (32 bits): carga d y desplaza 1 bit a la derecha.
// Expone su bit 0 (mult0), que es la señal "test" para el control.
// Prioridad: reset > load > shift_r > mantener
module multiplier_reg (
    input  logic        clk,
    input  logic        rst_n,    // reset asíncrono, activo en bajo
    input  logic        load,
    input  logic        shift_r,
    input  logic [31:0] d,
    output logic [31:0] q,
    output logic        mult0
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)        q <= 32'b0;
        else if (load)     q <= d;
        else if (shift_r)  q <= q >> 1;
    end

    assign mult0 = q[0];
endmodule
