`timescale 1ns/1ps
// =============================================================================
// imm_gen.sv - Generador de inmediatos (Sección 4.4.4)
// =============================================================================
module imm_gen (
  input  logic [31:0] instr,
  output logic [31:0] imm
);
  import rv32i_pkg::*;

  logic [31:0] imm_i, imm_s, imm_b, imm_u, imm_j;

  assign imm_i = {{20{instr[31]}}, instr[31:20]};
  assign imm_s = {{20{instr[31]}}, instr[31:25], instr[11:7]};
  assign imm_b = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
  assign imm_u = {instr[31:12], 12'b0};
  assign imm_j = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};

  always_comb begin
    case (instr[6:0])
      OPC_STORE:            imm = imm_s;
      OPC_BRANCH:           imm = imm_b;
      OPC_LUI, OPC_AUIPC:   imm = imm_u;
      OPC_JAL:              imm = imm_j;
      default:              imm = imm_i;  // OP-IMM, LOAD, JALR (shamt = imm[4:0])
    endcase
  end

endmodule
