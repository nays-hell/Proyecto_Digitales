`timescale 1ns/1ps
// =============================================================================
// reg_mem_wb.sv - Registro de segmentación MEM/WB (Sección 4.2, Tabla 4.1)
// Siempre habilitado. reg_write ya llega anulado si la instrucción trae error,
// y valid llega en 0 una vez detenido el procesador (stage_mem).
// =============================================================================
module reg_mem_wb (
  input  logic                clk,
  input  logic                rst,
  input  rv32i_pkg::mem_wb_t  d,
  output rv32i_pkg::mem_wb_t  q
);
  always_ff @(posedge clk) begin
    if (rst) q <= '0;
    else     q <= d;
  end
endmodule
