`timescale 1ns/1ps

`define CHECK(cond, msg) if (!(cond)) begin $display("  FALLO: %s", msg); errores++; end

module multiplier_tb;

    logic        clk = 0;
    logic        rst_n;
    logic        start;
    logic [31:0] mcand, mplier;
    logic        busy, done;
    logic [63:0] product;
    int          errores = 0;

    multiplier uut (
        .clk(clk), .rst_n(rst_n), .start(start),
        .multiplicand(mcand), .multiplier(mplier),
        .busy(busy), .done(done), .product(product)
    );

    always #5 clk = ~clk;

    // Una multiplicación completa.
    // inyectar = 0: sin ruido. 1..32: pulso de start (con otros operandos) en ese ciclo de RUN.
    // inyectar = 33: pulso de start durante el ciclo DONE.
    task automatic run_test(input logic [31:0] a, b, input int inyectar = 0);
        logic [63:0] esperado;
        int ciclos, err_antes;
        begin
            err_antes = errores;
            esperado  = 64'(a) * 64'(b);

            @(negedge clk);
            mcand = a; mplier = b; start = 1;
            @(negedge clk);            // el flanco intermedio muestreó start (ciclo 0)
            start = 0;
            ciclos = 1;

            while (!done && ciclos < 100) begin
                `CHECK(busy === 1'b1, "busy debe valer 1 durante RUN")
                if (ciclos == inyectar) begin
                    start = 1; mcand = 32'hDEADBEEF; mplier = 32'h12345678;
                end else begin
                    start = 0;
                end
                @(negedge clk);
                ciclos++;
            end
            start = 0;

            `CHECK(ciclos == 33,        "latencia fija de 33 ciclos")
            `CHECK(busy === 1'b1,       "busy = 1 en el ciclo DONE")
            `CHECK(product === esperado, "producto incorrecto")

            if (inyectar == 33) begin   // start durante DONE: debe ignorarse
                start = 1; mcand = 32'hDEADBEEF; mplier = 32'h12345678;
            end
            @(negedge clk);
            start = 0;
            `CHECK(done === 1'b0,        "done debe ser un pulso de 1 ciclo")
            `CHECK(busy === 1'b0,        "busy debe bajar tras DONE")
            `CHECK(product === esperado, "producto debe mantenerse tras DONE")
            @(negedge clk);
            `CHECK(busy === 1'b0,        "no debe iniciar otra multiplicación")

            if (errores == err_antes) $display("PASSED: %0d x %0d = %0d (inyectar=%0d)", a, b, product, inyectar);
            else                      $display("FAILED: %0d x %0d -> %0d (esperado %0d)", a, b, product, esperado);
        end
    endtask

    // Reset asíncrono a mitad de una multiplicación.
    task automatic test_reset_a_mitad;
        int err_antes;
        begin
            err_antes = errores;
            @(negedge clk);
            mcand = 32'd1000; mplier = 32'd999; start = 1;
            @(negedge clk);
            start = 0;
            repeat (10) @(negedge clk);
            #2 rst_n = 0;               // a mitad del ciclo, sin flanco de reloj
            #1;
            `CHECK(busy === 1'b0,     "busy = 0 tras reset asíncrono")
            `CHECK(done === 1'b0,     "done = 0 tras reset asíncrono")
            `CHECK(product === 64'b0, "product = 0 tras reset asíncrono")
            @(negedge clk);
            rst_n = 1;
            if (errores == err_antes) $display("PASSED: reset asincrono a mitad de operacion");
            else                      $display("FAILED: reset asincrono a mitad de operacion");
        end
    endtask

    initial begin
        $dumpfile("multiplier.vcd");
        $dumpvars(0, multiplier_tb);
        rst_n = 0; start = 0; mcand = 0; mplier = 0;
        #12 rst_n = 1;
        `CHECK(busy === 1'b0 && done === 1'b0 && product === 64'b0, "estado inicial tras reset")

        // Casos de la tabla de trazabilidad
        run_test(3, 5);
        run_test(10, 20);                       // Multiplicador0 = 0 en la 1.ª repetición
        run_test(15, 25);                       // Multiplicador0 = 1
        run_test(100, 200);
        run_test(12345678, 87654321);
        run_test(0, 12345);                     // multiplicando = 0
        run_test(12345, 0);                     // multiplicador = 0
        run_test(0, 0);
        run_test(1, 1);                         // multiplicador = 1
        run_test(32'hFFFFFFFF, 1);
        run_test(1, 32'hFFFFFFFF);              // conmutatividad
        run_test(87654321, 12345678);
        run_test(32'hFFFFFFFF, 32'hFFFFFFFF);   // máximo sin signo

        // start ignorado mientras busy = 1
        run_test(7, 9, 5);                      // en mitad de RUN
        run_test(32'hFFFF0000, 32'h0000FFFF, 32);   // en la última repetición
        run_test(21, 2, 33);                    // durante DONE

        test_reset_a_mitad();
        run_test(6, 7);                         // se recupera tras el reset

        if (errores == 0) $display("Todas las pruebas PASARON.");
        else              $display("Hubo %0d verificaciones FALLIDAS.", errores);
        $finish;
    end

    // Watchdog
    initial begin
        #1_000_000;
        $display("TIMEOUT: la simulación no terminó");
        $finish;
    end

endmodule