`timescale 1ns/1ps
// =============================================================================
// data_mem.sv - Memoria de datos (Secciones 7.2, 8.2 y 8.4)
// 4 KB = 1024 palabras de 32 bits. Lectura combinacional; escritura síncrona
// en el flanco de subida, solo en los bytes con byte_en = 1.
// Lectura y escritura en el mismo ciclo a la misma dirección: la lectura
// devuelve el dato anterior (la escritura es visible después del flanco).
// =============================================================================
module data_mem #(
  parameter int    DEPTH     = 1024,
  parameter        INIT_FILE = ""
) (
  input  logic        clk,
  input  logic [31:0] addr,
  input  logic [31:0] wdata,
  input  logic [3:0]  byte_en,
  input  logic        we,
  output logic [31:0] rdata
);
  localparam int AW = $clog2(DEPTH);

  logic [31:0]   mem [0:DEPTH-1];
  logic [AW-1:0] widx;

  assign widx = addr[AW+1:2];

  initial begin
    for (int i = 0; i < DEPTH; i++) mem[i] = 32'h0;
    if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
  end

  always_ff @(posedge clk) begin
    if (we) begin
      if (byte_en[0]) mem[widx][7:0]   <= wdata[7:0];
      if (byte_en[1]) mem[widx][15:8]  <= wdata[15:8];
      if (byte_en[2]) mem[widx][23:16] <= wdata[23:16];
      if (byte_en[3]) mem[widx][31:24] <= wdata[31:24];
    end
  end

  assign rdata = mem[widx];

endmodule
