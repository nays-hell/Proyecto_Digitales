
module multiplicador (
    input  logic        clk,
    input  logic        rst,   // reset síncrono: carga A y B y reinicia el control
    input  logic [31:0] A,     // multiplicando
    input  logic [31:0] B,     // multiplicador
    output logic [63:0] C,     // producto (válido cuando done = 1)
    output logic        done
);

    logic [63:0] multiplicando;
    logic [31:0] multiplicador;
    logic [63:0] producto;
    logic [5:0]  contador;

    always_ff @(posedge clk) begin
        if (rst) begin
            multiplicando <= {32'b0, A};
            multiplicador <= B;
            producto      <= 64'b0;
            contador      <= 6'd0;
            done          <= 1'b0;
        end else if (!done) begin
            // 1. Probar el LSB del multiplicador
            if (multiplicador[0])
                producto <= producto + multiplicando;   // 1a. sumar

            // 2. Desplazar multiplicando a la izquierda
            multiplicando <= multiplicando << 1;
            // 3. Desplazar multiplicador a la derecha
            multiplicador <= multiplicador >> 1;

            contador <= contador + 1'b1;

            // Iteración 32 (contador = 31): el producto queda listo en este flanco
            if (contador == 6'd31)
                done <= 1'b1;
        end
    end

    assign C = producto;

endmodule