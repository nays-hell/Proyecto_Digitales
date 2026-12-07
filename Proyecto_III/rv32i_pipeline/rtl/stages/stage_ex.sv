`timescale 1ns/1ps
// =============================================================================
// stage_ex.sv - Etapa EX (Sección 4.3.3)
// Multiplexores de forwarding, ALUSrcA/ALUSrcB, ALU, ALU Control, comparador de
// branches, sumador de destino, multiplexor de resultado y lógica de
// redirección (regla general de la Sección 5.5).
// =============================================================================
module stage_ex (
  input  logic                 valid,
  input  logic [31:0]          pc,
  input  logic [31:0]          pc_plus4,
  input  logic [31:0]          imm,
  input  logic [31:0]          rs1_data,
  input  logic [31:0]          rs2_data,
  input  logic [1:0]           fwd_a_sel,
  input  logic [1:0]           fwd_b_sel,
  input  logic [31:0]          exmem_result,
  input  logic [31:0]          wb_data,
  input  rv32i_pkg::ctrl_t     ctrl,
  input  logic [2:0]           funct3,
  input  logic                 funct7b5,
  input  logic                 pred_taken,
  output logic [31:0]          result,
  output logic [31:0]          store_data,
  output logic                 br_taken,
  output logic                 redirect_valid,
  output logic [31:0]          redirect_pc
);
  import rv32i_pkg::*;

  logic [31:0] op_a, op_b;        // operandos tras forwarding
  logic [31:0] alu_a, alu_b;      // operandos de la ALU
  logic [31:0] alu_y;
  logic [3:0]  alu_op;
  logic        cond;
  logic [31:0] branch_target;     // PC + imm (branches y JAL)
  logic [31:0] jalr_target;       // (rs1 + imm) & ~1

  // ---------------------------------------------------------------- Forwarding
  always_comb begin
    case (fwd_a_sel)
      FWD_EXMEM: op_a = exmem_result;
      FWD_MEMWB: op_a = wb_data;
      default:   op_a = rs1_data;
    endcase
    case (fwd_b_sel)
      FWD_EXMEM: op_b = exmem_result;
      FWD_MEMWB: op_b = wb_data;
      default:   op_b = rs2_data;
    endcase
  end

  // ------------------------------------------------------ Operandos de la ALU
  always_comb begin
    case (ctrl.alu_src_a)
      SRCA_PC:   alu_a = pc;
      SRCA_ZERO: alu_a = 32'h0;
      default:   alu_a = op_a;   // 00 y 11
    endcase
  end
  assign alu_b = ctrl.alu_src_b ? imm : op_b;

  alu_control u_aluctl (
    .alu_op_class (ctrl.alu_op),
    .funct3       (funct3),
    .funct7b5     (funct7b5),
    .alu_op       (alu_op)
  );

  alu u_alu (
    .a      (alu_a),
    .b      (alu_b),
    .alu_op (alu_op),
    .y      (alu_y)
  );

  // ----------------------------------------------------------------- Branches
  branch_comp u_bcmp (
    .a      (op_a),
    .b      (op_b),
    .funct3 (funct3),
    .cond   (cond)
  );

  assign br_taken = ctrl.branch & cond;

  // --------------------------------------------------- Resultado y store data
  assign result     = ctrl.jump ? pc_plus4 : alu_y;   // enlace de JAL/JALR
  assign store_data = op_b;

  // ------------------------------------------------------------- Redirección
  assign branch_target = pc + imm;
  assign jalr_target   = {alu_y[31:1], 1'b0};

  // Regla general (Sección 5.5). Con always-not-taken, pred_taken = 0 y se
  // reduce a "branch tomado o jump".
  assign redirect_valid = valid & ((ctrl.branch & (br_taken != pred_taken)) |
                                   (ctrl.jump  & ~pred_taken));

  always_comb begin
    if (ctrl.jalr)                     redirect_pc = jalr_target;
    else if (ctrl.branch && !br_taken) redirect_pc = pc_plus4;
    else                               redirect_pc = branch_target;
  end

endmodule
