# Arquitectura — Divisor secuencial de 32 bits

> Etapa 2 del marco: arquitectura formal derivada de `01_especificacion_divisor.md`.
> Etapa 3: **revisar a mano este documento antes de aceptar el RTL** (ver "Decisiones a validar").

## 1. Interfaz del módulo superior `divider`

| Puerto      | Dir. | Ancho | Descripción |
|-------------|------|-------|-------------|
| `clk`       | in   | 1     | Reloj, flanco de subida |
| `rst_n`     | in   | 1     | Reset asíncrono, activo en bajo |
| `start`     | in   | 1     | Pulso de inicio. Se ignora mientras `busy = 1` |
| `dividend`  | in   | 32    | Dividendo sin signo (se captura en el ciclo de `start`) |
| `divisor`   | in   | 32    | Divisor sin signo (se captura en el ciclo de `start`) |
| `busy`      | out  | 1     | 1 mientras la división está en curso |
| `done`      | out  | 1     | Pulso de 1 ciclo al terminar |
| `quotient`  | out  | 32    | Cociente; válido desde `done` hasta el próximo `start` |
| `remainder` | out  | 32    | Residuo (mitad baja del registro Residuo); misma validez |

## 2. Bloques (uno por cada caja del diagrama)

| Módulo          | Ancho | Función | Señales de control |
|-----------------|-------|---------|--------------------|
| `divisor_reg`   | 64    | Carga `{divisor, 32'b0}`; desplaza 1 bit a la derecha | `load`, `shift_r` |
| `remainder_reg` | 64 (+1 signo) | Carga `{32'b0, dividend}`; escribe el resultado de la ALU y guarda su bit de signo `rem_neg` | `load`, `write` |
| `quotient_reg`  | 32    | Se limpia; desplaza a la izquierda insertando `q_bit` | `clear`, `shift_l`, `q_bit` |
| `div_alu`       | 64    | `op = 0`: Residuo − Divisor; `op = 1`: Residuo + Divisor. Salida extra `neg` (sección 4) | `op` |
| `div_control`   | —     | FSM + contador de repeticiones; lee `rem_neg` ("test") | genera todas las anteriores |

Prioridad en cada registro: `load/clear` > operación (`shift`/`write`) > mantener.

## 3. Máquina de estados (`div_control`)

| Estado    | Acción en este ciclo | Siguiente estado |
|-----------|----------------------|------------------|
| `IDLE`    | Si `start`: cargar Divisor y Residuo, limpiar Cociente y contador | `start ? SUB : IDLE` |
| `SUB`     | Paso 1: ALU resta, `rem_write = 1` | `TEST` |
| `TEST`    | Revisa `rem_neg`. Si es 0 (≥ 0): paso 2a (`q_shift`, `q_bit = 1`) + paso 3 (`div_shift`), contador + 1 | `rem_neg ? RESTORE : (último ? DONE : SUB)` |
| `RESTORE` | Paso 2b: ALU suma, `rem_write = 1`, `q_shift` con `q_bit = 0` + paso 3 (`div_shift`), contador + 1 | `último ? DONE : SUB` |
| `DONE`    | `done = 1` durante un ciclo | `IDLE` |

- "último" significa contador = 32, es decir, se está completando la repetición 33.
- En `RESTORE` la ALU suma el Divisor **antes** de desplazarlo, porque todos los registros se actualizan en el mismo flanco.
- `busy = 1` en `SUB`, `TEST` y `RESTORE`.
- Latencia: 2 ciclos por repetición sin restauración y 3 con restauración, más `DONE`. Entre 67 y 100 ciclos desde `start` hasta `done`.

## 4. Señal "test": bit de signo de 65 bits (corrección tras simular)
**Primera versión (incorrecta):** usar `rem[63]` como signo. La simulación (etapa 7) la descartó: si el divisor tiene su bit 31 en 1 (divisor ≥ 2³¹), el Divisor de 64 bits vale ≥ 2⁶³. Entonces Residuo − Divisor cae por debajo de −2⁶³, se desborda en 64 bits y el bit 63 sale en 0 aunque el resultado sea negativo. Ejemplo: 1 ÷ 0xFFFF_FFFF daba Q = 1 en vez de 0. La figura del libro tiene esta misma limitación; sus ejemplos de 4 bits no la tocan.

**Corrección:** la ALU entrega además `neg`, el bit 65 del resultado:
- En la resta (`op = 0`), `neg` = préstamo (borrow) de la resta sin signo, es decir 1 si Residuo < Divisor.
- En la suma de restauración (`op = 1`), `neg = 0`, porque el residuo restaurado siempre es ≥ 0.

`remainder_reg` guarda `neg` en un flip-flop extra (`rem_neg`) cada vez que escribe el resultado de la ALU. Ese flip-flop funciona como bit 64 de signo del Residuo, y es la señal "test" que lee el control en `TEST`. El Residuo visible sigue siendo de 64 bits, como en el diagrama.

## 5. Casos límite
- **Divisor = 0**: la resta nunca da negativo, así que cociente = `0xFFFF_FFFF` y residuo = dividendo. Es el resultado natural del algoritmo (igual al de RISC-V `divu`/`remu`). No se agregó una bandera de error.
- **Dividendo < divisor**: cociente 0, residuo = dividendo.
- **`start` con `busy = 1`**: se ignora.
- La primera repetición siempre produce bit 0 (si divisor ≠ 0); ese bit sale del Cociente de 32 bits y no afecta el resultado.

## 6. Decisiones a validar en la revisión manual
1. ¿Basta con operandos sin signo? (El algoritmo del libro es sin signo.)
2. ¿Se acepta el comportamiento ante divisor = 0, o se quiere una bandera `div_by_zero`?
3. ¿`done` como pulso de un ciclo está bien, o lo prefieren sostenido?

## 7. Trazabilidad

| Requisito (especificación)       | Módulo / estado | Prueba (testbench) |
|----------------------------------|-----------------|--------------------|
| Carga inicial de los registros   | `IDLE` + registros | Todas (resultado depende de ello) |
| Paso 1 (resta)                   | `SUB`, `div_alu` | Vectores dirigidos y aleatorios |
| Paso 2a (Residuo ≥ 0)            | `TEST`          | p. ej. 100 ÷ 7 |
| Paso 2b (restaurar)              | `RESTORE`       | p. ej. 3 ÷ 10 |
| Paso 3 + 33 repeticiones         | contador        | Revisión de latencia en la simulación |
| Divisor = 0                      | todo            | Caso dirigido |
| Divisor ≥ 2³¹ (signo de 65 bits) | `div_alu.neg`, `rem_neg` | 1/max, max/max, aleatorios grandes |
| Ignorar `start` con `busy`       | `div_control`   | Caso dirigido |
