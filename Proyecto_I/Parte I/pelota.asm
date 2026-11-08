# ==========================================================================
# Movimiento de la pelota
# ==========================================================================
# avanzar la pelota un paso por cuadro de juego. NO decide
# rebotes ni puntos
#
# COMO SE MUEVE
#   - En X avanza SIEMPRE una columna por cuadro (s6 = s6 + s2).
#   - En Y usa un contador (s3): en cada cuadro se le suma
#     CONTROL_VELOCIDAD (-1); cuando llega a 0 o menos, la pelota avanza una
#     fila (direccion_bola_y) y el contador se recarga con velocidad_bola_y.
#     Un valor pequeno en velocidad_bola_y = se mueve mas rapido en Y
#     (0 y 1 = una fila por cuadro; 2 = una fila cada 2 cuadros; etc.).
#
#
# ESTADO DEL BUCLE PRINCIPAL QUE USA
#   s2 = direccion X (BOLA_DERECHA / BOLA_IZQ)       (solo lee)
#   s3 = contador de movimiento en Y                 (modifica)
#   s6 = x de la pelota                              (modifica)
#   s7 = y de la pelota                              (modifica)
# ==========================================================================

.include "constantes.asm"

.text


# --------------------------------------------------------------------------
# mover_pelota
#   Borra la pelota de su posicion, la avanza y la pinta en la nueva.
#   Entrada : s2, s3, s6, s7   y las variables direccion_bola_y y
#             velocidad_bola_y
#   Salida  : s3, s6, s7 actualizados
#   Modifica: s3, s6, s7, a0, a1, a2, t0, t1
#   Puede dejar un pixel de paleta borrado si la pelota estaba sobre ella:
#   por eso el bucle principal repinta las paletas despues de moverla.
# --------------------------------------------------------------------------

.globl mover_pelota
mover_pelota:
	addi sp, sp, -4
	sw ra, 0(sp)

	mv a0, s6                   # borra la pelota de donde estaba
	mv a1, s7
	jal borrar_punto

	add s6, s6, s2              # avanza en X
	li t0, CONTROL_VELOCIDAD
	add s3, s3, t0              # cuenta regresiva para moverse en Y
	bgtz s3, .pelota_pintar     # todavia no toca moverse en Y

	.pelota_mover_y:
		lw t0, direccion_bola_y
		add s7, s7, t0
		lw s3, velocidad_bola_y # recarga el contador

	.pelota_pintar:
		mv a0, s6
		mv a1, s7
		lw a2, color_celeste
		jal dibujar_punto

	lw ra, 0(sp)
	addi sp, sp, 4
	jr ra
