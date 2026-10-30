
#PANTALLA Y TABLERO BASICO

.eqv PIXELES_TOTALES, 8192 # BYTES: 64*32*4
.eqv CUATRO_BYTES, 4       # tamano de una palabra: cada pixel ocupa 4 bytes
.eqv ANCHO_PANTALLA, 64    # columnas 0..63                         
.eqv ALTO_PANTALLA, 32     # filas 0..31                            
.eqv DESP_FILA, 6          # 2^6 = 64: multiplicar y por el ancho   
.eqv DESP_PALABRA, 2       # 2^2 = 4: pasar de pixeles a bytes      
.eqv LII, 31               # limite inferior en Y del tablero
.eqv LS, 0                 # limite superior en Y del tablero



# LECTURA DE TECLAS (Keyboard and Display MMIO Simulator)

.eqv INPUT_TECLA, 0xFFFF0004  # direccion para leer la tecla presionada
.eqv STATUS_TECLA, 0xFFFF0000 # direccion para saber si hay una tecla disponible

# Codigos ASCII de las teclas
.eqv ASCII_1, 0x00000031
.eqv ASCII_2, 0x00000032
.eqv ASCII_W, 119   # jugador 1: arriba
.eqv ASCII_S, 115   # jugador 1: abajo
.eqv ASCII_O, 111   # jugador 2: arriba
.eqv ASCII_L, 108   # jugador 2: abajo
.eqv ASCII_ESP, 32  # barra espaciadora



# PALETAS

.eqv POS_INI, 13        # posicion Y inicial de las paletas
.eqv LARGO_PALETA, 5    # desplazamiento al ultimo pixel (la paleta mide 6 pixeles)
.eqv ALTO_PALETA, 6     # pixeles que ocupa una paleta realmente          [nuevo]
.eqv LSP, 0             # limite superior de la paleta
.eqv LIP, 26            # limite inferior de la paleta (31 - 5)
.eqv JUG_1_PX, 10       # columna X de la paleta del jugador 1
.eqv JUG_2_PX, 53       # columna X de la paleta del jugador 2

# Sentidos de movimiento de una paleta
.eqv ARRIBA, 1
.eqv ABAJO, 2
.eqv QUIETO, 0



# PELOTA

.eqv POS_INI_X, 32  # posicion inicial de la pelota en X
.eqv POS_INI_Y, 16  # posicion inicial de la pelota en Y
.eqv BOLA_DERECHA, 1  # direccion de la bola hacia la derecha en X
.eqv BOLA_IZQ, -1     # direccion de la bola hacia la izquierda en X
.eqv BOLA_ARRIBA, -1  # direccion de la bola hacia arriba en Y
.eqv BOLA_ABAJO, 1    # direccion de la bola hacia abajo en Y
.eqv CHOQUE_IZQUIERDA, 11 # columna donde puede chocar la bola a la izquierda (JUG_1_PX + 1)
.eqv CHOQUE_DERECHA, 52   # columna donde puede chocar la bola a la derecha (JUG_2_PX - 1)
.eqv PRIM_COLUMNA, 0  # si la bola llega aca el jugador 1 pierde
.eqv ULT_COLUMNA, 63  # si la bola llega aca el jugador 2 pierde

# Zona de impacto en la paleta (distancia desde su parte superior)
.eqv TOP_HIGH, 0     # parte alta
.eqv TOP_MID, 1      # parte media-alta
.eqv TOP_LOW, 2      # parte baja-alta
.eqv BOTTOM_HIGH, 3  # parte alta-baja
.eqv BOTTOM_MID, 4   # parte media-baja
.eqv BOTTOM_LOW, 5   # parte baja

# Velocidad
.eqv CONTROL_VELOCIDAD, -1 # cuanto se suma a la velocidad en cada paso
.eqv VELOCIDAD_CHOQUE, 1   # velocidad Y maxima para rebotar en pared horizontal


#  MODOS DE JUEGO

.eqv DOS_JUGADORES, 2



#  REGLAS Y MARCADOR   

.eqv GANADOR, 10         # puntos necesarios para ganar
.eqv PUNT_FILA_1, 1      # fila Y donde se dibujan los puntos 1..5     
.eqv PUNT_FILA_2, 3      # fila Y donde se dibujan los puntos 6..9     
.eqv PUNT_MAX_FILA_1, 5  # cantidad de puntos que caben en la fila 1   
.eqv PUNT_INI_FILA_2, 6  # primer punto que va a la fila 2             
.eqv PUNT_COL_P1, 1      # columna del primer punto del jugador 1      
.eqv PUNT_COL_P2, 54     # columna del primer punto del jugador 2      



#  PANTALLA DE INICIO

.eqv TEXTO_PONG_X, 20
.eqv TEXTO_PONG_Y, 12
.eqv TEXTO_PONG_H, 5
.eqv TITULO_X_INI, 10    # columna inicial de las lineas decorativas   
.eqv TITULO_X_FIN, 53    # columna final de las lineas decorativas     
.eqv TITULO_SUP_1, 6     # superiores: rojo                            
.eqv TITULO_SUP_2, 8     # superiores: celeste                         
.eqv TITULO_SUP_3, 10    # superiores: naranja                         
.eqv TITULO_INF_1, 19    # inferiores: naranja                         
.eqv TITULO_INF_2, 21    # inferiores: celeste                         
.eqv TITULO_INF_3, 23    # inferiores: rojo                            



#  PANTALLA DE FIN DE JUEGO  

.eqv FIN_P_X, 26      # letra "P"
.eqv FIN_P_Y, 5
.eqv FIN_P_H, 5
.eqv FIN_NUM_X, 33    # numero del jugador ganador
.eqv FIN_NUM_Y, 5
.eqv FIN_NUM_H, 5
.eqv FIN_WINS_X, 21   # palabra "WINS"
.eqv FIN_WINS_Y, 16
.eqv FIN_WINS_H, 5