`timescale 1ns/1ps
// =============================================================================
// branch_comp.sv - Comparador dedicado de branches (Sección 4.4.5, Tabla 4.2)
//
// Cada par de branches comparte una comparación y solo difiere en negarla:
//   funct3[2:1] elige la comparación base (00 eq, 10 lt, 11 ltu)
//   funct3[0]   indica si se invierte  ->  cond = base ^ funct3[0]
// Entradas: operandos A y B ya adelantados (antes de ALUSrcA/B).
// =============================================================================
module branch_comp (
  input  logic [31:0] a,
  input  logic [31:0] b,
  input  logic [2:0]  funct3,
  output logic        cond
);
  logic eq, lt, ltu, base;

  assign eq  = (a == b);
  assign lt  = ($signed(a) < $signed(b));
  assign ltu = (a < b);

  always_comb begin
    case (funct3[2:1])
      2'b00:   base = eq;
      2'b10:   base = lt;
      2'b11:   base = ltu;
      default: base = 1'b0;  // 010/011 son ilegales (Branch=0 de todos modos)
    endcase
  end

  assign cond = base ^ funct3[0];

endmodule
