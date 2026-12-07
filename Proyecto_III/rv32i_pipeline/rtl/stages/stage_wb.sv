`timescale 1ns/1ps
// =============================================================================
// stage_wb.sv - Etapa WB (Sección 4.3.5)
// Multiplexor MemToReg y habilitación final de escritura en el banco.
// =============================================================================
module stage_wb (
  input  logic        valid,
  input  logic [31:0] result,
  input  logic [31:0] load_data,
  input  logic [4:0]  rd,
  input  logic        reg_write,
  input  logic        mem_to_reg,
  input  logic        halted,
  output logic        wb_we,
  output logic [4:0]  wb_rd,
  output logic [31:0] wb_data
);
  assign wb_data = mem_to_reg ? load_data : result;
  assign wb_rd   = rd;
  assign wb_we   = valid & reg_write & ~halted;
endmodule
