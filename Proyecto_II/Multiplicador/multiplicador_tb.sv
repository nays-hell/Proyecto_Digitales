`timescale  1n/1ps 

module multiplicador_tb;

    logic clk, reset;
    logic [31:0] A, B;
    logic [63:0] producto;
    logic        done;

    multiplicador uut (
        .clk(clk),
        .reset(reset),
        .A(A),
        .B(B),
        .producto(producto),
        .done(done)
    );

    always #5 clk = ~clk;

    task run_test(input [31:0] a, b);
        begin
            A = a;
            B = b;
            reset = 1;
            @(posedge clk);
            reset = 0;
            wait(done);
            @(posedge clk);
            $display("TEST: %0d x %0d = %0d (esperado: %0d) %s",
             a, b, producto, (64'(a) * 64'(b)),
            (producto == (64'(a) * 64'(b))) ? "PASSED" : "FAILED");
        end
    endtask

    initial begin
        $dumpfile("multiplicador.vcd");
        $dumpvars(0, multiplicador_tb);
        clk = 0;
        reset = 0;
    

        // Test cases
        run_test(3, 5);
        run_test(10, 20);
        run_test(15, 25);
        run_test(100, 200);
        run_test(12345678, 87654321);
        run_test(4294967295, 4294967295); // Max unsigned 32-bit values

        $display("All tests completed.");
        $finish;
    end

endmodule
