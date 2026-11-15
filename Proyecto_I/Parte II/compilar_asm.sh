#!/bin/bash
# =============================================================
#  Proyecto Corto 1 - Parte 2: Compilación mediante scripting
#  Script 2/2: compila el programa en ensamblador (Pong) y genera
#  su código máquina RISC-V (ELF, desensamblado, .bin y .hex).
#
#  Uso:
#     ./compilar_asm.sh                    # usa la carpeta pong/
#     ./compilar_asm.sh pong               # carpeta con varios .asm/.s
#     ./compilar_asm.sh programa.s         # un solo archivo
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
        if command -v "${p}as" >/dev/null 2>&1; then
            PREFIX="$p"
            break
        fi
    done
fi
if [ -z "$PREFIX" ] || ! command -v "${PREFIX}as" >/dev/null 2>&1; then
    echo "ERROR: no se encontró el toolchain de RISC-V (riscv*-as)."
    echo "       Corra: source $TOOLS_DIR/riscv_tools_setup.sh"
    exit 1
fi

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

echo ">> Toolchain : ${PREFIX}*  ($($AS --version | head -1))"
echo ">> Arquitect.: -march=$ARCH -mabi=$ABI"
mkdir -p "$BUILD"

ASM_SRC="${1:-pong}"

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

# ============== 4. Compilar el programa en ensamblador ==============
# Acepta un solo archivo (.s/.asm) o una carpeta con varios módulos
# (como en RARS con "Assemble all files in directory"). Cada archivo se
# ensambla por separado y luego se enlazan todos en un solo ELF.
if [ -n "$ASM_SRC" ]; then
    if [ -d "$ASM_SRC" ]; then
        ASM_DIR="$ASM_SRC"
        # main va primero para que el programa empiece al inicio de .text
        mapfile -t ASM_FILES < <(ls "$ASM_DIR"/main.asm "$ASM_DIR"/main.s 2>/dev/null || true; \
            ls "$ASM_DIR"/*.asm "$ASM_DIR"/*.s 2>/dev/null | grep -vE '/main\.(asm|s)$' || true)
    elif [ -f "$ASM_SRC" ]; then
        ASM_DIR=$(dirname "$ASM_SRC")
        ASM_FILES=("$ASM_SRC")
    else
        echo "ERROR: no existe $ASM_SRC"; exit 1
    fi
    [ ${#ASM_FILES[@]} -gt 0 ] || { echo "ERROR: no hay .asm/.s en $ASM_SRC"; exit 1; }

    NAME=$(basename "${ASM_SRC%.*}")
    OUT="$BUILD/$NAME"
    mkdir -p "$OUT.obj"
    echo
    echo "============ Ensamblador: $ASM_SRC (${#ASM_FILES[@]} archivo/s) ============"

    # Ripes define símbolos propios para sus periféricos (LED_MATRIX_0_BASE,
    # D_PAD_0_UP...). Si se usan, se definen en ripes_defs.txt (NOMBRE=VALOR).
    DEFSYMS=""
    if [ -f ripes_defs.txt ]; then
        while IFS='=' read -r k v; do
            k=$(echo "$k" | tr -d '[:space:]'); v=$(echo "$v" | tr -d '[:space:]')
            [[ -z "$k" || "$k" == \#* ]] && continue
            DEFSYMS="$DEFSYMS --defsym $k=$v"
        done < ripes_defs.txt
        echo ">> Usando símbolos de ripes_defs.txt"
    fi

    echo "[1/3] Ensamblado de cada módulo -> $OUT.obj/*.o"
    OBJS=()
    for f in "${ASM_FILES[@]}"; do
        o="$OUT.obj/$(basename "${f%.*}").o"
        echo "      $f"
        # -I para que funcione .include "constantes.asm"
        $AS -march="$ARCH" -mabi="$ABI" -I "$ASM_DIR" $DEFSYMS "$f" -o "$o"
        OBJS+=("$o")
    done

    # Punto de entrada: _start si existe; si no, main
    ENTRY=""
    if   cat "${OBJS[@]}" | grep -aq "_start"; then ENTRY="-e _start"
    elif cat "${OBJS[@]}" | grep -aq "main";   then ENTRY="-e main"
    fi

    # Misma distribución de memoria que RARS/Ripes por defecto:
    # .text en 0x00400000 y .data en 0x10010000
    echo "[2/3] Enlazado (text=0x00400000, data=0x10010000) -> $OUT.elf"
    $LD -m "$LD_EMU" $ENTRY -Ttext=0x00400000 -Tdata=0x10010000 \
        "${OBJS[@]}" -o "$OUT.elf"

    echo "[3/3] Código máquina      -> ${OUT}_text.bin / .hex / _dump.txt"
    generar_codigo_maquina "$OUT.elf"
fi

echo
echo ">> Listo. Archivos generados en ./$BUILD/"
ls -1 "$BUILD"
