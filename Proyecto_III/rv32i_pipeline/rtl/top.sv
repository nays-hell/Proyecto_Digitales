`timescale 1ns/1ps
// =============================================================================
// top.sv - Nivel 1 (Sección 4.1)
// Sin lógica propia: instancia el pipeline y las dos memorias (Harvard).
// Interfaz externa: clk, rst y las señales de depuración opcionales.
// =============================================================================
module top #(
  parameter        IMEM_INIT = "",   // programa ($readmemh, una palabra por línea)
  parameter        DMEM_INIT = ""    // datos iniciales (opcional)
) (
  input  logic        clk,
  input  logic        rst,
  output logic        dbg_valid,
  output logic [31:0] dbg_pc,
  output logic [31:0] dbg_instr,
  output logic        dbg_reg_we,
  output logic [4:0]  dbg_rd,
  output logic [31:0] dbg_wdata,
  output logic        dbg_mem_we,
  output logic [31:0] dbg_mem_addr,
  output logic [31:0] dbg_mem_wdata,
  output logic [3:0]  dbg_mem_be,
  output logic        dbg_branch,
  output logic        dbg_redirect,
  output logic [3:0]  dbg_err,
  output logic        dbg_halted
);

  logic [31:0] imem_addr, imem_rdata;
  logic [31:0] dmem_addr, dmem_wdata, dmem_rdata;
  logic [3:0]  dmem_be;
  logic        dmem_we;

  instr_mem #(.INIT_FILE(IMEM_INIT)) u_imem (
    .addr  (imem_addr),
    .rdata (imem_rdata)
  );

  data_mem #(.INIT_FILE(DMEM_INIT)) u_dmem (
    .clk     (clk),
    .addr    (dmem_addr),
    .wdata   (dmem_wdata),
    .byte_en (dmem_be),
    .we      (dmem_we),
    .rdata   (dmem_rdata)
  );

  pipeline u_core (
    .clk           (clk),
    .rst           (rst),
    .imem_addr     (imem_addr),
    .imem_rdata    (imem_rdata),
    .dmem_addr     (dmem_addr),
    .dmem_wdata    (dmem_wdata),
    .dmem_be       (dmem_be),
    .dmem_we       (dmem_we),
    .dmem_rdata    (dmem_rdata),
    .dbg_valid     (dbg_valid),
    .dbg_pc        (dbg_pc),
    .dbg_instr     (dbg_instr),
    .dbg_reg_we    (dbg_reg_we),
    .dbg_rd        (dbg_rd),
    .dbg_wdata     (dbg_wdata),
    .dbg_mem_we    (dbg_mem_we),
    .dbg_mem_addr  (dbg_mem_addr),
    .dbg_mem_wdata (dbg_mem_wdata),
    .dbg_mem_be    (dbg_mem_be),
    .dbg_branch    (dbg_branch),
    .dbg_redirect  (dbg_redirect),
    .dbg_err       (dbg_err),
    .dbg_halted    (dbg_halted)
  );

endmodule
