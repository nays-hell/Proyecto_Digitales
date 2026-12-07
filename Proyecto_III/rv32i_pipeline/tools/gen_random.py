#!/usr/bin/env python3
"""
gen_random.py - Genera programas aleatorios para estresar forwarding, stalls
load-use y saltos. Usa pocos registros para que haya muchas dependencias.

Reglas para que el programa siempre termine y no falle:
  - Los loads/stores usan como base x0 o el registro s0 (fijo en 0x400), con
    desplazamientos alineados dentro de 0x400-0x5FC.
  - Los branches y jal solo saltan hacia adelante, un poco más allá.
  - Termina con EBREAK.

Uso: python3 gen_random.py SEMILLA N_INSTR > tests/random_SEMILLA.s
"""
import random
import sys

REGS = ['t0', 't1', 't2', 't3', 'a0', 'a1']
R_OPS = ['add', 'sub', 'and', 'or', 'xor', 'sll', 'srl', 'sra', 'slt', 'sltu']
I_OPS = ['addi', 'andi', 'ori', 'xori', 'slti', 'sltiu']
SH_OPS = ['slli', 'srli', 'srai']
BR_OPS = ['beq', 'bne', 'blt', 'bge', 'bltu', 'bgeu']


def main():
    seed, n = int(sys.argv[1]), int(sys.argv[2])
    rnd = random.Random(seed)
    out = [f"# Programa aleatorio, semilla {seed}", "        li    s0, 0x400"]
    for r in REGS:
        out.append(f"        li    {r}, {rnd.randint(-3000, 3000)}")
    pending = []  # etiquetas de destino aún no emitidas: [nombre, instr_restantes]
    lbl = 0
    for k in range(n):
        for p in [p for p in pending if p[1] == 0]:
            out.append(f"{p[0]}:")
            pending.remove(p)
        for p in pending:
            p[1] -= 1
        c = rnd.random()
        rd, a, b = rnd.choice(REGS), rnd.choice(REGS), rnd.choice(REGS)
        off = 0x400 + 4 * rnd.randint(0, 127)
        if c < 0.30:
            out.append(f"        {rnd.choice(R_OPS):5s} {rd}, {a}, {b}")
        elif c < 0.45:
            out.append(f"        {rnd.choice(I_OPS):5s} {rd}, {a}, {rnd.randint(-2048, 2047)}")
        elif c < 0.50:
            out.append(f"        {rnd.choice(SH_OPS):5s} {rd}, {a}, {rnd.randint(0, 31)}")
        elif c < 0.62:
            kind = rnd.choice(['lw', 'lw', 'lh', 'lhu', 'lb', 'lbu'])
            align = {'lw': 4, 'lh': 2, 'lhu': 2, 'lb': 1, 'lbu': 1}[kind]
            o = off + rnd.randrange(0, 4, align)
            base = rnd.choice(['x0', 's0'])
            disp = o if base == 'x0' else o - 0x400
            out.append(f"        {kind:5s} {rd}, {disp}({base})")
        elif c < 0.74:
            kind = rnd.choice(['sw', 'sw', 'sh', 'sb'])
            align = {'sw': 4, 'sh': 2, 'sb': 1}[kind]
            o = off + rnd.randrange(0, 4, align)
            base = rnd.choice(['x0', 's0'])
            disp = o if base == 'x0' else o - 0x400
            out.append(f"        {kind:5s} {a}, {disp}({base})")
        elif c < 0.90 and k < n - 6:
            name = f"L{lbl}"
            lbl += 1
            pending.append([name, rnd.randint(0, 4)])
            out.append(f"        {rnd.choice(BR_OPS):5s} {a}, {b}, {name}")
        elif c < 0.95 and k < n - 6:
            name = f"L{lbl}"
            lbl += 1
            pending.append([name, rnd.randint(0, 3)])
            out.append(f"        jal   {rd}, {name}")
        else:
            out.append(f"        lui   {rd}, {rnd.randint(0, 0xFFFFF)}")
    for p in pending:
        out.append(f"{p[0]}:")
    for i, r in enumerate(REGS):        # vuelca los registros a memoria
        out.append(f"        sw    {r}, {0x600 + 4 * i}(x0)")
    out.append("        ebreak")
    out.append("#@ err == 0b0001")
    print('\n'.join(out))


if __name__ == '__main__':
    main()
