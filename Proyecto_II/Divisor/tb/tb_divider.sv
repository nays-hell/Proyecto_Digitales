// Banco de pruebas autoverificable del divisor.
// Derivado de docs/02_arquitectura_divisor.md (no del RTL):
//   - modelo de referencia: cociente = a / b, residuo = a % b
//     (divisor = 0 -> cociente = 0xFFFF_FFFF, residuo = dividendo)
//   - done es un pulso de 1 ciclo, latencia entre 67 y 100 ciclos
//   - start con busy = 1 se ignora
`timescale 1ns/1ps
module tb_divider;
    localparam int N        = 32;
    localparam int N_RANDOM = 2000;
    localparam int LAT_MIN  = 2*(N+1) + 1;   // 67
    localparam int LAT_MAX  = 3*(N+1) + 1;   // 100

    logic         clk = 0;
    logic         rst_n;
    logic         start;
    logic [N-1:0] dividend, divisor;
    logic         busy, done;
    logic [N-1:0] quotient, remainder;

    int errors = 0;
    int tests  = 0;

    divider #(.N(N)) dut (.*);

    always #5 clk = ~clk;   // 100 MHz

    // ---------- Modelo de referencia ----------
    task automatic golden(input  logic [N-1:0] a, b,
                          output logic [N-1:0] q, r);
        if (b == 0) begin
            q = '1;
            r = a;
        end else begin
            q = a / b;
            r = a % b;
        end
    endtask

    // ---------- Ejecuta una división y la verifica ----------
    task automatic run_div(input logic [N-1:0] a, b, input string tag = "");
        logic [N-1:0] q_exp, r_exp, q_done, r_done;
        int lat;
        golden(a, b, q_exp, r_exp);

        @(negedge clk);
        dividend = a;
        divisor  = b;
        start    = 1'b1;
        @(negedge clk);
        start    = 1'b0;
        dividend = 'x;          // los operandos solo importan en el ciclo de start
        divisor  = 'x;

        lat = 1;
        while (!done && lat <= LAT_MAX + 5) begin
            @(negedge clk);
            lat++;
        end
        if (!done) begin
            $error("[%s] TIMEOUT: done nunca llegó (%0d / %0d)", tag, a, b);
            errors++;
            $finish;
        end

        tests++;
        q_done = quotient;
        r_done = remainder;
        if (quotient !== q_exp || remainder !== r_exp) begin
            errors++;
            $error("[%s] %0d / %0d -> Q=%0d R=%0d (esperado Q=%0d R=%0d)",
                   tag, a, b, quotient, remainder, q_exp, r_exp);
        end else if (tag != "") begin
            $display("  OK  [%-12s] %10d / %-10d = Q %-10d R %-10d (%0d ciclos)",
                     tag, a, b, quotient, remainder, lat);
        end

        if (lat < LAT_MIN || lat > LAT_MAX) begin
            errors++;
            $error("[%s] latencia %0d fuera de [%0d, %0d]", tag, lat, LAT_MIN, LAT_MAX);
        end

        // done debe durar un solo ciclo y el resultado debe mantenerse
        @(negedge clk);
        if (done) begin
            errors++;
            $error("[%s] done duró más de un ciclo", tag);
        end
        if (quotient !== q_done || remainder !== r_done) begin
            errors++;
            $error("[%s] el resultado no se mantuvo después de done", tag);
        end
    endtask

    // ---------- Secuencia de pruebas ----------
    initial begin
        $dumpfile("tb_divider.vcd");
        $dumpvars(0, tb_divider);

        rst_n = 0; start = 0; dividend = 0; divisor = 0;
        repeat (3) @(negedge clk);
        rst_n = 1;

        $display("== Casos dirigidos ==");
        run_div(7,          2,          "7/2 (libro)");
        run_div(100,        7,          "paso 2a");
        run_div(3,          10,         "a<b, 2b");
        run_div(0,          5,          "dividendo 0");
        run_div(12345,      1,          "divisor 1");
        run_div(42,         42,         "a=b");
        run_div(32'hFFFF_FFFF, 1,          "max/1");
        run_div(32'hFFFF_FFFF, 32'hFFFF_FFFF, "max/max");
        run_div(32'hFFFF_FFFF, 2,          "max/2");
        run_div(32'h8000_0000, 3,          "MSB=1");
        run_div(1,          32'hFFFF_FFFF, "1/max");
        run_div(32'hDEAD_BEEF, 32'h0001_0000, "/2^16");
        run_div(32'hFFFF_FFFE, 32'hFFFF_FFFF, "max-1/max");
        run_div(32'hFFFF_FFFF, 32'h8000_0000, "max/2^31");
        run_div(32'h7FFF_FFFF, 32'h8000_0000, "<2^31/2^31");
        run_div(1000,       0,          "div por 0");
        run_div(0,          0,          "0/0");
        $dumpoff;   // VCD solo con los casos dirigidos (archivo pequeño)

        $display("== start con busy=1 debe ignorarse ==");
        begin : busy_start
            logic [N-1:0] q_exp, r_exp;
            golden(1000, 33, q_exp, r_exp);
            @(negedge clk);
            dividend = 1000; divisor = 33; start = 1;
            @(negedge clk);
            start = 0;
            repeat (10) @(negedge clk);
            dividend = 9; divisor = 1; start = 1;   // intento a mitad de operación
            @(negedge clk);
            start = 0;
            wait (done);
            @(negedge clk);
            tests++;
            if (quotient !== q_exp || remainder !== r_exp) begin
                errors++;
                $error("start durante busy alteró el resultado: Q=%0d R=%0d", quotient, remainder);
            end else
                $display("  OK  1000/33 = Q %0d R %0d aunque llegó start a mitad", quotient, remainder);
        end

        $display("== %0d casos aleatorios ==", N_RANDOM);
        for (int i = 0; i < N_RANDOM; i++) begin
            logic [N-1:0] a, b;
            a = $urandom;
            case (i % 4)            // mezcla de tamaños de divisor
                0: b = $urandom;
                1: b = $urandom & 32'h0000_FFFF;
                2: b = $urandom & 32'h0000_00FF;
                3: b = ($urandom & 32'h0000_000F) + 1;
            endcase
            run_div(a, b);
        end

        $display("");
        $display("==========================================");
        if (errors == 0) $display(" PASS: %0d divisiones correctas, 0 errores", tests);
        else             $display(" FAIL: %0d errores en %0d divisiones", errors, tests);
        $display("==========================================");
        $finish;
    end
endmodule
