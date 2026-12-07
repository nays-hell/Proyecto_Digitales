`timescale 1ns/1ps
// =============================================================================
// instr_mem.sv - Memoria de instrucciones (Secciones 7.2 y 8)
// 4 KB = 1024 palabras de 32 bits, lectura combinacional, solo inicialización.
// Usa addr[11:2] como índice de palabra. El chequeo de rango y alineación lo
// hace la etapa IF (err_fetch); aquí no se valida la dirección.
// =============================================================================
module instr_mem #(
  parameter int    DEPTH     = 1024,
  parameter        INIT_FILE = ""      // archivo $readmemh opcional
) (
  input  logic [31:0] addr,
  output logic [31:0] rdata
);
  logic [31:0] mem [0:DEPTH-1];

  // Todo en cero (0x00000000 es ilegal) y luego el programa, si se indicó.
  initial begin
    for (int i = 0; i < DEPTH; i++) mem[i] = 32'h0;
    if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
  end

  assign rdata = mem[addr[$clog2(DEPTH)+1:2]];

endmodule
