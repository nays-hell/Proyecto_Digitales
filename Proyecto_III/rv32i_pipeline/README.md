# Procesador RV32I segmentado (5 etapas) – implementación en SystemVerilog

Implementación del Documento de Arquitectura v1.0 con predicción **always-not-taken**.
Todo el RTL es sintetizable y no usa primitivas de fabricante. La verificación se hace en
simulación con **Icarus Verilog** o **Verilator** (ambos gratuitos).

## Estructura

```
rtl/
  rv32i_pkg.sv          constantes, ctrl_t (12 bits) y structs de los registros de segmentación
  top.sv                nivel 1: pipeline + memorias (sin lógica propia)
  pipeline.sv           nivel 2: etapas, registros de segmentación y unidades
  stages/               stage_if, stage_id, stage_ex, stage_mem, stage_wb
  pipe_regs/            reg_if_id, reg_id_ex, reg_ex_mem, reg_mem_wb
  units/                hazard_unit, forwarding_unit, branch_pred_unit (ANT)
  components/           alu, alu_control, branch_comp, imm_gen, reg_file, control_unit
  memory/               instr_mem, data_mem (4 KB cada una, lectura combinacional)
  files.f               lista de archivos en orden de compilación
tb/tb_top.sv            testbench autoverificable
tools/
  rv32i_asm.py          ensamblador RV32I mínimo (.s -> .hex)
  rv32i_iss.py          modelo de referencia (simulador de instrucciones)
  run_tests.py          ensambla, corre el modelo, simula y resume
  gen_random.py         genera programas aleatorios
tests/                  programas de prueba (.s) con valores esperados "#@"
```

## Cómo se verifica

El testbench no compara contra el RTL sino contra un modelo independiente (`rv32i_iss.py`),
escrito desde el ISA y desde las reglas del documento de arquitectura. Para cada prueba:

1. Cada instrucción que se retira (`dbg_valid`) debe coincidir, en orden, con la traza del
   modelo: PC, instrucción, registro destino y dato escrito.
2. Al detenerse el procesador, `dbg_err` y toda la memoria de datos deben ser iguales a las del modelo.
3. Además, cada `.s` trae anotaciones `#@` con valores calculados a mano, que verifican al propio modelo.

Pruebas incluidas:

| Prueba | Qué cubre |
|---|---|
| `test_alu` | Todas las operaciones R/I, LUI, AUIPC, FENCE, forwarding EX/MEM, MEM/WB y bypass WB→ID, prioridad EX/MEM, x0 |
| `test_mem` | LB/LH/LW/LBU/LHU, SB/SH/SW, extensión de signo, load-use en rs1, rs2 y dato de store, última palabra de memoria |
| `test_branch` | Los 6 branches tomados y no tomados, forwarding al comparador, load-use + branch, JAL/JALR, descarte de la ruta incorrecta |
| `test_programs` | Ordenamiento burbuja con signo y Fibonacci(20) |
| `test_end_of_memory` | Búsquedas fuera de rango en la ruta incorrecta: no deben reportar error |
| `err_*` (7 pruebas) | Cada tipo de error y la detención precisa: lo anterior a la falla tiene efecto y lo posterior no |
| `--random N` | Programas aleatorios con muchas dependencias, branches, loads y stores |

Penalizaciones medidas, iguales a las del documento: 1 ciclo por stall load-use y 2 ciclos por
branch tomado o jump. El CPI que reporta el testbench incluye los 4 ciclos de llenado del pipeline.

## Requisitos

- Python 3.8 o superior (solo biblioteca estándar).
- Uno de los dos simuladores, en el PATH:
  - **Icarus Verilog 12** (`iverilog`, `vvp`). En Windows hay instalador en bleyer.org/icarus; en
    Linux/WSL, `sudo apt install iverilog`.
  - **Verilator 5** (`verilator`, más un compilador de C++ y `make`). En Windows se usa desde WSL o
    MSYS2; en Linux, `sudo apt install verilator`.
- Opcional: GTKWave para ver las ondas (`.vcd`).

## Correr las pruebas

Desde la raíz del proyecto:

```bash
python3 tools/run_tests.py                       # todas las pruebas con Icarus
python3 tools/run_tests.py --sim verilator       # todas las pruebas con Verilator
python3 tools/run_tests.py --random 50           # más 50 programas aleatorios
python3 tools/run_tests.py test_mem --trace      # imprime cada instrucción retirada
python3 tools/run_tests.py test_mem --vcd        # ondas en build/test_mem/waves.vcd
gtkwave build/test_mem/waves.vcd                 # abrir las ondas
```

El script compila el RTL y el testbench una sola vez y luego corre cada prueba. Al final imprime una
tabla con el resultado, los ciclos y el CPI de cada una. Icarus compila en segundos; Verilator tarda
más en compilar (genera C++), pero simula más rápido.

Para correr el simulador a mano, sin el script (después de `python3 tools/run_tests.py --prepare-only`):

```bash
# Icarus
iverilog -g2012 -s tb_top -o build/tb_top.vvp -c rtl/files.f tb/tb_top.sv
vvp -n build/tb_top.vvp +TEST=build/test_alu/

# Verilator
verilator --binary --timing --trace -Wno-fatal -Wno-lint -Wno-style -Wno-TIMESCALEMOD \
          --top-module tb_top -f rtl/files.f tb/tb_top.sv -Mdir build/obj_dir -o vtb
build/obj_dir/vtb +TEST=build/test_alu/
```

Para síntesis, `top` acepta los parámetros `IMEM_INIT` y `DMEM_INIT` con la ruta de un `.hex`.

## Escribir pruebas propias

**Con el ensamblador incluido:** cree `tests/mi_prueba.s` y termine el programa con `ebreak`
(se decodifica como ilegal y detiene el procesador; por eso las pruebas esperan `err == 0b0001`).
Las anotaciones opcionales `#@` se verifican contra el modelo:

```
#@ x5 == 0x123          # registro (también nombres ABI: t0, a0, ...)
#@ mem[0x100] == 42     # palabra en memoria de datos
#@ err == 0b0001        # err_status final
#@ x1 == etiqueta + 4   # se pueden usar etiquetas
```

**Desde RARS:** en *Settings → Memory Configuration* elija **Compact, Text at Address 0**, ensamble y
exporte con *File → Dump Memory* (segmento `.text`, formato *Hexadecimal Text*). Luego:
`python3 tools/run_tests.py ruta/al/programa.hex`. Como la memoria de datos de este procesador ocupa
0x000–0xFFF en su propio espacio, no use `.data` ni `la`: acceda a la memoria con direcciones
explícitas (por ejemplo `sw t0, 0x100(x0)`).

## Decisiones tomadas durante la implementación

El documento no asignaba módulo a estas piezas; quedaron así:

- `halted` y `err_status` viven en la Hazard Detection Unit, que es la que gobierna la detención.
- Las tres unidades (riesgos, adelantamiento y predicción) se instancian dentro de `pipeline`
  (nivel 2), y `top` solo contiene el pipeline y las dos memorias.
- `branch_pred_unit` ya tiene la interfaz del Anexo B (consulta en ID, actualización desde EX);
  con ANT devuelve siempre `pred_taken = 0`.
- Además de anular `RegWrite` por error en MEM, WB bloquea la escritura con `halted`. Es redundante a
  propósito: cualquiera de las dos protecciones basta para que la instrucción con error no escriba.

## Estado

- Las 12 pruebas dirigidas y los programas aleatorios pasan en Icarus Verilog 12 y en Verilator 5,
  con los mismos ciclos en ambos simuladores.
- Lint de Verilator `-Wall` limpio (salvo avisos de señales sin usar, esperables en `dbg_*`).
- Prueba de mutaciones: de 17 errores introducidos a propósito en el RTL, el testbench detecta todos
  menos dos que no cambian el comportamiento (la burbuja de IF/ID con instrucción 0, que nunca se
  decodifica como válida, y la anulación de RegWrite, cubierta también por `halted`).
- No se sintetizó ni se probó en placa.
