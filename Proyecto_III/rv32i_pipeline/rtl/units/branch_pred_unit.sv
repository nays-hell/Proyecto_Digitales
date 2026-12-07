`timescale 1ns/1ps
// =============================================================================
// branch_pred_unit.sv - Unidad de predicción de saltos (Sección 5.5, Tabla 5.5)
//
// Versión actual: always-not-taken. pred_taken es siempre 0 y la corrección la
// hace EX con la regla general de redirección.
//
// La interfaz ya es la del predictor dinámico del Anexo B: consulta en ID
// (lookup_*) y actualización desde EX (upd_*). Para pasar al predictor de
// 1 bit solo cambia el cuerpo de este módulo y el mux de siguiente PC en IF.
// =============================================================================
/* verilator lint_off UNUSEDSIGNAL */
module branch_pred_unit (
  input  logic        clk,
  input  logic        rst,
  // Consulta (instrucción en ID)
  input  logic [31:0] lookup_pc,
  input  logic        lookup_is_branch,
  input  logic        lookup_is_jal,
  output logic        pred_taken,
  // Actualización (branch resuelto en EX)
  input  logic        upd_valid,
  input  logic [31:0] upd_pc,
  input  logic        upd_taken
);
  assign pred_taken = 1'b0;   // always-not-taken
endmodule
/* verilator lint_on UNUSEDSIGNAL */
