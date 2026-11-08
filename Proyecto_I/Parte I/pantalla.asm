# ==========================================================================
# Rutinas graficas del Pong sobre el Bitmap Display de RARS
# ==========================================================================
# unicamente DIBUJAR. No lee teclas, no mueve objetos, no
# decide colisiones ni puntos. Quien llama dice QUE dibujar y DONDE.
#
#
# ENSAMBLADO: este archivo se ensambla junto a main.s y variables.s
# (Settings -> Assemble all files in directory).
#
# CONVENCION GENERAL DE LAS RUTINAS
#   - Argumentos en a0-a3; ninguna rutina devuelve valores.
#   - Los registros s0-s7 SIEMPRE se preservan (si una rutina usa alguno, lo
#     guarda en la pila), asi el estado del bucle principal no se pierde.
#   - ra se preserva en las rutinas que llaman a otras (jal).
#   - t0-t3 y a0-a3 pueden quedar modificados: se indica en cada rutina.
#
# RUTINAS
#   limpiar_tablero          pinta de negro toda la pantalla
#   dibujar_punto            pinta un pixel (x, y, color)
#   borrar_punto             pinta un pixel de negro (x, y)
#   dibujar_linea_h          linea horizontal
#   dibujar_linea_v          linea vertical
#   pintar_paleta            dibuja una paleta completa (x, y superior, color)
#   dibujar_marcador         dibuja los puntos de un jugador
#   dibujar_marcadores       dibuja los puntos de ambos jugadores
#   dibujar_pantalla_inicio  titulo PONG con lineas decorativas
#   dibujar_escena_inicial   marcadores + paletas + pelota al empezar ronda
#   dibujar_pantalla_fin     "P1 WINS" / "P2 WINS"
#
# NOTA: no hace falta una rutina "inicializar_pantalla". El Bitmap Display no
# tiene registros de configuracion: se configura a mano en RARS (ver
# constantes.s) y la memoria a partir de gp ya es la pantalla.
# ==========================================================================

.include "constantes.asm"

.text


# --------------------------------------------------------------------------
# limpiar_tablero
#   Entrada : ninguna
#   Salida  : ninguna (toda la pantalla queda en color_negro)
#   Modifica: t0, t1, t2, t3
# --------------------------------------------------------------------------
.globl limpiar_tablero
limpiar_tablero:
	lw t0, color_negro
	li t1, PIXELES_TOTALES      # (en realidad son bytes: 64 * 32 * 4)
	li t2, CUATRO_BYTES

	.limpiar_loop:
		sub t1, t1, t2          # retrocede una palabra
		add t3, t1, gp
		sw t0, (t3)
		beqz t1, .limpiar_fin   # llego a la primera palabra (offset 0)
		j .limpiar_loop

	.limpiar_fin:
	jr ra


# --------------------------------------------------------------------------
# dibujar_punto
#   Entrada : a0 = x (0..63)   a1 = y (0..31)   a2 = color (0x00RRGGBB)
#   Salida  : ninguna
#   Modifica: t0, t1   (a0, a1 y a2 se conservan)
#   Direccion = gp + ((y * ANCHO_PANTALLA) + x) * 4
#   No valida limites: quien llama debe pasar x, y dentro de la pantalla.
# --------------------------------------------------------------------------
.globl dibujar_punto
dibujar_punto:
	li t0, DESP_FILA            # y * 64
	sll t0, a1, t0
	add t1, a0, t0              # + x
	li t0, DESP_PALABRA         # * 4 bytes
	sll t1, t1, t0
	add t1, t1, gp
	sw a2, (t1)
	jr ra


# --------------------------------------------------------------------------
# borrar_punto
#   Entrada : a0 = x   a1 = y
#   Salida  : ninguna (el pixel queda en color_negro)
#   Modifica: a2, t0, t1
#   Termina con "j" (salto sin guardar ra): el jr ra de dibujar_punto
#   regresa directamente a quien llamo a borrar_punto.
# --------------------------------------------------------------------------
.globl borrar_punto
borrar_punto:
	lw a2, color_negro
	j dibujar_punto


# --------------------------------------------------------------------------
# dibujar_linea_h
#   Entrada : a0 = x inicial   a1 = y   a2 = color   a3 = x final
#   Salida  : ninguna
#   Modifica: t0, t1           (a0-a3 se conservan si a3 >= a0)
#   Requiere a3 >= a0; si a3 < a0 solo pinta un pixel en x = a3 y deja a0
#   modificado.
#   Pinta de derecha a izquierda, ambos extremos incluidos.
# --------------------------------------------------------------------------
.globl dibujar_linea_h
dibujar_linea_h:
	addi sp, sp, -16
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	sw s2, 12(sp)

	sub s0, a3, a0              # largo - 1
	mv s1, a0                   # x inicial
	li s2, 0

	.linea_h_loop:
		add a0, s1, s0
		jal dibujar_punto
		addi s0, s0, -1
		bge s0, s2, .linea_h_loop

	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	addi sp, sp, 16
	jr ra


# --------------------------------------------------------------------------
# dibujar_linea_v
#   Entrada : a0 = x   a1 = y inicial   a2 = color   a3 = y final
#   Salida  : ninguna
#   Modifica: t0, t1           (a0-a3 se conservan si a3 >= a1)
#   Requiere a3 >= a1; si a3 < a1 solo pinta un pixel en y = a3 y deja a1
#   modificado.
#   Pinta de abajo hacia arriba, ambos extremos incluidos.
# --------------------------------------------------------------------------
.globl dibujar_linea_v
dibujar_linea_v:
	addi sp, sp, -16
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	sw s2, 12(sp)

	sub s0, a3, a1              # largo - 1
	mv s1, a1                   # y inicial
	li s2, 0

	.linea_v_loop:
		add a1, s1, s0
		jal dibujar_punto
		addi s0, s0, -1
		bge s0, s2, .linea_v_loop

	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	addi sp, sp, 16
	jr ra


# --------------------------------------------------------------------------
# pintar_paleta
#   Dibuja una paleta completa (ALTO_PALETA = 6 pixeles: de y a y+LARGO_PALETA).
#   Para borrarla basta llamarla con color_negro.
#   Entrada : a0 = x de la paleta   a1 = y superior   a2 = color
#   Salida  : ninguna
#   Modifica: a3, t0, t1       (a0, a1 y a2 se conservan)
#   Solo dibuja: el movimiento y los limites (LSP, LIP) van en paletas.s.
# --------------------------------------------------------------------------
.globl pintar_paleta
pintar_paleta:
	addi a3, a1, LARGO_PALETA
	j dibujar_linea_v           # salto sin guardar ra (ver borrar_punto)


# --------------------------------------------------------------------------
# dibujar_marcador
#   Un punto por cada tanto del jugador. Los puntos 1..5 van en la fila
#   PUNT_FILA_1 y los puntos 6..9 en la fila PUNT_FILA_2; cada punto esta
#   separado 2 columnas del anterior.
#   Entrada : a0 = puntos del jugador (0..GANADOR)
#             a1 = columna del primer punto (PUNT_COL_P1 o PUNT_COL_P2)
#   Salida  : ninguna
#   Modifica: a0, a1, a2, t0, t1
#   Usa color_blanco. Con 0 puntos no dibuja nada.
#   Con GANADOR puntos o menos, cabe en pantalla en ambos jugadores.
# --------------------------------------------------------------------------
.globl dibujar_marcador
dibujar_marcador:
	addi sp, sp, -16
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	sw s2, 12(sp)

	mv s1, a0                   # puntos totales
	mv s2, a1                   # columna del primer punto
	li s0, 1                    # numero del punto que se dibuja (1..puntos)

	.marcador_loop:
		bgt s0, s1, .marcador_fin
		li t0, PUNT_MAX_FILA_1
		ble s0, t0, .marcador_fila1

	.marcador_fila2:
		li t1, PUNT_INI_FILA_2
		sub t0, s0, t1          # posicion dentro de la fila 2 (0, 1, ...)
		li a1, PUNT_FILA_2
		j .marcador_pintar

	.marcador_fila1:
		addi t0, s0, -1         # posicion dentro de la fila 1 (0, 1, ...)
		li a1, PUNT_FILA_1

	.marcador_pintar:
		li t1, PUNT_DESP
		sll t0, t0, t1          # * 2 columnas
		add a0, t0, s2          # + columna inicial
		lw a2, color_blanco
		jal dibujar_punto
		addi s0, s0, 1
		j .marcador_loop

	.marcador_fin:
	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	addi sp, sp, 16
	jr ra


# --------------------------------------------------------------------------
# dibujar_marcadores
#   Dibuja el marcador de los dos jugadores leyendo p1_score y p2_score.
#   Se llama en cada cuadro del juego: asi la pelota nunca deja un punto del
#   marcador borrado al pasar por encima.
#   Entrada : ninguna
#   Salida  : ninguna
#   Modifica: a0, a1, a2, t0, t1
# --------------------------------------------------------------------------
.globl dibujar_marcadores
dibujar_marcadores:
	addi sp, sp, -4
	sw ra, 0(sp)

	lw a0, p1_score
	li a1, PUNT_COL_P1
	jal dibujar_marcador

	lw a0, p2_score
	li a1, PUNT_COL_P2
	jal dibujar_marcador

	lw ra, 0(sp)
	addi sp, sp, 4
	jr ra


# --------------------------------------------------------------------------
# dibujar_pantalla_inicio
#   Lineas decorativas (rojo / celeste / naranja) arriba y abajo y la
#   palabra PONG. No limpia la pantalla: llamar antes a limpiar_tablero.
#   Entrada : ninguna
#   Salida  : ninguna
#   Modifica: a0-a3, t0, t1
# --------------------------------------------------------------------------
.globl dibujar_pantalla_inicio
dibujar_pantalla_inicio:
	addi sp, sp, -4
	sw ra, 0(sp)

	# Lineas superiores
	li a0, TITULO_X_INI
	li a1, TITULO_SUP_1
	lw a2, color_morado
	li a3, TITULO_X_FIN
	jal dibujar_linea_h

	li a0, TITULO_X_INI
	li a1, TITULO_SUP_2
	lw a2, color_celeste
	li a3, TITULO_X_FIN
	jal dibujar_linea_h

	li a0, TITULO_X_INI
	li a1, TITULO_SUP_3
	lw a2, color_naranja
	li a3, TITULO_X_FIN
	jal dibujar_linea_h

	# Lineas inferiores
	li a0, TITULO_X_INI
	li a1, TITULO_INF_1
	lw a2, color_naranja
	li a3, TITULO_X_FIN
	jal dibujar_linea_h

	li a0, TITULO_X_INI
	li a1, TITULO_INF_2
	lw a2, color_celeste
	li a3, TITULO_X_FIN
	jal dibujar_linea_h

	li a0, TITULO_X_INI
	li a1, TITULO_INF_3
	lw a2, color_morado
	li a3, TITULO_X_FIN
	jal dibujar_linea_h

	# Palabra PONG
	# P
	li a0, TEXTO_PONG_X
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	li a3, TEXTO_PONG_Y
	addi a3, a3, TEXTO_PONG_H
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 4
	li a1, TEXTO_PONG_Y
	addi a1, a1, 1
	lw a2, color_blanco
	addi a3, a1, 2
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 1
	li a1, TEXTO_PONG_Y
	addi a1, a1, 3
	lw a2, color_blanco
	addi a3, a0, 2
	jal dibujar_linea_h

	li a0, TEXTO_PONG_X
	addi a0, a0, 1
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	addi a3, a0, 3
	jal dibujar_linea_h

	# O
	li a0, TEXTO_PONG_X
	addi a0, a0, 6
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	li a3, TEXTO_PONG_Y
	addi a3, a3, TEXTO_PONG_H
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 10
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	li a3, TEXTO_PONG_Y
	addi a3, a3, TEXTO_PONG_H
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 6
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	addi a3, a0, 3
	jal dibujar_linea_h

	li a0, TEXTO_PONG_X
	addi a0, a0, 6
	li a1, TEXTO_PONG_Y
	addi a1, a1, 5
	lw a2, color_blanco
	addi a3, a0, 3
	jal dibujar_linea_h

	# N
	li a0, TEXTO_PONG_X
	addi a0, a0, 12
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	li a3, TEXTO_PONG_Y
	addi a3, a3, TEXTO_PONG_H
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 13
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	addi a3, a1, 1
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 14
	li a1, TEXTO_PONG_Y
	addi a1, a1, 2
	lw a2, color_blanco
	addi a3, a1, 1
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 15
	li a1, TEXTO_PONG_Y
	addi a1, a1, 4
	lw a2, color_blanco
	addi a3, a1, 1
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 16
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	li a3, TEXTO_PONG_Y
	addi a3, a3, TEXTO_PONG_H
	jal dibujar_linea_v

	# G
	li a0, TEXTO_PONG_X
	addi a0, a0, 18
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	li a3, TEXTO_PONG_Y
	addi a3, a3, TEXTO_PONG_H
	jal dibujar_linea_v

	li a0, TEXTO_PONG_X
	addi a0, a0, 19
	li a1, TEXTO_PONG_Y
	addi a1, a1, 5
	lw a2, color_blanco
	addi a3, a0, 3
	jal dibujar_linea_h

	li a0, TEXTO_PONG_X
	addi a0, a0, 19
	li a1, TEXTO_PONG_Y
	lw a2, color_blanco
	addi a3, a0, 3
	jal dibujar_linea_h

	li a0, TEXTO_PONG_X
	addi a0, a0, 20
	li a1, TEXTO_PONG_Y
	addi a1, a1, 3
	lw a2, color_blanco
	addi a3, a0, 2
	jal dibujar_linea_h

	li a0, TEXTO_PONG_X
	addi a0, a0, 22
	li a1, TEXTO_PONG_Y
	addi a1, a1, 4
	lw a2, color_blanco
	jal dibujar_punto

	lw ra, 0(sp)
	addi sp, sp, 4
	jr ra


# --------------------------------------------------------------------------
# dibujar_escena_inicial
#   Elementos visibles al comenzar una ronda: marcador de cada jugador,
#   las dos paletas y la pelota. No limpia la pantalla: llamar antes a
#   limpiar_tablero.
#   Entrada : a0 = y superior de la paleta 1   a1 = y superior de la paleta 2
#             a2 = x de la pelota              a3 = y de la pelota
#   Salida  : ninguna
#   Modifica: a0-a3, t0, t1    (s0-s3 se guardan y restauran)
#   Lee de variables.s: p1_score, p2_score, color_morado (paleta 1),
#   color_naranja (paleta 2) y color_celeste (pelota), como en el codigo
#   original.
# --------------------------------------------------------------------------
.globl dibujar_escena_inicial
dibujar_escena_inicial:
	addi sp, sp, -20
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	sw s2, 12(sp)
	sw s3, 16(sp)

	mv s0, a0                   # y paleta 1
	mv s1, a1                   # y paleta 2
	mv s2, a2                   # x pelota
	mv s3, a3                   # y pelota

	jal dibujar_marcadores

	li a0, JUG_1_PX
	mv a1, s0
	lw a2, color_morado
	jal pintar_paleta

	li a0, JUG_2_PX
	mv a1, s1
	lw a2, color_naranja
	jal pintar_paleta

	mv a0, s2
	mv a1, s3
	lw a2, color_celeste
	jal dibujar_punto

	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	lw s3, 16(sp)
	addi sp, sp, 20
	jr ra


# --------------------------------------------------------------------------
# dibujar_pantalla_fin
#   Escribe "P1 WINS" o "P2 WINS" en blanco. No limpia la pantalla: llamar
#   antes a limpiar_tablero.
#   Entrada : a0 = numero del ganador (JUGADOR_1 o JUGADOR_2)
#   Salida  : ninguna
#   Modifica: a0-a3, t0, t1    (s0 se guarda y restaura)
# --------------------------------------------------------------------------
.globl dibujar_pantalla_fin
dibujar_pantalla_fin:
	addi sp, sp, -8
	sw ra, 0(sp)
	sw s0, 4(sp)

	mv s0, a0                   # ganador

	# ---- Digito del jugador ------------------------------------------------
	li t0, JUGADOR_1
	bne s0, t0, .fin_digito_2

	.fin_digito_1:
		li a0, FIN_NUM_X
		li a1, FIN_NUM_Y
		addi a1, a1, 1
		lw a2, color_morado
		jal dibujar_punto

		li a0, FIN_NUM_X
		addi a0, a0, 1
		li a1, FIN_NUM_Y
		lw a2, color_morado
		li a3, FIN_NUM_Y
		addi a3, a3, FIN_NUM_H
		jal dibujar_linea_v

		li a0, FIN_NUM_X
		li a1, FIN_NUM_Y
		addi a1, a1, FIN_NUM_H
		lw a2, color_morado
		addi a3, a0, 2
		jal dibujar_linea_h
		j .fin_letra_p

	.fin_digito_2:
		li a0, FIN_NUM_X
		li a1, FIN_NUM_Y
		addi a1, a1, 1
		lw a2, color_naranja
		jal dibujar_punto

		li a0, FIN_NUM_X
		addi a0, a0, 1
		li a1, FIN_NUM_Y
		lw a2, color_naranja
		addi a3, a0, 2
		jal dibujar_linea_h

		li a0, FIN_NUM_X
		addi a0, a0, 4
		li a1, FIN_NUM_Y
		addi a1, a1, 1
		lw a2, color_naranja
		jal dibujar_punto

		li a0, FIN_NUM_X
		addi a0, a0, 3
		li a1, FIN_NUM_Y
		addi a1, a1, 2
		lw a2, color_naranja
		jal dibujar_punto

		li a0, FIN_NUM_X
		addi a0, a0, 2
		li a1, FIN_NUM_Y
		addi a1, a1, 3
		lw a2, color_naranja
		jal dibujar_punto

		li a0, FIN_NUM_X
		addi a0, a0, 1
		li a1, FIN_NUM_Y
		addi a1, a1, 4
		lw a2, color_naranja
		jal dibujar_punto

		li a0, FIN_NUM_X
		li a1, FIN_NUM_Y
		addi a1, a1, FIN_NUM_H
		lw a2, color_naranja
		addi a3, a0, 4
		jal dibujar_linea_h

	# ---- Letra P -----------------------------------------------------------
	.fin_letra_p:
		li a0, FIN_P_X
		li a1, FIN_P_Y
		lw a2, color_blanco
		li a3, FIN_P_Y
		addi a3, a3, FIN_P_H
		jal dibujar_linea_v

		li a0, FIN_P_X
		addi a0, a0, 4
		li a1, FIN_P_Y
		addi a1, a1, 1
		lw a2, color_blanco
		addi a3, a1, 2
		jal dibujar_linea_v

		li a0, FIN_P_X
		addi a0, a0, 1
		li a1, FIN_P_Y
		addi a1, a1, 3
		lw a2, color_blanco
		addi a3, a0, 2
		jal dibujar_linea_h

		li a0, FIN_P_X
		addi a0, a0, 1
		li a1, FIN_P_Y
		lw a2, color_blanco
		addi a3, a0, 3
		jal dibujar_linea_h

	# ---- Palabra WINS ------------------------------------------------------
	# W
		li a0, FIN_WINS_X
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a1, 2
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, 1
		li a1, FIN_WINS_Y
		addi a1, a1, 3
		lw a2, color_blanco
		addi a3, a1, 1
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, 2
		li a1, FIN_WINS_Y
		addi a1, a1, FIN_WINS_H
		lw a2, color_blanco
		jal dibujar_punto

		li a0, FIN_WINS_X
		addi a0, a0, 3
		li a1, FIN_WINS_Y
		addi a1, a1, 3
		lw a2, color_blanco
		addi a3, a1, 1
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, 4
		li a1, FIN_WINS_Y
		addi a1, a1, FIN_WINS_H
		lw a2, color_blanco
		jal dibujar_punto

		li a0, FIN_WINS_X
		addi a0, a0, 5
		li a1, FIN_WINS_Y
		addi a1, a1, 3
		lw a2, color_blanco
		addi a3, a1, 1
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, 6
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a1, 2
		jal dibujar_linea_v

	# I
		li a0, FIN_WINS_X
		addi a0, a0, FIN_I_OFF
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a0, 4
		jal dibujar_linea_h

		li a0, FIN_WINS_X
		addi a0, a0, FIN_I_OFF
		addi a0, a0, 2
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a1, FIN_WINS_H
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, FIN_I_OFF
		li a1, FIN_WINS_Y
		addi a1, a1, FIN_WINS_H
		lw a2, color_blanco
		addi a3, a0, 4
		jal dibujar_linea_h

	# N
		li a0, FIN_WINS_X
		addi a0, a0, FIN_N_OFF
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a1, FIN_WINS_H
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, FIN_N_OFF
		addi a0, a0, 1
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a1, 1
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, FIN_N_OFF
		addi a0, a0, 2
		li a1, FIN_WINS_Y
		addi a1, a1, 2
		lw a2, color_blanco
		addi a3, a1, 1
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, FIN_N_OFF
		addi a0, a0, 3
		li a1, FIN_WINS_Y
		addi a1, a1, 4
		lw a2, color_blanco
		addi a3, a1, 1
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, FIN_N_OFF
		addi a0, a0, 4
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a1, FIN_WINS_H
		jal dibujar_linea_v

	# S
		li a0, FIN_WINS_X
		addi a0, a0, FIN_S_OFF
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a0, 4
		jal dibujar_linea_h

		li a0, FIN_WINS_X
		addi a0, a0, FIN_S_OFF
		li a1, FIN_WINS_Y
		lw a2, color_blanco
		addi a3, a1, 1
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, FIN_S_OFF
		li a1, FIN_WINS_Y
		addi a1, a1, 2
		lw a2, color_blanco
		addi a3, a0, 2
		jal dibujar_linea_h

		li a0, FIN_WINS_X
		addi a0, a0, FIN_S_OFF
		addi a0, a0, 2
		li a1, FIN_WINS_Y
		addi a1, a1, 3
		lw a2, color_blanco
		addi a3, a0, 1
		jal dibujar_linea_h

		li a0, FIN_WINS_X
		addi a0, a0, FIN_S_OFF
		addi a0, a0, 4
		li a1, FIN_WINS_Y
		addi a1, a1, 3
		lw a2, color_blanco
		addi a3, a1, 2
		jal dibujar_linea_v

		li a0, FIN_WINS_X
		addi a0, a0, FIN_S_OFF
		li a1, FIN_WINS_Y
		addi a1, a1, FIN_WINS_H
		lw a2, color_blanco
		addi a3, a0, 4
		jal dibujar_linea_h

	lw ra, 0(sp)
	lw s0, 4(sp)
	addi sp, sp, 8
	jr ra
