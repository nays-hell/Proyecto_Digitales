# Especificación funcional — Divisor secuencial (Proyecto Corto 2 - Parte II )

## Objetivo
Dividir dos enteros **sin signo de 32 bits** (dividendo ÷ divisor) y entregar un **cociente de 32 bits** y un **residuo de 32 bits**, usando el algoritmo de división con restauración del capítulo 3 del libro del curso (Patterson & Hennessy, primera versión del hardware de división).

## Comportamiento esperado
1. El sistema espera en reposo hasta recibir una orden de inicio.
2. Al iniciar, captura el dividendo y el divisor:
   - El registro Residuo (64 bits) se carga con el dividendo en su mitad baja y ceros en la alta.
   - El registro Divisor (64 bits) se carga con el divisor en su mitad **alta** y ceros en la baja.
   - El registro Cociente (32 bits) se pone en cero.
3. Se repite el siguiente ciclo **33 veces** (n + 1, con n = 32):
   3.1. Restar Divisor a Residuo y guardar el resultado en Residuo.
   3.2. Revisar el signo del Residuo:
      - **Residuo ≥ 0** → desplazar Cociente a la izquierda e insertar un 1 en el bit menos significativo.
      - **Residuo < 0** → restaurar el valor original sumando Divisor a Residuo, guardarlo en Residuo, y desplazar Cociente a la izquierda insertando un 0.
   3.3. Desplazar Divisor un bit a la derecha.
4. Al terminar la repetición 33, el cociente está en el registro Cociente y el residuo en la mitad baja del registro Residuo. El sistema avisa que terminó y vuelve al reposo, conservando el resultado hasta la siguiente operación.

## Cualidades
- Diseño modular: registros, ALU y control en módulos separados, como en el diagrama de bloques.
- Una sola ALU de 64 bits, compartida entre la resta y la suma de restauración.
- Resultado correcto para todo par de operandos sin signo de 32 bits.

## Nota sobre la figura del enunciado
El diagrama de flujo del enunciado dice "33rd repetition?" pero luego "No: < 65 repetitions / Yes: 65 repetitions". Las etiquetas de 65 provienen de la versión de 64 bits del libro. Para operandos de 32 bits con un Divisor de 64 bits, lo correcto son **33 repeticiones**; se usa ese valor.
