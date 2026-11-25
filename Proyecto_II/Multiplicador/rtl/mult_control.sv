// Control: FSM IDLE / RUN / DONE + contador de repeticiones.
//  IDLE: si start -> load + clear, contador = 0, pasa a RUN
//  RUN : write = mult0; shift_l y shift_r; contador + 1; contador = 31 -> DONE
//  DONE: done = 1 durante un ciclo; vuelve a IDLE
// busy = 1 en RUN y DONE (start se ignora mientras busy = 1).
module mult_control (
    input  logic clk,
    input  logic rst_n,
    input  logic start,
    input  logic mult0,
    output logic load,
    output logic clear,
    output logic write,
    output logic shift_l,
    output logic shift_r,
    output logic busy,
    output logic done
);
    typedef enum logic [1:0] {IDLE, RUN, DONE} state_t;
    state_t state, next_state;
    logic [4:0] contador;          // 0..31
    logic       ultimo;

    assign ultimo = (contador == 5'd31);

    // Registro de estado y contador
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= IDLE;
            contador <= 5'd0;
        end else begin
            state <= next_state;
            if (state == IDLE)     contador <= 5'd0;
            else if (state == RUN) contador <= contador + 5'd1;
        end
    end

    // Transiciones
    always_comb begin
        next_state = state;
        case (state)
            IDLE:    if (start)  next_state = RUN;
            RUN:     if (ultimo) next_state = DONE;
            DONE:                next_state = IDLE;
            default:             next_state = IDLE;
        endcase
    end

    // Salidas (Moore, salvo load/clear que dependen de start en IDLE)
    always_comb begin
        load    = 1'b0;
        clear   = 1'b0;
        write   = 1'b0;
        shift_l = 1'b0;
        shift_r = 1'b0;
        busy    = 1'b0;
        done    = 1'b0;
        case (state)
            IDLE: begin
                load  = start;
                clear = start;
            end
            RUN: begin
                write   = mult0;
                shift_l = 1'b1;
                shift_r = 1'b1;
                busy    = 1'b1;
            end
            DONE: begin
                done = 1'b1;
                busy = 1'b1;
            end
            default: ;
        endcase
    end
endmodule