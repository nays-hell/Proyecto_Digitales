
# Posicion y movimiento de las paletas (jugadores)

# decidir hacia donde y cuanto se mueve cada paleta y
# respetar sus limites. Para pintar usa pantalla.s (pintar_paleta,
# borrar_punto).
#

#
# ESTADO DEL BUCLE PRINCIPAL QUE USAN LAS RUTINAS actualizar_paleta_*:
#   s0 / s1 = direccion de la paleta 1 / 2    (QUIETO, ARRIBA, ABAJO)
#   s4 / s5 = y superior de la paleta 1 / 2


.include "constantes.asm"

.text


# --------------------------------------------------------------------------
# mover_paleta     (rutina general, no depende de s0-s7)
#   Mueve una paleta un paso en su direccion y la vuelve a pintar completa.
#   Si ya esta en el limite (LSP o LIP) no se mueve y la direccion pasa a
#   QUIETO. La paleta se pinta siempre, aunque este quieta.
#   Entrada : a0 = x de la paleta     a1 = y superior actual
#             a2 = color              a3 = direccion (QUIETO/ARRIBA/ABAJO)
#   Salida  : a0 = nueva y superior   a1 = direccion resultante
#   Modifica: a0-a3, t0, t1   (s0-s3 se guardan y restauran)
#   Un valor de direccion distinto de QUIETO/ABAJO se trata como ARRIBA,

# --------------------------------------------------------------------------
.globl mover_paleta
mover_paleta:
	addi sp, sp, -20
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	sw s2, 12(sp)
	sw s3, 16(sp)

	mv s0, a0                   # x
	mv s1, a1                   # y superior
	mv s2, a2                   # color
	mv s3, a3                   # direccion

	li t0, QUIETO
	beq s3, t0, .mover_paleta_quieta
	li t0, ABAJO
	beq s3, t0, .mover_paleta_abajo

	.mover_paleta_arriba:
		mv a0, s0               # borra el pixel de abajo
		addi a1, s1, LARGO_PALETA
		jal borrar_punto

		li t0, LSP
		beq s1, t0, .mover_paleta_quieta
		addi s1, s1, -1         # sube una fila
		j .mover_paleta_pintar

	.mover_paleta_abajo:
		mv a0, s0               # borra el pixel de arriba
		mv a1, s1
		jal borrar_punto

		li t0, LIP
		beq s1, t0, .mover_paleta_quieta
		addi s1, s1, 1          # baja una fila
		j .mover_paleta_pintar

	.mover_paleta_quieta:
		li s3, QUIETO

	.mover_paleta_pintar:
		mv a0, s0
		mv a1, s1
		mv a2, s2
		jal pintar_paleta

	mv a0, s1                   # nueva y superior
	mv a1, s3                   # direccion resultante

	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	lw s3, 16(sp)
	addi sp, sp, 20
	jr ra


# --------------------------------------------------------------------------
# actualizar_paleta_j1
#   Mueve y pinta la paleta del jugador 1 (izquierda, color_morado).
#   Lee    : s0 (direccion), s4 (y superior)
#   Modifica: s0 y s4 con los nuevos valores; a0-a3, t0, t1
# --------------------------------------------------------------------------
.globl actualizar_paleta_j1
actualizar_paleta_j1:
	addi sp, sp, -4
	sw ra, 0(sp)
	
	lw t0, pasos_p1
	beqz t0, .j1_quieta
	addi t0,t0,-1
	sw t0, pasos_p1, t1
	j .j1_mover
	
	.j1_quieta:
		li s0, QUIETO
	
	.j1_mover:
		li a0, JUG_1_PX
		mv a1, s4
		lw a2, color_morado
		mv a3, s0
		jal mover_paleta
		mv s4, a0
		mv s0, a1

	lw ra, 0(sp)
	addi sp, sp, 4
	jr ra


# --------------------------------------------------------------------------
# actualizar_paleta_j2
#   Mueve y pinta la paleta del jugador 2 (derecha, color_naranja).
#   Lee    : s1 (direccion), s5 (y superior)
#   Modifica: s1 y s5 con los nuevos valores; a0-a3, t0, t1
# --------------------------------------------------------------------------
.globl actualizar_paleta_j2
actualizar_paleta_j2:
	addi sp, sp, -4
	sw ra, 0(sp)
	
	lw t0, pasos_p2
	beqz t0, .j2_quieta
	addi t0,t0,-1
	sw t0, pasos_p2, t1
	j .j2_mover
	
	.j2_quieta:
		li s1, QUIETO
	
	.j2_mover:
		li a0, JUG_2_PX
		mv a1, s5
		lw a2, color_naranja
		mv a3, s1
		jal mover_paleta
		mv s5, a0
		mv s1, a1

	lw ra, 0(sp)
	addi sp, sp, 4
	jr ra
