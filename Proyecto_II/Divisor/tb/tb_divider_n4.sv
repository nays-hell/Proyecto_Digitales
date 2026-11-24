// Banco de pruebas con N = 4 (Divisor/Residuo de 8 bits, 5 repeticiones).
// 1) Reproduce el ejemplo del libro: 7 / 2 = 3 residuo 1, con ondas legibles.
// 2) Prueba exhaustiva: los 256 pares (dividendo, divisor) de 4 bits.
`timescale 1ns/1ps
module tb_divider_n4;
    localparam int N = 4;
    logic         clk = 0, rst_n, start;
    logic [N-1:0] dividend, divisor, quotient, remainder;
    logic         busy, done;
    int errors = 0, tests = 0;
    bit trace = 1;   // traza solo para el ejemplo del libro

    divider #(.N(N)) dut (.*);
    always #5 clk = ~clk;

    task automatic run_div(input logic [N-1:0] a, b);
        logic [N-1:0] q_exp, r_exp;
        if (b == 0) begin q_exp = '1; r_exp = a; end
        else        begin q_exp = a / b; r_exp = a % b; end
        @(negedge clk); dividend = a; divisor = b; start = 1;
        @(negedge clk); start = 0;
        wait (done); @(negedge clk);
        tests++;
        if (quotient !== q_exp || remainder !== r_exp) begin
            errors++;
            $error("%0d / %0d -> Q=%0d R=%0d (esperado Q=%0d R=%0d)",
                   a, b, quotient, remainder, q_exp, r_exp);
        end
    endtask

    // Traza paso a paso (comparable con la tabla del libro)
    always @(posedge clk) if (trace && (dut.busy || dut.done))
        $display("  t=%4t  estado=%-7s  iter=%0d  Cociente=%b  Divisor=%b  Residuo=%b  neg=%b",
                 $time, dut.u_ctrl.state.name(), dut.u_ctrl.count,
                 quotient, dut.div_q, dut.rem_q, dut.rem_neg);

    initial begin
        $dumpfile("tb_divider_n4.vcd");
        $dumpvars(0, tb_divider_n4);
        rst_n = 0; start = 0; dividend = 0; divisor = 0;
        repeat (2) @(negedge clk);
        rst_n = 1;

        $display("== Ejemplo del libro: 7 / 2 (N = 4) ==");
        run_div(4'd7, 4'd2);
        $display("  Resultado: Q = %0d, R = %0d", quotient, remainder);
        repeat (2) @(negedge clk);
        $dumpoff;
        trace = 0;

        $display("== Exhaustivo N = 4 (256 casos) ==");
        for (int a = 0; a < 16; a++)
            for (int b = 0; b < 16; b++)
                run_div(a[N-1:0], b[N-1:0]);
        if (errors == 0) $display(" PASS: %0d divisiones correctas, 0 errores", tests);
        else             $display(" FAIL: %0d errores en %0d divisiones", errors, tests);
        $finish;
    end
endmodule
