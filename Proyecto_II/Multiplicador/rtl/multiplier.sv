// Módulo superior: multiplicador secuencial sin signo de 32 x 32 -> 64 bits.
module multiplier (
    input  logic        clk,
    input  logic        rst_n,          // reset asíncrono, activo en bajo
    input  logic        start,          // pulso de inicio (se ignora si busy = 1)
    input  logic [31:0] multiplicand,
    input  logic [31:0] multiplier,
    output logic        busy,
    output logic        done,           // pulso de 1 ciclo
    output logic [63:0] product
);
    logic        load, clear, write, shift_l, shift_r, mult0;
    logic [63:0] multiplicand_q, alu_sum;

    mult_control u_control (
        .clk(clk), .rst_n(rst_n), .start(start), .mult0(mult0),
        .load(load), .clear(clear), .write(write),
        .shift_l(shift_l), .shift_r(shift_r),
        .busy(busy), .done(done)
    );

    multiplicand_reg u_multiplicand_reg (
        .clk(clk), .rst_n(rst_n), .load(load), .shift_l(shift_l),
        .d(multiplicand), .q(multiplicand_q)
    );

    multiplier_reg u_multiplier_reg (
        .clk(clk), .rst_n(rst_n), .load(load), .shift_r(shift_r),
        .d(multiplier), .q(), .mult0(mult0)
    );

    mult_alu u_alu (
        .a(product), .b(multiplicand_q), .sum(alu_sum)
    );

    product_reg u_product_reg (
        .clk(clk), .rst_n(rst_n), .clear(clear), .write(write),
        .d(alu_sum), .q(product)
    );
endmodule