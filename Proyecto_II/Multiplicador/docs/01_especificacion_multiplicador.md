# Especificación funcional — Multiplicador secuencial (Proyecto Corto 2 - Parte I)

## Objetivo
Multiplicar dos enteros **sin signo de 32 bits** y entregar un **producto de 64 bits**, usando el algoritmo de multiplicación de suma y desplazamiento del capítulo 3 del libro del curso (Patterson & Hennessy, primera versión del hardware de multiplicación).

## Comportamiento esperado
1. El sistema espera en reposo hasta recibir una orden de inicio.
2. Al iniciar, captura el multiplicando y el multiplicador:
   - El registro **Multiplicando** (64 bits) se carga con el multiplicando en su mitad baja y ceros en la alta.
   - El registro **Multiplicador** (32 bits) se carga con el multiplicador.
   - El registro producto (64 bits) y contador se ponen en cero.
3. Se repite el siguiente ciclo **32 veces** (n = 32):
   3.1. Probar el bit menos significativo del Multiplicador (Multiplicador):
      - Si Multiplicador[0] = 1 → sumar Multiplicando al Producto, guardar el resultado en el registro Producto y pasar al punto 3.2.
      - Si Multiplicador[0]= 0 → se pasa al punto 3.2.
   3.2. Desplazar el registro Multiplicando un bit a la izquierda.
   3.3. Desplazar el registro Multiplicador un bit a la derecha.
   3.4. Incrementar el contador y verificar si se completó la repetición 3.5:
      - No (< 32 repeticiones) → volver al paso 3.1.
      - Sí (32 repeticiones)   → terminar.
4. Al terminar la repetición 32, el producto completo de 64 bits está en el registro Producto. El sistema avisa que terminó usando la señal `done` y vuelve al reposo, conservando el resultado hasta la siguiente operación.

## Cualidades
- Diseño modular: registros, ALU y control en módulos separados, como en el diagrama de bloques.
- Una sola ALU de 64 bits, que realiza únicamente la suma del Producto con el Multiplicando.
- Resultado correcto para todo par de operandos sin signo de 32 bits, incluido el caso máximo `FFFFFFFF × FFFFFFFF`.

## Nota sobre la figura del enunciado
El diagrama de flujo indica "32nd repetition?" con "No: < 32 repetitions" y "Yes: 32 repetitions". Esto coincide con operandos de 32 bits, ya que se procesa un bit del Multiplicador por repetición, por lo que se usan 32 repeticiones. A diferencia de la división con restauración, aquí no hay una repetición extra (n + 1).