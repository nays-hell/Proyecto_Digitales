`timescale 1ns/1ps
// =============================================================================
// forwarding_unit.sv - Unidad de adelantamiento (Sección 5.4)
// Prioridad para la instrucción más reciente (EX/MEM). La fuente MEM/WB es el
// dato de WB (salida de MemToReg), así que también adelanta loads.
// Los mismos selectores sirven a la ALU, al dato de stores, al comparador de
// branches y al rs1 de JALR, porque todos usan los operandos A/B adelantados.
// =============================================================================
module forwarding_unit (
  input  logic [4:0] idex_rs1,
  input  logic [4:0] idex_rs2,
  input  logic       exmem_reg_write,
  input  logic [4:0] exmem_rd,
  input  logic       memwb_reg_write,   // escritura efectiva en WB
  input  logic [4:0] memwb_rd,
  output logic [1:0] fwd_a_sel,
  output logic [1:0] fwd_b_sel
);
  import rv32i_pkg::*;

  logic a_exmem, a_memwb, b_exmem, b_memwb;

  assign a_exmem = exmem_reg_write && (exmem_rd != 5'd0) && (exmem_rd == idex_rs1);
  assign a_memwb = memwb_reg_write && (memwb_rd != 5'd0) && (memwb_rd == idex_rs1);
  assign b_exmem = exmem_reg_write && (exmem_rd != 5'd0) && (exmem_rd == idex_rs2);
  assign b_memwb = memwb_reg_write && (memwb_rd != 5'd0) && (memwb_rd == idex_rs2);

  assign fwd_a_sel = a_exmem ? FWD_EXMEM : (a_memwb ? FWD_MEMWB : FWD_NONE);
  assign fwd_b_sel = b_exmem ? FWD_EXMEM : (b_memwb ? FWD_MEMWB : FWD_NONE);

endmodule
