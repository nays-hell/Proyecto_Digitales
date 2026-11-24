# Arquitectura — Multiplicador secuencial de 32 bits

> Etapa 2 del marco: arquitectura formal derivada de `01_especificacion_multiplicador.md`.
> Etapa 3: **revisar a mano este documento antes de aceptar el RTL** (ver "Decisiones a validar").

## 1. Interfaz del módulo superior `multiplier`

| Puerto         | Dir. | Ancho | Descripción |
|----------------|------|-------|-------------|
| `clk`          | in   | 1     | Reloj, flanco de subida |
| `rst_n`        | in   | 1     | Reset asíncrono, activo en bajo |
| `start`        | in   | 1     | Pulso de inicio. Se ignora mientras `busy = 1` |
| `multiplicand` | in   | 32    | Multiplicando sin signo (se captura en el ciclo de `start`) |
| `multiplier`   | in   | 32    | Multiplicador sin signo (se captura en el ciclo de `start`) |
| `busy`         | out  | 1     | 1 mientras la multiplicación está en curso |
| `done`         | out  | 1     | Pulso de 1 ciclo al terminar |
| `product`      | out  | 64    | Producto; válido desde `done` hasta el próximo `start` (durante `busy` contiene sumas parciales) |

## 2. Bloques (uno por cada caja del diagrama)

| Módulo             | Ancho | Función | Señales de control |
|--------------------|-------|---------|--------------------|
| `multiplicand_reg` | 64    | Carga `{32'b0, multiplicand}`; desplaza 1 bit a la izquierda | `load`, `shift_l` |
| `multiplier_reg`   | 32    | Carga `multiplier`; desplaza 1 bit a la derecha; expone su bit 0 (`mult0`), que es la señal "test" | `load`, `shift_r` |
| `product_reg`      | 64    | Se limpia; escribe el resultado de la ALU | `clear`, `write` |
| `mult_alu`         | 64    | Suma `Producto + Multiplicando` (única operación, sin selector `op`) | — |
| `mult_control`     | —     | FSM + contador de repeticiones; lee `mult0` | genera todas las anteriores |

Prioridad en cada registro: `load/clear` > operación (`shift`/`write`) > mantener.

## 3. Máquina de estados (`mult_control`)

| Estado | Acción en este ciclo | Siguiente estado |
|--------|----------------------|------------------|
| `IDLE` | Si `start`: cargar Multiplicando y Multiplicador, limpiar Producto y contador | `start ? RUN : IDLE` |
| `RUN`  | Paso 1: si `mult0 = 1`, `write = 1` (Producto ← Producto + Multiplicando); si `mult0 = 0`, no se escribe. Pasos 2 y 3: `shift_l` del Multiplicando y `shift_r` del Multiplicador. Contador + 1 | `último ? DONE : RUN` |
| `DONE` | `done = 1` durante un ciclo | `IDLE` |

- "último" significa contador = 31, es decir, se está completando la repetición 32.
- La ALU suma el Multiplicando **antes** de desplazarlo, porque todos los registros se actualizan en el mismo flanco.
- `busy = 1` en `RUN`.
- Latencia fija: 1 ciclo por repetición (32 ciclos en `RUN`) más 1 ciclo de `DONE`. Contando desde el ciclo en que se muestrea `start`, `done` aparece 33 ciclos después. No depende de los operandos.

## 4. Anchos de los registros: no hay desbordamiento
A diferencia del divisor, aquí **no** hace falta un bit extra de signo ni una corrección tras simular:
- **Multiplicando de 64 bits:** parte de A < 2³² y se desplaza como máximo 32 veces, así que su valor máximo es A·2³² < 2⁶⁴ y no pierde bits. Si fuera de 32 bits, los desplazamientos le quitarían los bits altos y el resultado saldría mal.
- **Producto de 64 bits:** la suma acumulada nunca supera A·B ≤ (2³² − 1)² < 2⁶⁴, por lo que el acarreo de la ALU nunca se pierde.
- **Multiplicador de 32 bits:** solo se desplaza a la derecha, así que no pierde información útil.
- No se necesita bandera de overflow, ya que 64 bits siempre bastan.

## 5. Casos límite
- **Multiplicando = 0 o Multiplicador = 0**: producto = 0. Es el resultado natural del algoritmo.
- **Multiplicador = 1**: producto = multiplicando (solo se suma en la primera repetición).
- **`FFFF_FFFF × FFFF_FFFF`**: producto = `FFFF_FFFE_0000_0001`, el máximo sin signo.
- **`start` con `busy = 1`**: se ignora.
- Multiplicar es conmutativo, así que intercambiar los operandos da el mismo producto, aunque el número de sumas cambia según los bits en 1 del multiplicador.

## 6. Decisiones a validar en la revisión manual
1. ¿Basta con operandos sin signo? (El algoritmo del libro es sin signo.)
2. ¿`done` como pulso de un ciclo está bien, o lo prefieren sostenido?
3. ¿Se acepta una latencia fija de 33 ciclos, o se prefiere terminar antes cuando el Multiplicador restante sea 0?

## 7. Trazabilidad

| Requisito (especificación)        | Módulo / estado | Prueba (testbench) |
|-----------------------------------|-----------------|--------------------|
| Carga inicial de los registros    | `IDLE` + registros | Todas (resultado depende de ello) |
| Paso 1 (probar Multiplicador0 y sumar) | `RUN`, `mult_alu`, `product_reg` | p. ej. 15 × 25 |
| Paso 1 sin suma (Multiplicador0 = 0) | `RUN` | p. ej. 10 × 20 |
| Paso 2 (desplazar Multiplicando)  | `multiplicand_reg` | 12345678 × 87654321 |
| Paso 3 (desplazar Multiplicador)  | `multiplier_reg` | Todas |
| 32 repeticiones                   | contador        | Revisión de latencia en la simulación |
| Operando = 0                      | todo            | 0 × 12345 |
| Multiplicador = 1                 | todo            | 1 × 1, `FFFF_FFFF × 1` |
| Máximo sin signo (64 bits)        | `product_reg`, `mult_alu` | `FFFF_FFFF × FFFF_FFFF` |
| Ignorar `start` con `busy`        | `mult_control`  | Caso dirigido |