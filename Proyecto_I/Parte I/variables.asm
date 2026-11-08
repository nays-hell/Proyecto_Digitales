
.include "constantes.asm"    # solo para BOLA_DERECHA

.data

# --- Colores (formato 0x00RRGGBB), nombres originales -------------------
.globl color_blanco, color_negro, color_rojo, color_celeste, color_naranja, color_morado, color_verde
color_blanco:  .word 0x00ffffff
color_negro:   .word 0x00000000
color_rojo:    .word 0x00ff0000
color_celeste: .word 0x0000ffff
color_naranja: .word 0x00ffa500
color_morado:  .word 0x007200d6
color_verde:   .word 0x0000d64e


# --- Estado del juego ------------------------------------------------------
.globl modo_jugador, direccion_bola_x, velocidad_bola_y, direccion_bola_y
modo_jugador:     .word 0              # 2 = DOS_JUGADORES
direccion_bola_x: .word BOLA_DERECHA   # la bola empieza hacia la derecha
velocidad_bola_y: .word -1             # pasos de espera antes de mover en Y
direccion_bola_y: .word -1             # la bola empieza hacia arriba

# --- Marcador ---------------------------------------------------------------
.globl p1_score, p2_score
p1_score: .word 0
p2_score: .word 0

# --- Computadora (reservado: modo de un jugador aun no implementado) --------
.globl contador, velocidad_compu, nivel
contador:        .word 0
velocidad_compu: .word 0   # se usa despues del primer choque
nivel:           .word 6


# --- Control de palteas -----------------------------------------------------
.globl pasos_p1, pasos_p2
pasos_p1: .word 0
pasos_p2: .word 0










