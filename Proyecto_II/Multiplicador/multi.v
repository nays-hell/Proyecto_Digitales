module multiplicador (
    input logic clk,
    input logic rst,
    input logic [31:0] A,
    input logic [31:0] B,
    output logic [63:0] C, //de 64 bits porque al multiplicar dos números de 32 bits, el resultado puede ser de hasta 64 bits
    output logic done
);

    logic [63:0] multiplicando; //guarda B
    logic [63:0] multiplicador;
    logic [63:0] producto;
    logic [5:0] contador;
    

    always_ff @(posedge clk) begin
        if (rst) begin
            multiplicando <= {32'b0, B}; //inicializa el multiplicando con B y rellena con ceros a la izquierda
            multiplicador <= {32'b0, A}; //inicializa el multiplicador con A y rellena con ceros a la izquierda
            producto <= 0; //inicializa el producto, contador y la finalización en 0
            contador <= 0;
            done <= 0;
            C <= 0;

        end else if (done == 0) begin //si done es 0...

            if (multiplicando[0] == 1) begin // si el lsb es 1, se suma el multiplicador al producto
                producto <= producto + multiplicador;
            end 

            multiplicador <= multiplicador << 1;
            multiplicando <= multiplicando >> 1;
            contador <= contador + 1;

            if (contador == 32) begin
                done <= 1;
                C <= producto;
            end
        end
    end
endmodule