# ==========================================================================
# Definiciones globales del Pong (RARS)
# ==========================================================================
# CONTENIDO: unicamente .eqv (constantes). NO lleva .data ni .text.
#
# USO: cada modulo (.asm) debe empezar con
#       .include "constantes.asm"
#   porque en RARS un .eqv solo vale dentro del archivo donde se escribe
#   (o donde se incluye). Las variables compartidas estan en variables.asm.
#
#
# CONVENCION DE REGISTROS DEL BUCLE PRINCIPAL (heredada del codigo actual):
#   s0 = direccion paleta 1     s1 = direccion paleta 2
#   s2 = direccion X de la bola s3 = contador/velocidad Y de la bola
#   s4 = Y superior paleta 1    s5 = Y superior paleta 2
#   s6 = X de la bola           s7 = Y de la bola
#   s8 = (solo main.s) numero del ganador al terminar la partida
#   - pantalla.s NUNCA modifica s0-s7: guarda y restaura los que use.
#   - Los modulos de logica del juego (paletas, pelota, colisiones, controles)
#     leen y/o modifican s0-s7 A PROPOSITO: son parte del bucle principal.
#     Cada rutina indica en su cabecera cuales usa.
# ==========================================================================


# --------------------------------------------------------------------------
# 1. PANTALLA Y TABLERO BASICO
# --------------------------------------------------------------------------
.eqv PIXELES_TOTALES, 8192 # (nombre original) en realidad son BYTES: 64*32*4
.eqv CUATRO_BYTES, 4       # tamano de una palabra: cada pixel ocupa 4 bytes
.eqv ANCHO_PANTALLA, 64    # columnas 0..63                         [nuevo]
.eqv ALTO_PANTALLA, 32     # filas 0..31                            [nuevo]
.eqv DESP_FILA, 6          # 2^6 = 64: multiplicar y por el ancho   [nuevo]
.eqv DESP_PALABRA, 2       # 2^2 = 4: pasar de pixeles a bytes      [nuevo]
.eqv LII, 31               # limite inferior en Y del tablero
.eqv LS, 0                 # limite superior en Y del tablero


# --------------------------------------------------------------------------
# 2. LECTURA DE TECLAS (Keyboard and Display MMIO Simulator)
# --------------------------------------------------------------------------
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


# --------------------------------------------------------------------------
# 3. PALETAS
# --------------------------------------------------------------------------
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


# --------------------------------------------------------------------------
# 4. PELOTA
# --------------------------------------------------------------------------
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


# --------------------------------------------------------------------------
# 5. MODOS DE JUEGO
# --------------------------------------------------------------------------
#.eqv UN_JUGADOR, 1   # aun no (queda comentado, como en el codigo original)
.eqv DOS_JUGADORES, 2


# --------------------------------------------------------------------------
# 6. REGLAS Y MARCADOR   (valores tomados del repositorio de referencia)
# --------------------------------------------------------------------------
.eqv GANADOR, 10         # puntos necesarios para ganar
.eqv PUNT_FILA_1, 1      # fila Y donde se dibujan los puntos 1..5     [nuevo]
.eqv PUNT_FILA_2, 3      # fila Y donde se dibujan los puntos 6..9     [nuevo]
.eqv PUNT_MAX_FILA_1, 5  # cantidad de puntos que caben en la fila 1   [nuevo]
.eqv PUNT_INI_FILA_2, 6  # primer punto que va a la fila 2             [nuevo]
.eqv PUNT_COL_P1, 1      # columna del primer punto del jugador 1      [nuevo]
.eqv PUNT_COL_P2, 54     # columna del primer punto del jugador 2      [nuevo]
.eqv PUNT_DESP, 1        # 2^1 = 2: separacion en columnas entre puntos [nuevo]


# --------------------------------------------------------------------------
# 7. PANTALLA DE INICIO
# --------------------------------------------------------------------------
.eqv TEXTO_PONG_X, 20
.eqv TEXTO_PONG_Y, 12
.eqv TEXTO_PONG_H, 5
.eqv TITULO_X_INI, 10    # columna inicial de las lineas decorativas   [nuevo]
.eqv TITULO_X_FIN, 53    # columna final de las lineas decorativas     [nuevo]
.eqv TITULO_SUP_1, 6     # superiores: rojo                            [nuevo]
.eqv TITULO_SUP_2, 8     # superiores: celeste                         [nuevo]
.eqv TITULO_SUP_3, 10    # superiores: naranja                         [nuevo]
.eqv TITULO_INF_1, 19    # inferiores: naranja                         [nuevo]
.eqv TITULO_INF_2, 21    # inferiores: celeste                         [nuevo]
.eqv TITULO_INF_3, 23    # inferiores: rojo                            [nuevo]


# --------------------------------------------------------------------------
# 8. PANTALLA DE FIN DE JUEGO   (valores del repositorio de referencia;
#    los usa dibujar_pantalla_fin en pantalla.s)
# --------------------------------------------------------------------------
.eqv FIN_P_X, 26      # letra "P"
.eqv FIN_P_Y, 5
.eqv FIN_P_H, 5
.eqv FIN_NUM_X, 33    # numero del jugador ganador
.eqv FIN_NUM_Y, 5
.eqv FIN_NUM_H, 5
.eqv FIN_WINS_X, 21   # palabra "WINS"
.eqv FIN_WINS_Y, 16
.eqv FIN_WINS_H, 5
.eqv FIN_I_OFF, 8     # desplazamiento de la letra "I" dentro de WINS   [nuevo]
.eqv FIN_N_OFF, 14    # desplazamiento de la letra "N"                  [nuevo]
.eqv FIN_S_OFF, 20    # desplazamiento de la letra "S"                  [nuevo]


# --------------------------------------------------------------------------
# 9. JUGADORES Y RESULTADOS   [nuevo]
# --------------------------------------------------------------------------
.eqv JUGADOR_1, 1      # numero del jugador de la izquierda
.eqv JUGADOR_2, 2      # numero del jugador de la derecha
.eqv SIN_PUNTO, 0      # revisar_colisiones: nadie anoto en este cuadro
.eqv SIN_GANADOR, 0    # determinar_ganador: la partida sigue
.eqv VELOCIDAD_Y_INICIAL, 1 # velocidad_bola_y al empezar cada ronda (codigo original)


# --------------------------------------------------------------------------
# 10. TIEMPOS Y LLAMADAS AL SISTEMA (ecall)   [nuevo]
# --------------------------------------------------------------------------
.eqv SYS_MIDI, 31          # ecall 31: reproduce una nota (a0..a3, ver abajo)
.eqv SYS_SLEEP, 32         # ecall 32: pausa de a0 milisegundos
.eqv MS_TICK, 10           # ms de cada espera corta        (referencia)
.eqv TICKS_ESPERA, 4       # esperas cortas por cuadro      (referencia)
.eqv PAUSA_INICIO_MS, 1000 # tras presionar espacio en el titulo (codigo original)
.eqv PAUSA_RONDA_MS, 1000  # al empezar cada ronda          (referencia)
.eqv PAUSA_FIN_MS, 3000    # en la pantalla del ganador     (referencia)


# --------------------------------------------------------------------------
# 11. SONIDOS (ecall MIDI: a0 = nota, a1 = duracion ms, a2 = instrumento,
#     a3 = volumen)   valores de la referencia   [nuevo]
# --------------------------------------------------------------------------
.eqv SND_GOLPE_NOTA, 80    # la pelota golpea una paleta
.eqv SND_GOLPE_DUR, 80
.eqv SND_GOLPE_INSTR, 32
.eqv SND_PUNTO_NOTA, 80    # un jugador anota
.eqv SND_PUNTO_DUR, 300
.eqv SND_PUNTO_INSTR, 121
.eqv SND_VOLUMEN, 127


# --------------------------------------------------------------------------
# 12. CONTROL DE LAS PALETAS POR TECLA, controla cuantos pixeles se mueve 
# una paleta por tecla 
# --------------------------------------------------------------------------
.eqv PASOS_POR_TECLA, 3


