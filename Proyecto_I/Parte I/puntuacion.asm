# ==========================================================================
# Marcador y condicion de victoria
# ==========================================================================
# llevar los puntos de cada jugador y decidir si alguien
# gano. El dibujo del marcador esta en pantalla.s (dibujar_marcador).


.include "constantes.asm"

.text


# --------------------------------------------------------------------------
# anotar_punto
#   Suma un punto al jugador que anota y fija hacia donde saldra la pelota
#   en la siguiente ronda (como en la referencia: hacia el jugador que
#   acaba de anotar).
#   Entrada : a0 = JUGADOR_1 o JUGADOR_2 (el que ANOTA; es lo que devuelve
#             revisar_colisiones)
#   Salida  : a0 = SIN_GANADOR si la partida sigue, o el numero del jugador
#             que llego a GANADOR puntos
#   Modifica: a0, t0, t1
#   Termina con "j determinar_ganador" (salto sin guardar ra): esa rutina
#   regresa directamente a quien llamo a anotar_punto.
# --------------------------------------------------------------------------
.globl anotar_punto
anotar_punto:
	li t0, JUGADOR_1
	beq a0, t0, .anotar_j1

	.anotar_j2:
		lw t0, p2_score
		addi t0, t0, 1
		sw t0, p2_score, t1
		li t0, BOLA_DERECHA         # la proxima pelota va hacia el jugador 2
		sw t0, direccion_bola_x, t1
		j determinar_ganador

	.anotar_j1:
		lw t0, p1_score
		addi t0, t0, 1
		sw t0, p1_score, t1
		li t0, BOLA_IZQ             # la proxima pelota va hacia el jugador 1
		sw t0, direccion_bola_x, t1
		j determinar_ganador


# --------------------------------------------------------------------------
# determinar_ganador
#   Entrada : ninguna (lee p1_score y p2_score)
#   Salida  : a0 = JUGADOR_1, JUGADOR_2 o SIN_GANADOR
#   Modifica: a0, t0, t1
# --------------------------------------------------------------------------
.globl determinar_ganador
determinar_ganador:
	li t1, GANADOR
	lw t0, p1_score
	bge t0, t1, .ganador_j1
	lw t0, p2_score
	bge t0, t1, .ganador_j2
	li a0, SIN_GANADOR
	jr ra

	.ganador_j1:
		li a0, JUGADOR_1
		jr ra

	.ganador_j2:
		li a0, JUGADOR_2
		jr ra


# --------------------------------------------------------------------------
# reiniciar_marcador
#   Pone en cero los puntos de ambos jugadores (nueva partida).
#   Modifica: t0
# --------------------------------------------------------------------------
.globl reiniciar_marcador
reiniciar_marcador:
	sw zero, p1_score, t0
	sw zero, p2_score, t0
	jr ra


# --------------------------------------------------------------------------
# reproducir_sonido_punto
#   Suena cuando alguien anota y la partida continua.
#   Modifica: a0-a3, a7
# --------------------------------------------------------------------------
.globl reproducir_sonido_punto
reproducir_sonido_punto:
	li a0, SND_PUNTO_NOTA
	li a1, SND_PUNTO_DUR
	li a2, SND_PUNTO_INSTR
	li a3, SND_VOLUMEN
	li a7, SYS_MIDI
	ecall
	jr ra