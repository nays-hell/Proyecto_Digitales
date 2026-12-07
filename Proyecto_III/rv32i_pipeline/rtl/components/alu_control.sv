`timescale 1ns/1ps
// =============================================================================
// alu_control.sv - ALU Control Unit (Sección 5.2, Tabla 5.2)
// Combina la clase ALUOp con funct3 y funct7[5]. La legalidad de funct7 ya se
// verificó en ID (control_unit); aquí solo se elige la operación.
// =============================================================================
module alu_control (
  input  logic [1:0] alu_op_class,  // ctrl.alu_op
  input  logic [2:0] funct3,
  input  logic       funct7b5,
  output logic [3:0] alu_op
);
  import rv32i_pkg::*;

  always_comb begin
    alu_op = ALU_ADD;  // clase Suma (00) y código 01 no usado
    if (alu_op_class == ALUOP_R || alu_op_class == ALUOP_I) begin
      case (funct3)
        // En formato I (ADDI) no existe resta: funct7[5] solo importa en R
        3'b000: alu_op = (alu_op_class == ALUOP_R && funct7b5) ? ALU_SUB : ALU_ADD;
        3'b001: alu_op = ALU_SLL;
        3'b010: alu_op = ALU_SLT;
        3'b011: alu_op = ALU_SLTU;
        3'b100: alu_op = ALU_XOR;
        3'b101: alu_op = funct7b5 ? ALU_SRA : ALU_SRL;
        3'b110: alu_op = ALU_OR;
        default: alu_op = ALU_AND;  // 3'b111
      endcase
    end
  end

endmodule
