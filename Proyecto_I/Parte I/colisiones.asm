# ==========================================================================
# Deteccion y tratamiento de colisiones
# ==========================================================================
# en cada cuadro, ANTES de mover la pelota, decidir si
#   1) la pelota salio por un lado  -> alguien anota (se avisa a main.s),
#   2) golpeo una paleta            -> rebota en X y cambia su angulo en Y,
#   3) toca el borde superior/inferior -> rebota en Y.

#
# ESTADO DEL BUCLE PRINCIPAL QUE USA
#   s2 = direccion X de la pelota      (modifica: rebote en una paleta)
#   s3 = contador de movimiento en Y   (modifica: se carga con la zona)
#   s4 / s5 = y superior paleta 1 / 2  (solo lee)
#   s6 / s7 = x / y de la pelota       (solo lee)
#
# CORRECCION RESPECTO AL REPOSITORIO DE REFERENCIA:
#   Alli la zona de impacto se calculaba siempre con la paleta 1 (s4), aun
#   cuando la pelota golpeaba la paleta 2. Aqui se usa la paleta golpeada.
#
# ZONA DE IMPACTO (distancia desde la parte superior de la paleta, 0..5):
#   0,1,2 (TOP_*)    -> la pelota sale hacia ARRIBA
#   3,4,5 (BOTTOM_*) -> la pelota sale hacia ABAJO
#   El numero de zona se usa tal cual como velocidad_bola_y (como en la
#   referencia): zonas bajas = mas rapida en Y. Nota: eso hace que el
#   angulo no sea simetrico entre la parte alta y la baja de la paleta;
#   se dejo igual que la referencia a proposito.
# ==========================================================================

.include "constantes.asm"

.text


# --------------------------------------------------------------------------
# revisar_colisiones
#   Entrada : s2, s3, s4, s5, s6, s7 (ver arriba)
#   Salida  : a0 = SIN_PUNTO | JUGADOR_1 | JUGADOR_2   (jugador que ANOTA)
#               JUGADOR_2 si la pelota llego a PRIM_COLUMNA (el jugador 1 fallo)
#               JUGADOR_1 si la pelota llego a ULT_COLUMNA  (el jugador 2 fallo)
#             Cuando a0 != SIN_PUNTO no se revisa nada mas: main.s debe
#             terminar la ronda y no mover la pelota.
#   Modifica: s2, s3, las variables direccion_bola_y y velocidad_bola_y,
#             a0-a3, a7, t0, t1, t2
# --------------------------------------------------------------------------
.globl revisar_colisiones
revisar_colisiones:
	# ---- 1. La pelota salio por un lado ---------------------------------
	li t0, PRIM_COLUMNA
	beq s6, t0, .colision_anota_j2
	li t0, ULT_COLUMNA
	beq s6, t0, .colision_anota_j1

	# ---- 2. Columna donde puede golpear una paleta ----------------------
	li t0, CHOQUE_IZQUIERDA
	beq s6, t0, .colision_paleta_izq
	addi t0,t0,-1
	beq s6, t0, .colision_paleta_izq
	li t0, CHOQUE_DERECHA
	beq s6, t0, .colision_paleta_der
	addi t0,t0,1
	beq s6, t0, .colision_paleta_der
	j .colision_pared

	.colision_paleta_izq:
		li t1, BOLA_IZQ
		bne s2, t1, .colision_pared
		mv t2, s4               # y superior de la paleta que se golpearia
		li t1, BOLA_DERECHA     # direccion X despues del golpe
		j .colision_paleta_probar

	.colision_paleta_der:
		li t1, BOLA_DERECHA
		bne s2, t1, .colision_pared
		mv t2, s5
		li t1, BOLA_IZQ

	.colision_paleta_probar:
		blt s7, t2, .colision_pared      # la pelota pasa por arriba
		addi t0, t2, LARGO_PALETA        # ultima fila de la paleta
		bgt s7, t0, .colision_pared      # la pelota pasa por abajo

		# --- golpe en la paleta ---
		mv s2, t1                        # rebota en X
		sub t0, s7, t2                   # zona de impacto (0..5)

		li a0, SND_GOLPE_NOTA            # sonido (no toca los registros t)
		li a1, SND_GOLPE_DUR
		li a2, SND_GOLPE_INSTR
		li a3, SND_VOLUMEN
		li a7, SYS_MIDI
		ecall

		mv s3, t0                        # el contador de Y arranca en la zona
		sw t0, velocidad_bola_y, t1      # ... y ese sera su periodo
		li t1, TOP_LOW
		ble t0, t1, .colision_sale_arriba
		li t0, BOLA_ABAJO
		j .colision_guardar_dir_y

	.colision_sale_arriba:
		li t0, BOLA_ARRIBA

	.colision_guardar_dir_y:
		sw t0, direccion_bola_y, t1

	# ---- 3. Borde superior / inferior ------------------------------------
	.colision_pared:
		li t0, LII
		beq s7, t0, .colision_pared_toca
		li t0, LS
		bne s7, t0, .colision_ninguna

	.colision_pared_toca:
		# Solo se invierte cuando la pelota esta por moverse en Y en este
		# cuadro (contador <= VELOCIDAD_CHOQUE); si no, se invertiria dos
		# veces y la pelota se quedaria pegada al borde.
		li t0, VELOCIDAD_CHOQUE
		bgt s3, t0, .colision_ninguna
		lw t0, direccion_bola_y
		sub t0, zero, t0                 # invierte el sentido en Y
		sw t0, direccion_bola_y, t1

	.colision_ninguna:
		li a0, SIN_PUNTO
		jr ra

	.colision_anota_j1:
		li a0, JUGADOR_1
		jr ra

	.colision_anota_j2:
		li a0, JUGADOR_2
		jr ra
