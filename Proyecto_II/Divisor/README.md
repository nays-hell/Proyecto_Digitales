# Proyecto Corto 2 — Divisor (SystemVerilog)

Divisor secuencial sin signo de 32 bits con restauración (Patterson & Hennessy, cap. 3), hecho siguiendo el marco de trabajo con IA del enunciado.

## Estructura
```
docs/
  01_especificacion_divisor.md   Etapa 1: intención (qué hace)
  02_arquitectura_divisor.md     Etapas 2-3: puertos, bloques, FSM, casos límite, trazabilidad
rtl/
  divider.sv          Top: solo instancia y conecta los bloques
  divisor_reg.sv      Registro Divisor 64 b (shift right)
  remainder_reg.sv    Registro Residuo 64 b + bit de signo rem_neg ("test")
  quotient_reg.sv     Registro Cociente 32 b (shift left)
  div_alu.sv          ALU 64 b (resta / suma) + bit de signo 65
  div_control.sv      FSM IDLE-SUB-TEST-RESTORE-DONE + contador de 33 repeticiones
tb/
  tb_divider.sv       N=32: 17 casos dirigidos + start durante busy + 2000 aleatorios
  tb_divider_n4.sv    N=4: ejemplo del libro (7/2) con traza + exhaustivo 256 casos
sim/
  ondas_n4_7div2.png, ondas_n32_100div7.png   Formas de onda
  tb_divider.vcd, tb_divider_n4.vcd            Abrir con GTKWave
  log_*.txt                                     Salida de las simulaciones
```

## Cómo correrlo
Icarus Verilog (12+):
```
iverilog -g2012 -o sim.vvp rtl/*.sv tb/tb_divider.sv    && vvp sim.vvp
iverilog -g2012 -o sim4.vvp rtl/*.sv tb/tb_divider_n4.sv && vvp sim4.vvp
gtkwave tb_divider_n4.vcd
```
En Vivado / Questa: agregar `rtl/*.sv` como fuentes de diseño y `tb/*.sv` como fuentes de simulación, con `tb_divider` (o `tb_divider_n4`) como top de simulación.

## Resultados
- `tb_divider` (N=32): **PASS, 2018 divisiones, 0 errores**. Revisa además la latencia (67 a 100 ciclos), que `done` dure 1 ciclo y que el resultado se mantenga.
- `tb_divider_n4` (N=4): **PASS, 257 divisiones** (las 256 posibles más el ejemplo del libro). La traza de 7 ÷ 2 coincide paso a paso con la tabla del libro.

## Interfaz
`start` (pulso) captura `dividend` y `divisor`. `busy` queda en alto durante la operación. `done` es un pulso de 1 ciclo, y `quotient`/`remainder` se mantienen hasta el siguiente `start`. Divisor = 0 da cociente `0xFFFFFFFF` y residuo = dividendo.

## Hallazgo durante la verificación (etapa 7)
Usar `Residuo[63]` como signo, como sugiere la figura, falla cuando el divisor es ≥ 2³¹: la resta se desborda en 64 bits (ej. 1 ÷ 0xFFFFFFFF daba Q = 1). Se corrigió tomando el préstamo de la ALU como bit 65 de signo (`rem_neg`). El detalle está en la sección 4 de la arquitectura.

## Diferencia con la figura del enunciado
El diagrama de flujo dice "33rd repetition" pero también "65 repetitions". El 65 viene de la versión de 64 bits del libro; para 32 bits son 33.
