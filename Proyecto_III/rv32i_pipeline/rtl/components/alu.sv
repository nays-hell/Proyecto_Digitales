`timescale 1ns/1ps
// =============================================================================
// alu.sv - Unidad aritmético-lógica combinacional de 32 bits (Sección 4.4.5)
// Diez operaciones, sin banderas: la condición de los branches la evalúa
// branch_comp (decisión 3 del Anexo A).
// =============================================================================
module alu (
  input  logic [31:0] a,
  input  logic [31:0] b,
  input  logic [3:0]  alu_op,
  output logic [31:0] y
);
  import rv32i_pkg::*;

  logic [4:0] shamt;
  assign shamt = b[4:0];  // la cantidad de desplazamiento son los 5 bits bajos

  always_comb begin
    case (alu_op)
      ALU_ADD:  y = a + b;
      ALU_SUB:  y = a - b;
      ALU_SLL:  y = a << shamt;
      ALU_SLT:  y = {31'b0, $signed(a) < $signed(b)};
      ALU_SLTU: y = {31'b0, a < b};
      ALU_XOR:  y = a ^ b;
      ALU_SRL:  y = a >> shamt;
      ALU_SRA:  y = $unsigned($signed(a) >>> shamt);
      ALU_OR:   y = a | b;
      ALU_AND:  y = a & b;
      default:  y = a + b;
    endcase
  end

endmodule
