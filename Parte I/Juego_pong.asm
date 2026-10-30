#iniciar variables

#Pantalla y tablero basico
.eqv PIXELES_TOTALES, 8192 #pixeles recomendados
.eqv CUATRO_BYTES, 4 #tamano de palabras ?
.eqv LII 31 #limite inferior en Y del tablero
.eqv LS 0 #limite superior en Y del tablero
.eqv TEXTO_PONG_X, 20
.eqv TEXTO_PONG_Y, 12
.eqv TEXTO_PONG_H, 5

#Lectura de teclas
.eqv INPUT_TECLA 0xFFFF0004 #direccion para leer la tecla presionada
.eqv STATUS_TECLA 0xFFFF0000 #direccion para saber si hay una tecla disponible

#Psoicion PALETAS
.eqv POS_INI 13 #Posicion Y de las paletas
.eqv POS_INI_X 32 #Posicion inicial de la pelota en X
.eqv POS_INI_Y 16 #Posicion inicial de la pelota en Y
.eqv LARGO_PALETA 5 #longitud de las paletas
.eqv LSP 0 #limite superior de la paleta
.eqv LIP 26 #limite inferior de la paleta


#Movimiento de la bola
.eqv ARRIBA 1 #Mueve hacia arriba
.eqv ABAJO 2 #Mueve hacia abajo
.eqv QUIETO 0 #Le pone un estate quieto
.eqv BOLA_DERECHA 1 #direccion de la bola hacia la derecha en X
.eqv BOLA_IZQ -1 #direccion de la bola hacia la izquierda en X
.eqv BOLA_ARRIBA -1 #direccion de la bola hacia arriba en Y
.eqv BOLA_ABAJO 1 #direccion de la bola hacia abajo en Y
.eqv CHOQUE_IZQUIERDA 11 #columna donde puede chocar la bola a la izquierda
.eqv CHOQUE_DERECHA 52 #columna donde puede chocar la bola a la derecha


#Paleta de los jugadores
.eqv JUG_1_PX 10#Columna X en la que va a ir la paleta del jugador 1
.eqv JUG_2_PX 53#Columna X en la que va a ir la paleta del jugador 2
.eqv PRIM_COLUMNA 0 #Si la bola llega aca el jugador 1 pierde
.eqv ULT_COLUMNA 63 #Si la bola llega aca el jugador 2 pierde

#Impacto
.eqv TOP_HIGH 0 #zona de impacto en la parte alta de la paleta
.eqv TOP_MID 1 #zona de impacto en la parte media-alta de la paleta
.eqv TOP_LOW 2 #zona de impacto en la parte baja-alta de la paleta
.eqv BOTTOM_HIGH 3 #Zona de impacto en la parte alta-baja de la paleta
.eqv BOTTOM_MID 4 # Zona de impacto en la parte media-baja de la paleta
.eqv BOTTOM_LOW 5#Zona de impacto en la parte baja de la paleta


#Velocidad
.eqv CONTROL_VELOCIDAD -1 #Controla cuanto se suma a la velocidad
.eqv VELOCIDAD_CHOQUE 1 #velocidad Y maxima permitida para que la pelota rebote en una pared horizontal


# Modos de juego
#.eqv un_jugador 1 #aun no 
.eqv DOS_JUGADORES 2


# ASSCII characters
.eqv ASCII_1 0x00000031 
.eqv ASCII_2 0x00000032
.eqv ASCII_W 119
.eqv ASCII_S 115
.eqv ASCII_O 111
.eqv ASCII_L 108
.eqv ASCII_ESP 32 #es la barra espaciadora


#Reglas
.eqv GANADOR 10 #cantidad necesaria para ganar puntos

#Inicio de los datos importantes 
.data
	color_blanco:  .word 0x00ffffff
	color_negro:   .word 0x00000000
	color_rojo:    .word 0x00ff0000
	color_celeste: .word 0x0000ffff
	color_naranja: .word 0x00ffa500
	
	modo_jugador:   .word 0
	
	direccion_bola_x:  .word BOLA_DERECHA
	velocidad_bola_y:  .word -1
	direccion_bola_y:  .word -1
	p1_score: .word 0
	p2_score: .word 0
	contador: .word 0
	velocidad_compu: .word 0
	nivel: .word 6
	
.text

j juego_nuevo #Inicia el juego

############## DIBUJOS 
dibujar_paleta: 
	addi sp, sp, -20
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	sw s2, 12(sp)
	sw s3, 16(sp)

	mv s0, a0
	mv s1, a1
	mv s2, a2
	mv s3, a3
	
	li t0, QUIETO
	beq t0, s3, .no_mov
	li t0, ABAJO
	beq t0, s3, .abajo
	
	.arriba: #elimina lo de abajo
		mv a0, s0
		mv a1, s1
		addi a1, a1, LARGO_PALETA
		lw a2, color_negro
		jal dibujar_punto
		
		li t0, LSP
		beq s1, t0, .no_mov
		addi s1, s1, 1
		j .mov
	
	.abajo:
		mv a0, s0
		mv a1, s1
		lw a2, color_negro
		jal dibujar_punto
		
		li t0, LIP
		beq s1, t0, .no_mov
		addi s1, s1, -1
		j .mov
		
	.no_mov:
		li s3, QUIETO
	
	.mov:
		mv a0, s0
		mv a1, s1
		mv a2, s2
		li t0, LARGO_PALETA
		add a3, a1, t0
		jal dibujar_linea_v
		
	mv a0, s1
	mv a1, s3

	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	lw s3, 16(sp)
	addi sp, sp, 20
	
	jr ra


dibujar_linea_h: ##pura decoracion
	addi sp,sp, -16
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	sw s2, 12(sp)
	
	sub s0, a3, a0
	mv s1, a0
	li s2, 0
	
	.loop_horizontal:
		add a0, s1, s0
		jal dibujar_punto
		addi s0,s0,-1
		bge s0, s2, .loop_horizontal
	
	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	addi sp, sp, 16	
	
	jr ra
	
dibujar_linea_v: ##ayuda a dibujar la paleta y a decorar
	addi sp,sp, -16
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	sw s2, 12(sp)
	
	sub s0, a3, a1
	mv s1, a1
	li s2, 0
	
	.loop_vertical:
		add a1, s1, s0
		jal dibujar_punto
		addi s0, s0, -1
		bge s0, s2, .loop_vertical
	
	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	addi sp, sp, 16	
	
	jr ra
	
dibujar_punto: #es para la bola mas que todo
	li t0, 6
	sll t0, a1, t0
	add t1, a0, t0
	li t0, 2
	sll t1, t1, t0
	add t1,t1, gp
	sw a2, (t1)
	jr ra

dibujar_pantalla_inicio: #pura decoracion 
	addi sp, sp, -4
	sw ra, 0(sp)
	
	#lineas superiores
	li a0, 10
	li a1, 6
	lw a2, color_rojo
	li a3, 53
	jal dibujar_linea_h
	
	li a0, 10
	li a1, 8
	lw a2, color_celeste
	li a3, 53
	jal dibujar_linea_h
	
	li a0, 10
	li a1, 10
	lw a2, color_naranja
	li a3, 53
	jal dibujar_linea_h
	
	#Lineas inferiores
	li a0, 10
	li a1, 19
	lw a2, color_naranja
	li a3, 53
	jal dibujar_linea_h
	
	li a0, 10
	li a1, 21
	lw a2, color_celeste
	li a3, 53
	jal dibujar_linea_h
	
	li a0, 10
	li a1, 23
	lw a2, color_rojo
	li a3, 53
	jal dibujar_linea_h
	
	#Palabra PONG ()
	#P 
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
	
	#O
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
	addi a1,  a1, 5
	lw a2, color_blanco
	addi a3, a0, 3
	jal dibujar_linea_h
			
	#N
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
	
	
	#G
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

 

################ LIMPIEZA ###################	
limpiar_tablero:
	lw t0, color_negro
	li t1, PIXELES_TOTALES
	li t2, CUATRO_BYTES
	
	.iniciar_loop_limpio:
		sub t1, t1, t2
		add t3, t1, gp
		sw  t0, (t3)
		beqz t1, .finalizar_loop_limpio
		j .iniciar_loop_limpio
	
	.finalizar_loop_limpio:
	jr ra

eliminar_tecla_press:
	sw zero, INPUT_TECLA, t0
	jr ra
	
eliminar_status_tecla:
	sw zero, STATUS_TECLA, t0
	jr ra

################### REGLAS ########################
esperar_tecla:
	lw t0, STATUS_TECLA
	blez t0, esperar_tecla
	lw t1, INPUT_TECLA
	li t2, ASCII_ESP                  
	bne t1, t2, .no_es
	sw zero, STATUS_TECLA, t0
	sw zero, INPUT_TECLA, t0
	jr ra
.no_es:
	sw zero, STATUS_TECLA, t0
	j esperar_tecla


#################### JUEGO EN SI #################################



#Pantalla de inicio
juego_nuevo:
	jal limpiar_tablero
	jal dibujar_pantalla_inicio
	jal esperar_tecla
	li a0, 1000           # espera 1 segundo (1000 ms)
	li a7, 32
	ecall
	
	modo_dos_jugadores: #averiguar si el profe quiere que jugemos contra compu
		li t0, 2
		sw t0, modo_jugador, t1
		j inicio
		
	inicio:
		sw zero, STATUS_TECLA, t0
		
	j nueva_ronda


#Pantalla de juego
nueva_ronda:
	jal limpiar_tablero
	li t0, 1
	sw t0, velocidad_bola_y, t1
	li t0, -1
	sw t0, direccion_bola_y, t1
	sw zero, velocidad_compu, t1
	sw zero, contador, t1
	
	li s0, QUIETO
	li s1, QUIETO
	lw s2, direccion_bola_x
	lw s3, velocidad_bola_y
	li s4, POS_INI
	li s5, POS_INI
	li s6, POS_INI_X
	li s7, POS_INI_Y
	
	
main_game_loop:
	.dibujar_objetos:
		li a0, JUG_1_PX
		mv a1, s4
		lw a2, color_rojo
		mv a3, s0
		jal dibujar_paleta
		mv s4, a0
		mv s0, a1
		
		li a0, JUG_2_PX
		mv a1, s5
		lw a2, color_naranja
		mv a3, s1
		jal dibujar_paleta
		mv s5, a0
		mv s1, a1
		
		mv a0, s6
		mv a1, s7
		lw a2, color_celeste
		jal dibujar_punto
		




end:

j end
