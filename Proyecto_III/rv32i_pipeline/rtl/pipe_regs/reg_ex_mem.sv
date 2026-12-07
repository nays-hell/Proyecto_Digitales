`timescale 1ns/1ps
// =============================================================================
// reg_ex_mem.sv - Registro de segmentación EX/MEM (Sección 4.2, Tabla 4.1)
// Reinicio y congelamiento durante halt (Sección 9.4).
// =============================================================================
module reg_ex_mem (
  input  logic                clk,
  input  logic                rst,
  input  logic                en,   // 0 en halt
  input  rv32i_pkg::ex_mem_t  d,
  output rv32i_pkg::ex_mem_t  q
);
  always_ff @(posedge clk) begin
    if (rst)     q <= '0;
    else if (en) q <= d;
  end
endmodule
