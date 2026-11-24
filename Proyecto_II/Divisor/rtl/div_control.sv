`timescale 1ns/1ps
// Unidad de control del divisor (FSM + contador de repeticiones).
// Ver docs/02_arquitectura_divisor.md, sección 3.
module div_control #(
    parameter int N = 32
) (
    input  logic clk,
    input  logic rst_n,
    input  logic start,
    input  logic rem_neg,      // "test": bit de signo (65) del Residuo
    // Control de los registros
    output logic load,         // carga Divisor/Residuo, limpia Cociente
    output logic rem_write,
    output logic alu_op,       // 0 = resta, 1 = suma
    output logic div_shift,
    output logic q_shift,
    output logic q_bit,
    // Estado hacia afuera
    output logic busy,
    output logic done
);
    localparam int REPS = N + 1;                  // 33 repeticiones
    localparam int CW   = $clog2(REPS + 1);

    typedef enum logic [2:0] {
        IDLE    = 3'd0,
        SUB     = 3'd1,
        TEST    = 3'd2,
        RESTORE = 3'd3,
        DONE    = 3'd4
    } state_t;

    state_t        state, next;
    logic [CW-1:0] count;
    logic          last;
    logic          count_inc;

    assign last = (count == CW'(REPS - 1));

    // Registro de estado y contador
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            count <= '0;
        end else begin
            state <= next;
            if (load)           count <= '0;
            else if (count_inc) count <= count + 1'b1;
        end
    end

    // Lógica de siguiente estado y salidas
    always_comb begin
        next      = state;
        load      = 1'b0;
        rem_write = 1'b0;
        alu_op    = 1'b0;
        div_shift = 1'b0;
        q_shift   = 1'b0;
        q_bit     = 1'b0;
        count_inc = 1'b0;
        busy      = 1'b0;
        done      = 1'b0;

        case (state)
            IDLE: begin
                if (start) begin
                    load = 1'b1;
                    next = SUB;
                end
            end

            SUB: begin                       // Paso 1
                busy      = 1'b1;
                alu_op    = 1'b0;
                rem_write = 1'b1;
                next      = TEST;
            end

            TEST: begin
                busy = 1'b1;
                if (rem_neg) begin
                    next = RESTORE;
                end else begin               // Paso 2a + paso 3
                    q_shift   = 1'b1;
                    q_bit     = 1'b1;
                    div_shift = 1'b1;
                    count_inc = 1'b1;
                    if (last) next = DONE;
                    else      next = SUB;
                end
            end

            RESTORE: begin                   // Paso 2b + paso 3
                busy      = 1'b1;
                alu_op    = 1'b1;
                rem_write = 1'b1;
                q_shift   = 1'b1;
                q_bit     = 1'b0;
                div_shift = 1'b1;
                count_inc = 1'b1;
                if (last) next = DONE;
                else      next = SUB;
            end

            DONE: begin
                done = 1'b1;
                next = IDLE;
            end

            default: next = IDLE;
        endcase
    end
endmodule
