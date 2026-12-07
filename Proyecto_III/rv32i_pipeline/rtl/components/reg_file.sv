`timescale 1ns/1ps
// =============================================================================
// reg_file.sv - Banco de registros (Sección 4.4.3, RA-16)
// 32 x 32 bits, x0 cableado a cero, dos lecturas combinacionales, una escritura
// síncrona y bypass WB-a-ID: si WB escribe el registro que ID lee en el mismo
// ciclo, la lectura devuelve el dato nuevo.
// =============================================================================
module reg_file (
  input  logic        clk,
  input  logic [4:0]  rs1,
  input  logic [4:0]  rs2,
  output logic [31:0] rs1_data,
  output logic [31:0] rs2_data,
  input  logic        we,
  input  logic [4:0]  rd,
  input  logic [31:0] wd
);
  logic [31:0] regs [0:31];

  // Valor inicial en cero (válido en FPGA como valor de configuración).
  // Los programas no deben depender de él, pero hace la simulación determinista.
  initial begin
    for (int i = 0; i < 32; i++) regs[i] = 32'h0;
  end

  always_ff @(posedge clk) begin
    if (we && rd != 5'd0) regs[rd] <= wd;
  end

  assign rs1_data = (rs1 == 5'd0)               ? 32'h0 :
                    (we && rd == rs1)           ? wd    : regs[rs1];
  assign rs2_data = (rs2 == 5'd0)               ? 32'h0 :
                    (we && rd == rs2)           ? wd    : regs[rs2];

endmodule
