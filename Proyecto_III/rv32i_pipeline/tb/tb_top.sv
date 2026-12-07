// =============================================================================
// tb_top.sv - Testbench autoverificable del procesador RV32I segmentado
//
// La referencia viene del modelo ISS (tools/rv32i_iss.py), escrito a partir
// del ISA y del documento de arquitectura, no del RTL. El testbench observa
// solo la interfaz de depuración del top (Tabla 7.1) y la memoria de datos:
//   1. Cada instrucción retirada (dbg_valid) debe coincidir, en orden, con la
//      traza esperada: pc, instrucción y escritura en registros (rd, dato).
//   2. Al detenerse (dbg_halted), dbg_err debe ser el esperado y la memoria de
//      datos debe ser idéntica a la del modelo.
// Además reporta ciclos, CPI, branches resueltos y redirecciones.
//
// Argumentos (plusargs):
//   +TEST=<directorio>/   carpeta con prog.hex, trace.hex, dmem.hex, meta.hex
//   +VCD                  vuelca formas de onda en <directorio>/waves.vcd
//   +TRACE                imprime cada instrucción retirada
// =============================================================================
`timescale 1ns/1ps

module tb_top;

  localparam int CLK_PERIOD = 20;      // 50 MHz (RA-02)
  localparam int MAX_TRACE  = 20000;   // instrucciones retiradas máximas
  localparam int TIMEOUT    = 200000;  // ciclos

  // ------------------------------------------------------------------ DUT
  logic        clk = 1'b0;
  logic        rst = 1'b1;
  logic        dbg_valid, dbg_reg_we, dbg_mem_we, dbg_branch, dbg_redirect, dbg_halted;
  logic [31:0] dbg_pc, dbg_instr, dbg_wdata, dbg_mem_addr, dbg_mem_wdata;
  logic [4:0]  dbg_rd;
  logic [3:0]  dbg_mem_be, dbg_err;

  always #(CLK_PERIOD/2) clk = ~clk;

  top dut (
    .clk           (clk),
    .rst           (rst),
    .dbg_valid     (dbg_valid),
    .dbg_pc        (dbg_pc),
    .dbg_instr     (dbg_instr),
    .dbg_reg_we    (dbg_reg_we),
    .dbg_rd        (dbg_rd),
    .dbg_wdata     (dbg_wdata),
    .dbg_mem_we    (dbg_mem_we),
    .dbg_mem_addr  (dbg_mem_addr),
    .dbg_mem_wdata (dbg_mem_wdata),
    .dbg_mem_be    (dbg_mem_be),
    .dbg_branch    (dbg_branch),
    .dbg_redirect  (dbg_redirect),
    .dbg_err       (dbg_err),
    .dbg_halted    (dbg_halted)
  );

  // ------------------------------------------------------ Datos esperados
  logic [31:0] exp_meta  [0:1];
  logic [31:0] exp_dmem  [0:1023];
  logic [31:0] exp_trace [0:4*MAX_TRACE-1];

  string test_dir;
  int    n_exp;
  int    idx        = 0;
  int    errors     = 0;
  int    cycles     = 0;
  int    n_branch   = 0;
  int    n_redirect = 0;
  bit    show_trace = 0;
  bit    done       = 0;

  initial begin
    if (!$value$plusargs("TEST=%s", test_dir)) test_dir = "build/test_alu/";
    show_trace = $test$plusargs("TRACE");

    if ($test$plusargs("VCD")) begin
      $dumpfile({test_dir, "waves.vcd"});
      $dumpvars(0, tb_top);
    end

    // Las memorias del DUT se ponen en cero en t=0; el programa se carga
    // después, mientras rst sigue activo.
    #1;
    $readmemh({test_dir, "prog.hex"}, dut.u_imem.mem);
    $readmemh({test_dir, "meta.hex"}, exp_meta);
    $readmemh({test_dir, "dmem.hex"}, exp_dmem);
    n_exp = exp_meta[0];
    if (n_exp > MAX_TRACE) begin
      $display("ERROR: la traza esperada (%0d) supera MAX_TRACE", n_exp);
      $finish;
    end
    $readmemh({test_dir, "trace.hex"}, exp_trace, 0, 4*n_exp-1);

    repeat (4) @(posedge clk);
    #1 rst = 1'b0;
  end

  // ------------------------------------------- Chequeo en el flanco de bajada
  // Las salidas dbg_* dependen de MEM/WB, que cambia en el flanco de subida:
  // a mitad de ciclo ya son estables.
  always @(negedge clk) begin
    if (!rst && !done) begin
      cycles++;
      if (dbg_branch)   n_branch++;
      if (dbg_redirect) n_redirect++;

      if (dbg_valid) begin
        if (show_trace) begin
          if (dbg_reg_we)
            $display("[%6d] pc=%08h instr=%08h x%0d <= %08h", cycles, dbg_pc, dbg_instr, dbg_rd, dbg_wdata);
          else
            $display("[%6d] pc=%08h instr=%08h", cycles, dbg_pc, dbg_instr);
        end
        check_retire();
        idx++;
      end

      if (dbg_halted) begin
        done = 1;
        finish_test();
      end else if (cycles >= TIMEOUT) begin
        $display("ERROR: timeout tras %0d ciclos (retiradas %0d de %0d)", cycles, idx, n_exp);
        errors++;
        done = 1;
        report();
      end
    end
  end

  task automatic check_retire();
    logic [31:0] e_pc, e_instr, e_wr, e_data;
    logic        e_we;
    if (idx >= n_exp) begin
      $display("ERROR: instrucción extra retirada: pc=%08h instr=%08h", dbg_pc, dbg_instr);
      errors++;
    end else begin
    e_pc    = exp_trace[4*idx];
    e_instr = exp_trace[4*idx+1];
    e_wr    = exp_trace[4*idx+2];
    e_data  = exp_trace[4*idx+3];
    e_we    = e_wr[8];

    if (dbg_pc !== e_pc || dbg_instr !== e_instr || dbg_reg_we !== e_we ||
        (e_we && (dbg_rd !== e_wr[4:0] || dbg_wdata !== e_data))) begin
      errors++;
      if (errors <= 10) begin
        $display("ERROR en la instrucción retirada #%0d (ciclo %0d):", idx, cycles);
        $display("   esperado: pc=%08h instr=%08h we=%0b rd=x%0d dato=%08h",
                 e_pc, e_instr, e_we, e_wr[4:0], e_data);
        $display("   obtenido: pc=%08h instr=%08h we=%0b rd=x%0d dato=%08h",
                 dbg_pc, dbg_instr, dbg_reg_we, dbg_rd, dbg_wdata);
      end
    end
    end
  endtask

  task automatic finish_test();
    // Dos ciclos más: confirma que nada se escribe con el procesador detenido
    repeat (2) @(negedge clk) begin
      if (dbg_valid || dbg_reg_we || dbg_mem_we) begin
        $display("ERROR: actividad después de la detención");
        errors++;
      end
    end

    if (idx != n_exp) begin
      $display("ERROR: se retiraron %0d instrucciones, se esperaban %0d", idx, n_exp);
      errors++;
    end
    if (dbg_err !== exp_meta[1][3:0]) begin
      $display("ERROR: err_status=%04b, se esperaba %04b", dbg_err, exp_meta[1][3:0]);
      errors++;
    end
    for (int i = 0; i < 1024; i++) begin
      if (dut.u_dmem.mem[i] !== exp_dmem[i]) begin
        if (errors < 20)
          $display("ERROR: dmem[0x%03h] = %08h, se esperaba %08h",
                   4*i, dut.u_dmem.mem[i], exp_dmem[i]);
        errors++;
      end
    end
    report();
  endtask

  task automatic report();
    real cpi;
    cpi = (idx > 0) ? real'(cycles) / real'(idx) : 0.0;
    $display("------------------------------------------------------------");
    $display(" Prueba        : %s", test_dir);
    $display(" Retiradas     : %0d", idx);
    $display(" Ciclos        : %0d  (desde el fin del reset hasta el halt)", cycles);
    $display(" CPI           : %0.3f", cpi);
    $display(" Branches      : %0d   Redirecciones: %0d", n_branch, n_redirect);
    $display(" err_status    : %04b", dbg_err);
    if (errors == 0) $display("RESULT: PASS");
    else             $display("RESULT: FAIL (%0d errores)", errors);
    $display("------------------------------------------------------------");
    $finish;
  endtask

endmodule
