`timescale 1ns/1ps
// =============================================================================
// hazard_unit.sv - Unidad de detección de riesgos (Sección 5.3, Tabla 5.3)
//
// Prioridad: halt > redirección > stall load-use.
//   stall       = idex.mem_read & (idex.rd != 0) &
//                 (idex.rd == ifid.rs1 | idex.rd == ifid.rs2)
//   halt        = fault | halted
//   pc_write_en = !halt & (redirect | !stall)
//   ifid_en     = !halt & !stall
//   ifid_flush  = !halt & redirect
//   idex_bubble = !halt & (redirect | stall)
//
// También guarda el estado de error (Secciones 9.3 y 9.4), porque es la
// unidad que gobierna la detención:
//   halted     : se activa con la primera falla en MEM; solo rst lo limpia.
//   err_status : bits persistentes, se acumulan con cada falla registrada.
// =============================================================================
module hazard_unit (
  input  logic       clk,
  input  logic       rst,
  // Load-use
  input  logic       idex_mem_read,
  input  logic [4:0] idex_rd,
  input  logic [4:0] ifid_rs1,
  input  logic [4:0] ifid_rs2,
  // Cambio de flujo
  input  logic       redirect_valid,
  // Errores
  input  logic       fault,
  input  logic [3:0] fault_bits,
  // Control del pipeline
  output logic       stall,
  output logic       halt,
  output logic       pc_write_en,
  output logic       ifid_en,
  output logic       ifid_flush,
  output logic       idex_en,
  output logic       idex_bubble,
  output logic       exmem_en,
  // Estado de error
  output logic       halted,
  output logic [3:0] err_status
);

  assign stall = idex_mem_read && (idex_rd != 5'd0) &&
                 ((idex_rd == ifid_rs1) || (idex_rd == ifid_rs2));

  assign halt        = fault | halted;
  assign pc_write_en = ~halt & (redirect_valid | ~stall);
  assign ifid_en     = ~halt & ~stall;
  assign ifid_flush  = ~halt & redirect_valid;
  assign idex_en     = ~halt;
  assign idex_bubble = ~halt & (redirect_valid | stall);
  assign exmem_en    = ~halt;

  always_ff @(posedge clk) begin
    if (rst) begin
      halted     <= 1'b0;
      err_status <= 4'b0000;
    end else if (fault) begin
      halted     <= 1'b1;
      err_status <= err_status | fault_bits;
    end
  end

endmodule
