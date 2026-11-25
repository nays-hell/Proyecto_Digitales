// Registro Producto (64 bits): se limpia o escribe el resultado de la ALU.
// Prioridad: reset > clear > write > mantener
module product_reg (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        clear,
    input  logic        write,
    input  logic [63:0] d,
    output logic [63:0] q
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)       q <= 64'b0;
        else if (clear)   q <= 64'b0;
        else if (write)   q <= d;
    end
endmodule