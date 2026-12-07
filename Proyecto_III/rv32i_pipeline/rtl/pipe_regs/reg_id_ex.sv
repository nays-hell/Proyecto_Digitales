`timescale 1ns/1ps
// =============================================================================
// reg_id_ex.sv - Registro de segmentación ID/EX (Sección 4.2, Tabla 4.1)
// Burbuja = todo en cero (ctrl = 0, valid = 0, errores en 0).
// Prioridad: rst > bubble > en (bubble ya viene anulado durante halt).
// =============================================================================
module reg_id_ex (
  input  logic                clk,
  input  logic                rst,
  input  logic                en,      // 0 en halt
  input  logic                bubble,  // idex_bubble
  input  rv32i_pkg::id_ex_t   d,
  output rv32i_pkg::id_ex_t   q
);
  always_ff @(posedge clk) begin
    if (rst || bubble) q <= '0;
    else if (en)       q <= d;
  end
endmodule
