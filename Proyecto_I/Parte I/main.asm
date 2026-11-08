
# Inicializacion del juego y ciclo principal. 

#
# ESTADO DE LA PARTIDA (registros s, ver constantes.s):
#   s0 = direccion paleta 1     s1 = direccion paleta 2
#   s2 = direccion X pelota     s3 = contador de movimiento Y de la pelota
#   s4 = y superior paleta 1    s5 = y superior paleta 2
#   s6 = x pelota               s7 = y pelota
#   s8 = ganador (solo al terminar la partida)
#
# ==========================================================================

.include "constantes.asm"

.text
.globl main

main:

# --------------------------------------------------------------------------
# Pantalla de inicio
# --------------------------------------------------------------------------
juego_nuevo:
	jal limpiar_tablero
	jal dibujar_pantalla_inicio
	jal esperar_tecla                   # espera la barra espaciadora
	li a0, PAUSA_INICIO_MS
	li a7, SYS_SLEEP
	ecall

	li t0, DOS_JUGADORES                # por ahora solo hay modo de 2 jugadores
	sw t0, modo_jugador, t1
	jal eliminar_status_tecla


# --------------------------------------------------------------------------
# Inicio de cada ronda
# --------------------------------------------------------------------------
nueva_ronda:
	jal limpiar_tablero

	li t0, VELOCIDAD_Y_INICIAL
	sw t0, velocidad_bola_y, t1
	li t0, BOLA_ARRIBA
	sw t0, direccion_bola_y, t1
	sw zero, velocidad_compu, t1
	sw zero, contador, t1
	sw zero, pasos_p1, t1
	sw zero, pasos_p2, t1

	li s0, QUIETO
	li s1, QUIETO
	lw s2, direccion_bola_x
	lw s3, velocidad_bola_y
	li s4, POS_INI
	li s5, POS_INI
	li s6, POS_INI_X
	li s7, POS_INI_Y

	mv a0, s4                           # marcadores, paletas y pelota
	mv a1, s5
	mv a2, s6
	mv a3, s7
	jal dibujar_escena_inicial

	li a0, PAUSA_RONDA_MS
	li a7, SYS_SLEEP
	ecall


# --------------------------------------------------------------------------
# Ciclo principal: un cuadro por vuelta
# --------------------------------------------------------------------------
bucle_juego:
	jal dibujar_marcadores              # el marcador nunca queda borrado

	jal revisar_colisiones              # a0 = quien anoto (o SIN_PUNTO)
	bnez a0, punto_anotado

	jal mover_pelota
	jal actualizar_paleta_j1
	jal actualizar_paleta_j2
	jal esperar_y_leer                  # ritmo del juego + teclas

	j bucle_juego


# --------------------------------------------------------------------------
# Alguien anoto: a0 = JUGADOR_1 o JUGADOR_2
# --------------------------------------------------------------------------
punto_anotado:
	jal anotar_punto                    # a0 = ganador o SIN_GANADOR
	jal eliminar_tecla_press            # no modifica a0
	bnez a0, fin_juego
	jal reproducir_sonido_punto
	j nueva_ronda


# --------------------------------------------------------------------------
# Fin de la partida: a0 = numero del ganador
# --------------------------------------------------------------------------
fin_juego:
	mv s8, a0
	jal limpiar_tablero
	mv a0, s8
	jal dibujar_pantalla_fin

	li a0, PAUSA_FIN_MS
	li a7, SYS_SLEEP
	ecall

	jal eliminar_status_tecla
	jal esperar_tecla                   # espacio para jugar de nuevo
	jal reiniciar_marcador
	j juego_nuevo
