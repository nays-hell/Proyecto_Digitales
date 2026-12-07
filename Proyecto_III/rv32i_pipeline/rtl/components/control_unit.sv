`timescale 1ns/1ps
// =============================================================================
// control_unit.sv - Unidad de control principal (Sección 5.1)
// Decodificador combinacional en ID. Genera ctrl_t (Tabla 5.1 / 5.1b) y marca
// las instrucciones ilegales. Una instrucción ilegal recibe ctrl = '0, que es
// una burbuja: no escribe registros ni memoria y no altera el flujo.
//
// Decisiones del Anexo A aplicadas aquí:
//   - FENCE (funct3=000) se ejecuta como NOP; PAUSE es un FENCE y queda igual.
//   - ECALL/EBREAK (opcode SYSTEM) son ilegales.
//   - "No importa" en la Tabla 5.1 se emite como código 0.
// =============================================================================
module control_unit (
  input  logic [31:0]          instr,
  output rv32i_pkg::ctrl_t     ctrl,
  output logic                 illegal_instr
);
  import rv32i_pkg::*;

  logic [6:0] opcode;
  logic [2:0] funct3;
  logic [6:0] funct7;

  assign opcode = instr[6:0];
  assign funct3 = instr[14:12];
  assign funct7 = instr[31:25];

  always_comb begin
    ctrl          = '0;
    illegal_instr = 1'b0;

    case (opcode)
      // ---------------------------------------------------------------- R-type
      OPC_OP: begin
        // funct7 = 0000000, o 0100000 solo en ADD/SUB (000) y SRL/SRA (101)
        if (funct7 == 7'b0000000 ||
            (funct7 == 7'b0100000 && (funct3 == 3'b000 || funct3 == 3'b101))) begin
          ctrl.reg_write = 1'b1;
          ctrl.alu_src_a = SRCA_RS1;
          ctrl.alu_src_b = 1'b0;
          ctrl.alu_op    = ALUOP_R;
        end else begin
          illegal_instr = 1'b1;
        end
      end

      // --------------------------------------------------------- I-type aritm.
      OPC_OP_IMM: begin
        // SLLI: funct7 = 0000000. SRLI/SRAI: 0000000 o 0100000.
        if ((funct3 == 3'b001 && funct7 != 7'b0000000) ||
            (funct3 == 3'b101 && funct7 != 7'b0000000 && funct7 != 7'b0100000)) begin
          illegal_instr = 1'b1;
        end else begin
          ctrl.reg_write = 1'b1;
          ctrl.alu_src_a = SRCA_RS1;
          ctrl.alu_src_b = 1'b1;
          ctrl.alu_op    = ALUOP_I;
        end
      end

      // ------------------------------------------------------------------ Load
      OPC_LOAD: begin
        // Válidos: LB 000, LH 001, LW 010, LBU 100, LHU 101
        if (funct3 == 3'b011 || funct3 == 3'b110 || funct3 == 3'b111) begin
          illegal_instr = 1'b1;
        end else begin
          ctrl.reg_write  = 1'b1;
          ctrl.mem_read   = 1'b1;
          ctrl.mem_to_reg = 1'b1;
          ctrl.alu_src_a  = SRCA_RS1;
          ctrl.alu_src_b  = 1'b1;
          ctrl.alu_op     = ALUOP_ADD;
        end
      end

      // ----------------------------------------------------------------- Store
      OPC_STORE: begin
        // Válidos: SB 000, SH 001, SW 010
        if (funct3[2] || funct3 == 3'b011) begin
          illegal_instr = 1'b1;
        end else begin
          ctrl.mem_write = 1'b1;
          ctrl.alu_src_a = SRCA_RS1;
          ctrl.alu_src_b = 1'b1;
          ctrl.alu_op    = ALUOP_ADD;
        end
      end

      // ---------------------------------------------------------------- Branch
      OPC_BRANCH: begin
        if (funct3 == 3'b010 || funct3 == 3'b011) begin
          illegal_instr = 1'b1;
        end else begin
          ctrl.branch = 1'b1;  // ALU indiferente: decide branch_comp
        end
      end

      // ------------------------------------------------------------------- JAL
      OPC_JAL: begin
        ctrl.reg_write = 1'b1;
        ctrl.jump      = 1'b1;  // destino = PC+imm (sumador de EX)
      end

      // ------------------------------------------------------------------ JALR
      OPC_JALR: begin
        if (funct3 != 3'b000) begin
          illegal_instr = 1'b1;
        end else begin
          ctrl.reg_write = 1'b1;
          ctrl.alu_src_a = SRCA_RS1;
          ctrl.alu_src_b = 1'b1;
          ctrl.alu_op    = ALUOP_ADD;
          ctrl.jump      = 1'b1;
          ctrl.jalr      = 1'b1;
        end
      end

      // ------------------------------------------------------------------- LUI
      OPC_LUI: begin
        ctrl.reg_write = 1'b1;
        ctrl.alu_src_a = SRCA_ZERO;  // 0 + imm
        ctrl.alu_src_b = 1'b1;
        ctrl.alu_op    = ALUOP_ADD;
      end

      // ----------------------------------------------------------------- AUIPC
      OPC_AUIPC: begin
        ctrl.reg_write = 1'b1;
        ctrl.alu_src_a = SRCA_PC;    // PC + imm
        ctrl.alu_src_b = 1'b1;
        ctrl.alu_op    = ALUOP_ADD;
      end

      // ----------------------------------------------------------------- FENCE
      OPC_FENCE: begin
        if (funct3 != 3'b000) illegal_instr = 1'b1;  // ctrl queda en 0 = NOP
      end

      // ECALL, EBREAK, CSR y cualquier otro opcode
      default: illegal_instr = 1'b1;
    endcase

    if (illegal_instr) ctrl = '0;
  end

endmodule
