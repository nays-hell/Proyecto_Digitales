#!/bin/bash
# =============================================================
#  Proyecto Corto 1 - Parte 2: Compilación mediante scripting
#  Script 1/2: compila el programa en C++ (Bubble Sort) y genera
#  su código máquina RISC-V (ELF, desensamblado, .bin y .hex).
#
#  Uso:
#     ./compilar_cpp.sh                    # usa bubble_sort.cpp
#     ./compilar_cpp.sh otro.cpp           # otro archivo
#
#  Variables opcionales:
#     PREFIX=riscv64-unknown-elf-   prefijo del toolchain
#     ARCH=rv32i   ABI=ilp32        arquitectura (RV32I base)
#     BUILD=build                   carpeta de salida
# =============================================================

set -e   # detener el script ante cualquier error

# ---------- 1. Configurar el ambiente del toolchain ----------
TOOLS_DIR="/mnt/vol_NFS_rh003/Est_Digitales_2S_2026/tools_riscv"
if [ -f "$TOOLS_DIR/riscv_tools_setup.sh" ]; then
    echo ">> Cargando variables de ambiente: $TOOLS_DIR/riscv_tools_setup.sh"
    # 'source' para que las variables queden en esta misma shell
    source "$TOOLS_DIR/riscv_tools_setup.sh"
fi

# ---------- 2. Detectar el prefijo del compilador ----------
if [ -z "$PREFIX" ]; then
    for p in riscv32-unknown-elf- riscv64-unknown-elf- \
             riscv32-unknown-linux-gnu- riscv64-unknown-linux-gnu- \
             riscv64-linux-gnu-; do
        if command -v "${p}g++" >/dev/null 2>&1; then
            PREFIX="$p"
            break
        fi
    done
fi
if [ -z "$PREFIX" ] || ! command -v "${PREFIX}g++" >/dev/null 2>&1; then
    echo "ERROR: no se encontró el toolchain de RISC-V (riscv*-g++)."
    echo "       Corra: source $TOOLS_DIR/riscv_tools_setup.sh"
    exit 1
fi

CXX="${PREFIX}g++"
AS="${PREFIX}as"
LD="${PREFIX}ld"
OBJDUMP="${PREFIX}objdump"
OBJCOPY="${PREFIX}objcopy"
SIZE="${PREFIX}size"

ARCH="${ARCH:-rv32i}"
ABI="${ABI:-ilp32}"
BUILD="${BUILD:-build}"
# Emulación del enlazador según 32 o 64 bits
if [[ "$ARCH" == rv32* ]]; then LD_EMU="elf32lriscv"; else LD_EMU="elf64lriscv"; fi

echo ">> Toolchain : ${PREFIX}*  ($($CXX -dumpversion))"
echo ">> Arquitect.: -march=$ARCH -mabi=$ABI"
mkdir -p "$BUILD"

CPP_SRC="${1:-bubble_sort.cpp}"

# Genera los archivos de "código máquina" a partir de un ELF
generar_codigo_maquina() {
    local elf="$1"
    local base="${elf%.elf}"
    # Desensamblado: dirección, código máquina (hex) e instrucción
    $OBJDUMP -d -M no-aliases,numeric "$elf"  > "${base}_dump_numerico.txt"
    $OBJDUMP -d -S "$elf"                     > "${base}_dump.txt"
    # Binario crudo con solo las instrucciones (.text)
    $OBJCOPY -O binary -j .text "$elf" "${base}_text.bin"
    # Binario crudo de los datos (.data), si hay
    $OBJCOPY -O binary -j .data "$elf" "${base}_data.bin"
    # Hex en formato Verilog (útil para cargar memorias en HDL)
    $OBJCOPY -O verilog "$elf" "${base}.hex"
    # Una instrucción de 32 bits por línea (hex), útil para revisar/Ripes
    od -An -v -t x4 -w4 "${base}_text.bin" | tr -d ' ' > "${base}_instrucciones.hex"
    $SIZE "$elf"
}

# ================== 3. Compilar el programa C++ ==================
if [ -n "$CPP_SRC" ]; then
    [ -f "$CPP_SRC" ] || { echo "ERROR: no existe $CPP_SRC"; exit 1; }
    NAME=$(basename "${CPP_SRC%.*}")
    OUT="$BUILD/$NAME"
    echo
    echo "================ C++: $CPP_SRC ================"
    CXXFLAGS="-march=$ARCH -mabi=$ABI -O1 -ffreestanding -fno-exceptions -fno-rtti"

    echo "[1/5] Preprocesado        -> $OUT.ii"
    $CXX $CXXFLAGS -E "$CPP_SRC" -o "$OUT.ii"

    echo "[2/5] Compilado a ensamb. -> $OUT.s"
    $CXX $CXXFLAGS -S "$CPP_SRC" -o "$OUT.s"

    echo "[3/5] Ensamblado (objeto) -> $OUT.o"
    $CXX $CXXFLAGS -c "$CPP_SRC" -o "$OUT.o"

    echo "[4/5] Enlazado            -> $OUT.elf"
    $CXX $CXXFLAGS -nostdlib -nostartfiles -static -Wl,-e,_start \
         "$OUT.o" -o "$OUT.elf"

    echo "[5/5] Código máquina      -> ${OUT}_text.bin / .hex / _dump.txt"
    generar_codigo_maquina "$OUT.elf"
fi

echo
echo ">> Listo. Archivos generados en ./$BUILD/"
ls -1 "$BUILD"
