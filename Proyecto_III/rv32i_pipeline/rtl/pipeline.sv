`timescale 1ns/1ps
// =============================================================================
// pipeline.sv - Nivel 2: cinco etapas, cuatro registros de segmentación y las
// unidades de control de riesgos (Sección 2.5, niveles 2 y 3).
// Las memorias quedan fuera, en top, y se conectan por imem_* y dmem_*.
// =============================================================================
module pipeline (
  input  logic        clk,
  input  logic        rst,
  // Memoria de instrucciones
  output logic [31:0] imem_addr,
  input  logic [31:0] imem_rdata,
  // Memoria de datos
  output logic [31:0] dmem_addr,
  output logic [31:0] dmem_wdata,
  output logic [3:0]  dmem_be,
  output logic        dmem_we,
  input  logic [31:0] dmem_rdata,
  // Depuración (Tabla 7.1)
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
  import rv32i_pkg::*;

  // ---------------------------------------------------------------- Señales
  if_id_t  ifid_d,  ifid_q;
  id_ex_t  idex_d,  idex_q;
  ex_mem_t exmem_d, exmem_q;
  mem_wb_t memwb_d, memwb_q;

  // Copia plana de idex_q.ctrl: evita selecciones de struct anidadas, que
  // algunos simuladores (Icarus 12) resuelven mal en conexiones de puertos.
  ctrl_t   idex_ctrl;
  assign idex_ctrl = idex_q.ctrl;

  // Hazard Detection Unit
  logic       stall, halt, pc_write_en, ifid_en, ifid_flush;
  logic       idex_en, idex_bubble, exmem_en, halted;
  logic [3:0] err_status;

  // Redirección desde EX
  logic        redirect_valid;
  logic [31:0] redirect_pc;

  // Forwarding y WB
  logic [1:0]  fwd_a_sel, fwd_b_sel;
  logic        wb_we;
  logic [4:0]  wb_rd;
  logic [31:0] wb_data;

  // ======================================================================= IF
  logic [31:0] if_pc, if_pc_plus4, if_instr;
  logic        if_err_fetch;

  stage_if u_if (
    .clk            (clk),
    .rst            (rst),
    .pc_write_en    (pc_write_en),
    .redirect_valid (redirect_valid),
    .redirect_pc    (redirect_pc),
    .imem_addr      (imem_addr),
    .imem_rdata     (imem_rdata),
    .pc             (if_pc),
    .pc_plus4       (if_pc_plus4),
    .instr          (if_instr),
    .err_fetch      (if_err_fetch)
  );

  always_comb begin
    ifid_d.valid     = 1'b1;
    ifid_d.pc        = if_pc;
    ifid_d.pc_plus4  = if_pc_plus4;
    ifid_d.instr     = if_instr;
    ifid_d.err_fetch = if_err_fetch;
  end

  reg_if_id u_reg_if_id (
    .clk   (clk),
    .rst   (rst),
    .en    (ifid_en),
    .flush (ifid_flush),
    .d     (ifid_d),
    .q     (ifid_q)
  );

  // ======================================================================= ID
  logic [31:0] id_rs1_data, id_rs2_data, id_imm;
  logic [4:0]  id_rs1, id_rs2, id_rd;
  logic [2:0]  id_funct3;
  logic        id_funct7b5, id_illegal;
  ctrl_t       id_ctrl;
  logic        pred_taken;
  logic        ex_br_taken;

  stage_id u_id (
    .clk           (clk),
    .instr         (ifid_q.instr),
    .pc            (ifid_q.pc),
    .wb_we         (wb_we),
    .wb_rd         (wb_rd),
    .wb_data       (wb_data),
    .rs1_data      (id_rs1_data),
    .rs2_data      (id_rs2_data),
    .imm           (id_imm),
    .rs1           (id_rs1),
    .rs2           (id_rs2),
    .rd            (id_rd),
    .funct3        (id_funct3),
    .funct7b5      (id_funct7b5),
    .ctrl          (id_ctrl),
    .illegal_instr (id_illegal)
  );

  branch_pred_unit u_bpu (
    .clk              (clk),
    .rst              (rst),
    .lookup_pc        (ifid_q.pc),
    .lookup_is_branch (id_ctrl.branch),
    .lookup_is_jal    (id_ctrl.jump & ~id_ctrl.jalr),
    .pred_taken       (pred_taken),
    .upd_valid        (idex_q.valid & idex_ctrl.branch & ~halt),
    .upd_pc           (idex_q.pc),
    .upd_taken        (ex_br_taken)
  );

  always_comb begin
    idex_d             = '0;
    idex_d.valid       = ifid_q.valid;
    idex_d.pc          = ifid_q.pc;
    idex_d.pc_plus4    = ifid_q.pc_plus4;
    idex_d.rs1_data    = id_rs1_data;
    idex_d.rs2_data    = id_rs2_data;
    idex_d.imm         = id_imm;
    idex_d.rs1         = id_rs1;
    idex_d.rs2         = id_rs2;
    idex_d.rd          = id_rd;
    idex_d.funct3      = id_funct3;
    idex_d.funct7b5    = id_funct7b5;
    idex_d.ctrl        = ifid_q.valid ? id_ctrl : '0;
    idex_d.pred_taken  = ifid_q.valid & pred_taken;
    idex_d.err_illegal = ifid_q.valid & id_illegal;
    idex_d.err_fetch   = ifid_q.valid & ifid_q.err_fetch;
    idex_d.instr       = ifid_q.instr;
  end

  reg_id_ex u_reg_id_ex (
    .clk    (clk),
    .rst    (rst),
    .en     (idex_en),
    .bubble (idex_bubble),
    .d      (idex_d),
    .q      (idex_q)
  );

  // ======================================================================= EX
  logic [31:0] ex_result, ex_store_data;

  stage_ex u_ex (
    .valid          (idex_q.valid),
    .pc             (idex_q.pc),
    .pc_plus4       (idex_q.pc_plus4),
    .imm            (idex_q.imm),
    .rs1_data       (idex_q.rs1_data),
    .rs2_data       (idex_q.rs2_data),
    .fwd_a_sel      (fwd_a_sel),
    .fwd_b_sel      (fwd_b_sel),
    .exmem_result   (exmem_q.result),
    .wb_data        (wb_data),
    .ctrl           (idex_q.ctrl),
    .funct3         (idex_q.funct3),
    .funct7b5       (idex_q.funct7b5),
    .pred_taken     (idex_q.pred_taken),
    .result         (ex_result),
    .store_data     (ex_store_data),
    .br_taken       (ex_br_taken),
    .redirect_valid (redirect_valid),
    .redirect_pc    (redirect_pc)
  );

  always_comb begin
    exmem_d             = '0;
    exmem_d.valid       = idex_q.valid;
    exmem_d.result      = ex_result;
    exmem_d.store_data  = ex_store_data;
    exmem_d.rd          = idex_q.rd;
    exmem_d.funct3      = idex_q.funct3;
    exmem_d.reg_write   = idex_ctrl.reg_write;
    exmem_d.mem_read    = idex_ctrl.mem_read;
    exmem_d.mem_write   = idex_ctrl.mem_write;
    exmem_d.mem_to_reg  = idex_ctrl.mem_to_reg;
    exmem_d.err_illegal = idex_q.err_illegal;
    exmem_d.err_fetch   = idex_q.err_fetch;
    exmem_d.pc          = idex_q.pc;
    exmem_d.instr       = idex_q.instr;
  end

  reg_ex_mem u_reg_ex_mem (
    .clk (clk),
    .rst (rst),
    .en  (exmem_en),
    .d   (exmem_d),
    .q   (exmem_q)
  );

  // ====================================================================== MEM
  logic [31:0] mem_load_data;
  logic        mem_err_misaligned, mem_err_out_of_range;
  logic        fault;
  logic [3:0]  fault_bits;
  logic        mem_reg_write, mem_valid;

  stage_mem u_mem (
    .valid            (exmem_q.valid),
    .addr             (exmem_q.result),
    .store_data       (exmem_q.store_data),
    .mem_read         (exmem_q.mem_read),
    .mem_write        (exmem_q.mem_write),
    .reg_write        (exmem_q.reg_write),
    .funct3           (exmem_q.funct3),
    .err_illegal      (exmem_q.err_illegal),
    .err_fetch        (exmem_q.err_fetch),
    .halted           (halted),
    .dmem_addr        (dmem_addr),
    .dmem_wdata       (dmem_wdata),
    .dmem_be          (dmem_be),
    .dmem_we          (dmem_we),
    .dmem_rdata       (dmem_rdata),
    .load_data        (mem_load_data),
    .err_misaligned   (mem_err_misaligned),
    .err_out_of_range (mem_err_out_of_range),
    .fault            (fault),
    .err_bits         (fault_bits),
    .reg_write_out    (mem_reg_write),
    .valid_out        (mem_valid)
  );

  always_comb begin
    memwb_d            = '0;
    memwb_d.valid      = mem_valid;
    memwb_d.result     = exmem_q.result;
    memwb_d.load_data  = mem_load_data;
    memwb_d.rd         = exmem_q.rd;
    memwb_d.reg_write  = mem_reg_write;
    memwb_d.mem_to_reg = exmem_q.mem_to_reg;
    memwb_d.err        = fault_bits;
    memwb_d.pc         = exmem_q.pc;
    memwb_d.instr      = exmem_q.instr;
  end

  reg_mem_wb u_reg_mem_wb (
    .clk (clk),
    .rst (rst),
    .d   (memwb_d),
    .q   (memwb_q)
  );

  // ======================================================================= WB
  stage_wb u_wb (
    .valid      (memwb_q.valid),
    .result     (memwb_q.result),
    .load_data  (memwb_q.load_data),
    .rd         (memwb_q.rd),
    .reg_write  (memwb_q.reg_write),
    .mem_to_reg (memwb_q.mem_to_reg),
    .halted     (halted),
    .wb_we      (wb_we),
    .wb_rd      (wb_rd),
    .wb_data    (wb_data)
  );

  // ============================================================ Unidades
  forwarding_unit u_fwd (
    .idex_rs1        (idex_q.rs1),
    .idex_rs2        (idex_q.rs2),
    .exmem_reg_write (exmem_q.valid & exmem_q.reg_write),
    .exmem_rd        (exmem_q.rd),
    .memwb_reg_write (wb_we),
    .memwb_rd        (wb_rd),
    .fwd_a_sel       (fwd_a_sel),
    .fwd_b_sel       (fwd_b_sel)
  );

  hazard_unit u_hazard (
    .clk            (clk),
    .rst            (rst),
    .idex_mem_read  (idex_ctrl.mem_read),
    .idex_rd        (idex_q.rd),
    .ifid_rs1       (ifid_q.instr[19:15]),
    .ifid_rs2       (ifid_q.instr[24:20]),
    .redirect_valid (redirect_valid),
    .fault          (fault),
    .fault_bits     (fault_bits),
    .stall          (stall),
    .halt           (halt),
    .pc_write_en    (pc_write_en),
    .ifid_en        (ifid_en),
    .ifid_flush     (ifid_flush),
    .idex_en        (idex_en),
    .idex_bubble    (idex_bubble),
    .exmem_en       (exmem_en),
    .halted         (halted),
    .err_status     (err_status)
  );

  // ============================================================ Depuración
  assign dbg_valid     = memwb_q.valid;
  assign dbg_pc        = memwb_q.pc;
  assign dbg_instr     = memwb_q.instr;
  assign dbg_reg_we    = wb_we & (wb_rd != 5'd0);   // escritura efectiva
  assign dbg_rd        = wb_rd;
  assign dbg_wdata     = wb_data;
  assign dbg_mem_we    = dmem_we;
  assign dbg_mem_addr  = dmem_addr;
  assign dbg_mem_wdata = dmem_wdata;
  assign dbg_mem_be    = dmem_be;
  assign dbg_branch    = idex_q.valid & idex_ctrl.branch & ~halt;
  assign dbg_redirect  = redirect_valid & ~halt;
  assign dbg_err       = err_status;
  assign dbg_halted    = halted;

endmodule
