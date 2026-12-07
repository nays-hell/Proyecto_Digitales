`timescale 1ns/1ps
// =============================================================================
// stage_id.sv - Etapa ID (Sección 4.3.2)
// Banco de registros, generador de inmediatos y Control Unit.
// =============================================================================
module stage_id (
  input  logic                 clk,
  input  logic [31:0]          instr,
  /* verilator lint_off UNUSEDSIGNAL */
  input  logic [31:0]          pc,       // no se usa con always-not-taken
  /* verilator lint_on UNUSEDSIGNAL */
  // Escritura desde WB
  input  logic                 wb_we,
  input  logic [4:0]           wb_rd,
  input  logic [31:0]          wb_data,
  // Hacia ID/EX
  output logic [31:0]          rs1_data,
  output logic [31:0]          rs2_data,
  output logic [31:0]          imm,
  output logic [4:0]           rs1,
  output logic [4:0]           rs2,
  output logic [4:0]           rd,
  output logic [2:0]           funct3,
  output logic                 funct7b5,
  output rv32i_pkg::ctrl_t     ctrl,
  output logic                 illegal_instr
);

  assign rs1      = instr[19:15];
  assign rs2      = instr[24:20];
  assign rd       = instr[11:7];
  assign funct3   = instr[14:12];
  assign funct7b5 = instr[30];

  reg_file u_rf (
    .clk      (clk),
    .rs1      (rs1),
    .rs2      (rs2),
    .rs1_data (rs1_data),
    .rs2_data (rs2_data),
    .we       (wb_we),
    .rd       (wb_rd),
    .wd       (wb_data)
  );

  imm_gen u_imm (
    .instr (instr),
    .imm   (imm)
  );

  control_unit u_ctrl (
    .instr         (instr),
    .ctrl          (ctrl),
    .illegal_instr (illegal_instr)
  );

endmodule
