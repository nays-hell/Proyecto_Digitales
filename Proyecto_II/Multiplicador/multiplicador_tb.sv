`timescale 1ns/1ps

module multiplicador_tb;

    logic        clk, rst;
    logic [31:0] A, B;
    logic [63:0] C;
    logic        done;
    int          errores = 0;

    multiplicador uut (
        .clk(clk),
        .rst(rst),
        .A(A),
        .B(B),
        .C(C),
        .done(done)
    );

    always #5 clk = ~clk;

    task automatic run_test(input logic [31:0] a, b);
        logic [63:0] esperado;
        begin
            esperado = 64'(a) * 64'(b);
            A = a;
            B = b;
            rst = 1;
            @(posedge clk);
            #1 rst = 0;          // #1 evita la carrera con el flanco de reloj
            wait (done);
            @(posedge clk);
            if (C === esperado)
                $display("PASSED: %0d x %0d = %0d", a, b, C);
            else begin
                $display("FAILED: %0d x %0d = %0d (esperado %0d)", a, b, C, esperado);
                errores++;
            end
        end
    endtask

    initial begin
        $dumpfile("multiplicador.vcd");
        $dumpvars(0, multiplicador_tb);
        clk = 0;
        rst = 0;

        run_test(3, 5);
        run_test(10, 20);
        run_test(15, 25);
        run_test(100, 200);
        run_test(0, 12345);
        run_test(1, 1);
        run_test(12345678, 87654321);
        run_test(32'hFFFFFFFF, 1);
        run_test(32'hFFFFFFFF, 32'hFFFFFFFF);   // máximo sin signo

        if (errores == 0) $display("Todas las pruebas PASARON.");
        else              $display("Hubo %0d pruebas FALLIDAS.", errores);
        $finish;
    end

endmodule