`timescale 1ns/1ps
// =============================================================================
// stage_mem.sv - Etapa MEM (Sección 4.3.4)
// Byte enables, alineación del dato de escritura, extensión de signo/cero,
// detección de accesos desalineados y fuera de rango, y señal de falla.
// La memoria de datos está en top y se conecta por los puertos dmem_*.
// =============================================================================
module stage_mem (
  input  logic        valid,
  input  logic [31:0] addr,          // EX/MEM.result
  input  logic [31:0] store_data,
  input  logic        mem_read,
  input  logic        mem_write,
  input  logic        reg_write,
  input  logic [2:0]  funct3,
  input  logic        err_illegal,   // heredado de ID
  input  logic        err_fetch,     // heredado de IF
  input  logic        halted,
  // Memoria de datos
  output logic [31:0] dmem_addr,
  output logic [31:0] dmem_wdata,
  output logic [3:0]  dmem_be,
  output logic        dmem_we,
  input  logic [31:0] dmem_rdata,
  // Resultados
  output logic [31:0] load_data,
  output logic        err_misaligned,
  output logic        err_out_of_range,
  output logic        fault,         // la instrucción en MEM tiene algún error
  output logic [3:0]  err_bits,      // en formato err_status (Tabla 9.3)
  output logic        reg_write_out, // RegWrite anulado si hay error
  output logic        valid_out      // 0 una vez detenido el procesador
);
  import rv32i_pkg::*;

  logic access;
  logic [7:0]  byte_sel;
  logic [15:0] half_sel;

  assign access = valid & (mem_read | mem_write);

  // ------------------------------------------------------ Errores de acceso
  // funct3[1:0]: 00 byte, 01 media palabra, 10 palabra
  always_comb begin
    case (funct3[1:0])
      2'b01:   err_misaligned = access & addr[0];
      2'b10:   err_misaligned = access & (addr[1:0] != 2'b00);
      default: err_misaligned = 1'b0;
    endcase
  end
  assign err_out_of_range = access & (addr[31:12] != 20'h0);

  assign err_bits[ERR_ILLEGAL]    = valid & err_illegal;
  assign err_bits[ERR_MISALIGNED] = err_misaligned;
  assign err_bits[ERR_OUT_RANGE]  = err_out_of_range;
  assign err_bits[ERR_FETCH]      = valid & err_fetch;
  assign fault = |err_bits;

  // ------------------------------------------------ Escritura (Tabla 8.2)
  assign dmem_addr = addr;
  assign dmem_we   = valid & mem_write & ~err_misaligned & ~err_out_of_range & ~halted;

  always_comb begin
    case (funct3[1:0])
      2'b00: begin   // SB
        dmem_be    = 4'b0001 << addr[1:0];
        dmem_wdata = {4{store_data[7:0]}};
      end
      2'b01: begin   // SH
        dmem_be    = addr[1] ? 4'b1100 : 4'b0011;
        dmem_wdata = {2{store_data[15:0]}};
      end
      default: begin // SW
        dmem_be    = 4'b1111;
        dmem_wdata = store_data;
      end
    endcase
  end

  // --------------------------------------------------- Lectura (Tabla 8.3)
  always_comb begin
    case (addr[1:0])
      2'b00:   byte_sel = dmem_rdata[7:0];
      2'b01:   byte_sel = dmem_rdata[15:8];
      2'b10:   byte_sel = dmem_rdata[23:16];
      default: byte_sel = dmem_rdata[31:24];
    endcase
    half_sel = addr[1] ? dmem_rdata[31:16] : dmem_rdata[15:0];

    case (funct3)
      3'b000:  load_data = {{24{byte_sel[7]}}, byte_sel};   // LB
      3'b001:  load_data = {{16{half_sel[15]}}, half_sel};  // LH
      3'b100:  load_data = {24'h0, byte_sel};               // LBU
      3'b101:  load_data = {16'h0, half_sel};               // LHU
      default: load_data = dmem_rdata;                      // LW
    endcase
  end

  // ------------------------------------------------- Hacia MEM/WB
  assign reg_write_out = reg_write & ~fault;
  assign valid_out     = valid & ~halted;

endmodule
