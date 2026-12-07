`timescale 1ns/1ps
// =============================================================================
// rv32i_pkg.sv
// Constantes, codificaciones y tipos compartidos por todo el procesador.
// Referencia: Documento de Arquitectura v1.0, secciones 4.2, 5.1 y 9.3.
// =============================================================================
package rv32i_pkg;

  // ---------------------------------------------------------------------------
  // Instrucción NOP canónica: ADDI x0, x0, 0
  // ---------------------------------------------------------------------------
  localparam logic [31:0] NOP_INSTR = 32'h0000_0013;

  // ---------------------------------------------------------------------------
  // Opcodes RV32I (Tabla 5.1)
  // ---------------------------------------------------------------------------
  localparam logic [6:0] OPC_LOAD   = 7'b0000011;
  localparam logic [6:0] OPC_FENCE  = 7'b0001111;
  localparam logic [6:0] OPC_OP_IMM = 7'b0010011;
  localparam logic [6:0] OPC_AUIPC  = 7'b0010111;
  localparam logic [6:0] OPC_STORE  = 7'b0100011;
  localparam logic [6:0] OPC_OP     = 7'b0110011;
  localparam logic [6:0] OPC_LUI    = 7'b0110111;
  localparam logic [6:0] OPC_BRANCH = 7'b1100011;
  localparam logic [6:0] OPC_JALR   = 7'b1100111;
  localparam logic [6:0] OPC_JAL    = 7'b1101111;
  localparam logic [6:0] OPC_SYSTEM = 7'b1110011;  // ECALL/EBREAK -> ilegal

  // ---------------------------------------------------------------------------
  // Codificación de campos de ctrl_t (Tabla 5.1b)
  // ---------------------------------------------------------------------------
  localparam logic [1:0] SRCA_RS1  = 2'b00;  // 11 no se usa; se trata como rs1
  localparam logic [1:0] SRCA_PC   = 2'b01;
  localparam logic [1:0] SRCA_ZERO = 2'b10;

  localparam logic [1:0] ALUOP_ADD = 2'b00;  // 01 no se usa; se trata como Suma
  localparam logic [1:0] ALUOP_R   = 2'b10;
  localparam logic [1:0] ALUOP_I   = 2'b11;

  // ---------------------------------------------------------------------------
  // Operaciones de la ALU (salida de la ALU Control Unit, Tabla 5.2)
  // ---------------------------------------------------------------------------
  localparam logic [3:0] ALU_ADD  = 4'd0;
  localparam logic [3:0] ALU_SUB  = 4'd1;
  localparam logic [3:0] ALU_SLL  = 4'd2;
  localparam logic [3:0] ALU_SLT  = 4'd3;
  localparam logic [3:0] ALU_SLTU = 4'd4;
  localparam logic [3:0] ALU_XOR  = 4'd5;
  localparam logic [3:0] ALU_SRL  = 4'd6;
  localparam logic [3:0] ALU_SRA  = 4'd7;
  localparam logic [3:0] ALU_OR   = 4'd8;
  localparam logic [3:0] ALU_AND  = 4'd9;

  // ---------------------------------------------------------------------------
  // Selección de forwarding (Sección 5.4)
  // ---------------------------------------------------------------------------
  localparam logic [1:0] FWD_NONE  = 2'b00;  // dato leído en ID
  localparam logic [1:0] FWD_MEMWB = 2'b01;  // dato de WB
  localparam logic [1:0] FWD_EXMEM = 2'b10;  // resultado en EX/MEM

  // ---------------------------------------------------------------------------
  // Bits de err_status (Tabla 9.3)
  // ---------------------------------------------------------------------------
  localparam int ERR_ILLEGAL    = 0;
  localparam int ERR_MISALIGNED = 1;
  localparam int ERR_OUT_RANGE  = 2;
  localparam int ERR_FETCH      = 3;

  // ---------------------------------------------------------------------------
  // ctrl_t: 12 bits. El vector todo-cero es una burbuja (Tabla 5.1b).
  // ---------------------------------------------------------------------------
  typedef struct packed {
    logic       reg_write;   // 1 = escribe rd
    logic       mem_read;    // 1 = load
    logic       mem_write;   // 1 = store
    logic       mem_to_reg;  // 0 = result, 1 = load_data
    logic [1:0] alu_src_a;   // 00 rs1, 01 PC, 10 cero
    logic       alu_src_b;   // 0 registro, 1 inmediato
    logic [1:0] alu_op;      // 00 Suma, 10 R, 11 I
    logic       branch;      // branch condicional
    logic       jump;        // JAL/JALR (además selecciona PC+4 como result)
    logic       jalr;        // destino rs1+imm en vez de PC+imm
  } ctrl_t;

  // ---------------------------------------------------------------------------
  // Contenido de los registros de segmentación (Tabla 4.1)
  // ---------------------------------------------------------------------------
  typedef struct packed {
    logic        valid;
    logic [31:0] pc;
    logic [31:0] pc_plus4;
    logic [31:0] instr;
    logic        err_fetch;
  } if_id_t;

  typedef struct packed {
    logic        valid;
    logic [31:0] pc;
    logic [31:0] pc_plus4;
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] imm;
    logic [4:0]  rs1;
    logic [4:0]  rs2;
    logic [4:0]  rd;
    logic [2:0]  funct3;
    logic        funct7b5;
    ctrl_t       ctrl;
    logic        pred_taken;   // constante 0 con always-not-taken
    logic        err_illegal;
    logic        err_fetch;
    logic [31:0] instr;        // solo depuración
  } id_ex_t;

  typedef struct packed {
    logic        valid;
    logic [31:0] result;       // salida de la ALU o PC+4
    logic [31:0] store_data;   // rs2 ya adelantado
    logic [4:0]  rd;
    logic [2:0]  funct3;
    logic        reg_write;
    logic        mem_read;
    logic        mem_write;
    logic        mem_to_reg;
    logic        err_illegal;
    logic        err_fetch;
    logic [31:0] pc;           // solo depuración
    logic [31:0] instr;        // solo depuración
  } ex_mem_t;

  typedef struct packed {
    logic        valid;
    logic [31:0] result;
    logic [31:0] load_data;
    logic [4:0]  rd;
    logic        reg_write;    // ya anulado si la instrucción trae error
    logic        mem_to_reg;
    logic [3:0]  err;          // banderas de la instrucción (formato err_status)
    logic [31:0] pc;           // solo depuración
    logic [31:0] instr;        // solo depuración
  } mem_wb_t;

endpackage
