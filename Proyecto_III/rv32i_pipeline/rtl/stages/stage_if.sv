`timescale 1ns/1ps
// =============================================================================
// stage_if.sv - Etapa IF (Sección 4.3.1)
// Registro PC, sumador PC+4, multiplexor de siguiente PC y chequeo de la
// dirección de búsqueda. La memoria de instrucciones está en top (RA-21) y se
// conecta por imem_addr / imem_rdata.
//
// Siguiente PC (always-not-taken): PC+4, salvo que EX pida una redirección.
// Búsqueda inválida (pc[31:12]!=0 o pc[1:0]!=00): no se usa la memoria, se
// entrega NOP y se marca err_fetch (Sección 9.2).
// =============================================================================
module stage_if (
  input  logic        clk,
  input  logic        rst,
  input  logic        pc_write_en,     // Hazard Detection Unit
  input  logic        redirect_valid,  // desde EX
  input  logic [31:0] redirect_pc,     // desde EX
  // Memoria de instrucciones
  output logic [31:0] imem_addr,
  input  logic [31:0] imem_rdata,
  // Hacia IF/ID
  output logic [31:0] pc,
  output logic [31:0] pc_plus4,
  output logic [31:0] instr,
  output logic        err_fetch
);
  import rv32i_pkg::*;

  logic [31:0] pc_q;
  logic [31:0] next_pc;

  assign pc_plus4 = pc_q + 32'd4;
  assign next_pc  = redirect_valid ? redirect_pc : pc_plus4;

  always_ff @(posedge clk) begin
    if (rst)              pc_q <= 32'h0000_0000;
    else if (pc_write_en) pc_q <= next_pc;
  end

  assign err_fetch = (pc_q[31:12] != 20'h0) || (pc_q[1:0] != 2'b00);
  assign imem_addr = pc_q;
  assign instr     = err_fetch ? NOP_INSTR : imem_rdata;
  assign pc        = pc_q;

endmodule
