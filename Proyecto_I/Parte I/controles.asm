# ==========================================================================
# Lectura del teclado (Keyboard and Display MMIO Simulator)
# ==========================================================================
# leer teclas y traducirlas a direcciones de paleta, mas
# las esperas de tiempo asociadas a la entrada.
#
# CONTROLES (RARS no tiene D-Pad: se usan las teclas de la referencia)
#   Jugador 1 (izquierda): W = arriba    S = abajo
#   Jugador 2 (derecha)  : O = arriba    L = abajo
#   Espacio: empezar / volver al titulo
#
# USO EN RARS: Tools -> Keyboard and Display MMIO Simulator -> Connect to
# Program, y escribir en el cuadro de texto de ABAJO de esa ventana.

# ESTADO DEL BUCLE PRINCIPAL QUE USA
#   s0 = direccion de la paleta 1    (modifica)
#   s1 = direccion de la paleta 2    (modifica)
# ==========================================================================

.include "constantes.asm"

.text


# --------------------------------------------------------------------------
# eliminar_tecla_press      (nombre original)
#   Borra el ultimo caracter recibido.
#   Modifica: t0
# --------------------------------------------------------------------------
.globl eliminar_tecla_press
eliminar_tecla_press:
	sw zero, INPUT_TECLA, t0
	jr ra


# --------------------------------------------------------------------------
# eliminar_status_tecla   
#   Marca que ya no hay una tecla pendiente por leer.
#   Modifica: t0
# --------------------------------------------------------------------------
.globl eliminar_status_tecla
eliminar_status_tecla:
	sw zero, STATUS_TECLA, t0
	jr ra


# --------------------------------------------------------------------------
# esperar_tecla             
#   Espera, sin limite de tiempo, a que se presione la barra espaciadora.
#   Cualquier otra tecla se descarta.
#   Entrada : ninguna
#   Salida  : ninguna (al volver, el teclado queda limpio)
#   Modifica: t0, t1, t2
# --------------------------------------------------------------------------
.globl esperar_tecla
esperar_tecla:
	lw t0, STATUS_TECLA
	blez t0, esperar_tecla      # no hay tecla: sigue esperando
	lw t1, INPUT_TECLA
	li t2, ASCII_ESP
	bne t1, t2, .esperar_tecla_otra
	sw zero, STATUS_TECLA, t0
	sw zero, INPUT_TECLA, t0
	jr ra

	.esperar_tecla_otra:
		sw zero, STATUS_TECLA, t0
		j esperar_tecla


# --------------------------------------------------------------------------
# leer_teclas
#   Si hay una tecla pendiente, la lee y actualiza la direccion de la
#   paleta que le corresponde. Una tecla que no es de juego se ignora.
#   La paleta sigue en esa direccion hasta chocar con su limite o hasta que
#   se presione la otra tecla de ese jugador.
#   Entrada : ninguna (lee STATUS_TECLA e INPUT_TECLA)
#   Salida  : s0 y/o s1 actualizados
#   Modifica: s0, s1, t0, t1   (nada mas)
# --------------------------------------------------------------------------
.globl leer_teclas
leer_teclas:
	lw t0, STATUS_TECLA
	blez t0, .leer_teclas_fin   # no hay tecla nueva
	lw t0, INPUT_TECLA

	li t1, ASCII_W
	beq t0, t1, .leer_j1_arriba
	li t1, ASCII_S
	beq t0, t1, .leer_j1_abajo
	li t1, ASCII_O
	beq t0, t1, .leer_j2_arriba
	li t1, ASCII_L
	beq t0, t1, .leer_j2_abajo
	j .leer_teclas_limpiar      # tecla sin funcion en el juego

	.leer_j1_arriba:
		li s0, ARRIBA
		li t2, PASOS_POR_TECLA
		sw t2, pasos_p1, t0
		j .leer_teclas_limpiar
	.leer_j1_abajo:
		li s0, ABAJO
		li t2, PASOS_POR_TECLA
		sw t2, pasos_p1, t0
		j .leer_teclas_limpiar
	.leer_j2_arriba:
		li s1, ARRIBA
		li t2, PASOS_POR_TECLA
		sw t2, pasos_p2, t0
		j .leer_teclas_limpiar
	.leer_j2_abajo:
		li s1, ABAJO
		li t2, PASOS_POR_TECLA
		sw t2, pasos_p2, t0

	.leer_teclas_limpiar:
		sw zero, STATUS_TECLA, t1   # tecla ya atendida

	.leer_teclas_fin:
	jr ra


# --------------------------------------------------------------------------
# esperar_y_leer
#   Marca el ritmo del juego: TICKS_ESPERA pausas de MS_TICK milisegundos y,
#   despues de cada una, revisa si se presiono una tecla.
#   Entrada : ninguna
#   Salida  : s0 y/o s1 actualizados
#   Modifica: s0, s1, a0, a7, t0, t1, t2
# --------------------------------------------------------------------------
.globl esperar_y_leer
esperar_y_leer:
	addi sp, sp, -4
	sw ra, 0(sp)

	li t2, TICKS_ESPERA         # leer_teclas no toca t2

	.esperar_y_leer_loop:
		blez t2, .esperar_y_leer_fin
		li a0, MS_TICK
		li a7, SYS_SLEEP
		ecall
		addi t2, t2, -1
		jal leer_teclas
		j .esperar_y_leer_loop

	.esperar_y_leer_fin:
	lw ra, 0(sp)
	addi sp, sp, 4
	jr ra
