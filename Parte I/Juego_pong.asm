#iniciar variables

#Pantalla y tablero basico
.eqv PIXELES_TOTALES, 8192 #pixeles recomendados
.eqv BITS, 4 #tamano de palabras ?
.eqv LI 31 #limite inferior en Y del tablero
.eqv LS 0 #limite superior en Y del tablero

#Lectura de teclas
.eqv INPUT_TECLA 0xFFFF0004 #direccion para leer la tecla presionada
.eqv STATUS_TECLA 0xFFFF0000 #direccion para saber si hay una tecla disponible

#Psoicion PALETAS
.eqv POS_INI 13 #Posicion Y de las paletas
.eqv POS_INI_X 32 #Posicion inicial de la pelota en X
.eqv POS_INI_Y 0 #Posicion inicial de la pelota en Y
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
.eqv CHOQUE_IZQUIERDA 14 #columna donde puede chocar la bola a la izquierda
.eqv CHOQUE_DERECHA 49 #columna donde puede chocar la bola a la derecha


#Paleta de los jugadores
.eqv JUG_1_PX 13#Columna X en la que va a ir la paleta del jugador 1
.eqv JUG_2_PX 50#Columna X en la que va a ir la paleta del jugador 2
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


#Reglas
.eqv GANADOR 10 #cantidad necesaria para ganar puntos

#Inicio de los datos
.data
	color_blanco:  .word 0x00ffffff
	color_negro:   .word 0x00000000
	color_rojo:    .word 0x00ff0000
	color_celeste: .word 0x0000ffff
	color_naranja: .word 0x00ffa500
	
	modo_jugador   .word 0
	
	direccion_bola_x:  .word BOLA_DERECHA
	velocidad_bola_y:  .word -1
	p1_score: .word 0
	p2_score: .word 0
	contador: .word 0
	nivel: .word 6
	
.text

#Aca iniciaria el juego
