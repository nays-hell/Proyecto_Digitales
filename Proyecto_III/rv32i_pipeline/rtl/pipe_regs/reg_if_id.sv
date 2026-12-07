`timescale 1ns/1ps
// =============================================================================
// reg_if_id.sv - Registro de segmentación IF/ID (Sección 4.2, Tabla 4.1)
// Prioridad: rst > flush > en. Una burbuja lleva valid = 0 e instr = NOP
// (no 0x00000000, que sería una instrucción ilegal).
// =============================================================================
module reg_if_id (
  input  logic                clk,
  input  logic                rst,
  input  logic                en,     // ifid_en
  input  logic                flush,  // ifid_flush
  input  rv32i_pkg::if_id_t   d,
  output rv32i_pkg::if_id_t   q
);
  import rv32i_pkg::*;

  always_ff @(posedge clk) begin
    if (rst || flush) begin
      q       <= '0;          // valid = 0, err_fetch = 0
      q.instr <= NOP_INSTR;   // la última asignación gana para este campo
    end else if (en) begin
      q <= d;
    end
  end

endmodule
