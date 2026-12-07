#!/usr/bin/env python3
"""
rv32i_asm.py - Ensamblador RV32I mínimo para los programas de prueba.

Genera un archivo para $readmemh (una palabra de 32 bits por línea, empezando
en la dirección 0x00000000).

Soporta:
  - Todas las instrucciones RV32I (incluidas fence, ecall, ebreak).
  - Pseudoinstrucciones: nop, li, la, mv, not, neg, j, jr, ret, call,
    beqz, bnez, blez, bgez, bltz, bgtz, bgt, ble, bgtu, bleu, seqz, snez.
  - Etiquetas, comentarios con '#' o ';', registros xN o nombres ABI.
  - Directivas: .org <dir>, .word <v>[, <v>...], y se ignoran .text, .globl,
    .section, .align (el código ya está alineado a 4 bytes).

Uso:
  python3 rv32i_asm.py programa.s -o programa.hex [-l listado.txt]
"""
import argparse
import re
import sys

ABI = {
    'zero': 0, 'ra': 1, 'sp': 2, 'gp': 3, 'tp': 4, 't0': 5, 't1': 6, 't2': 7,
    's0': 8, 'fp': 8, 's1': 9, 'a0': 10, 'a1': 11, 'a2': 12, 'a3': 13,
    'a4': 14, 'a5': 15, 'a6': 16, 'a7': 17, 's2': 18, 's3': 19, 's4': 20,
    's5': 21, 's6': 22, 's7': 23, 's8': 24, 's9': 25, 's10': 26, 's11': 27,
    't3': 28, 't4': 29, 't5': 30, 't6': 31,
}

R_TYPE = {  # nombre: (funct3, funct7)
    'add': (0, 0x00), 'sub': (0, 0x20), 'sll': (1, 0x00), 'slt': (2, 0x00),
    'sltu': (3, 0x00), 'xor': (4, 0x00), 'srl': (5, 0x00), 'sra': (5, 0x20),
    'or': (6, 0x00), 'and': (7, 0x00),
}
I_ARITH = {'addi': 0, 'slti': 2, 'sltiu': 3, 'xori': 4, 'ori': 6, 'andi': 7}
I_SHIFT = {'slli': (1, 0x00), 'srli': (5, 0x00), 'srai': (5, 0x20)}
LOADS = {'lb': 0, 'lh': 1, 'lw': 2, 'lbu': 4, 'lhu': 5}
STORES = {'sb': 0, 'sh': 1, 'sw': 2}
BRANCHES = {'beq': 0, 'bne': 1, 'blt': 4, 'bge': 5, 'bltu': 6, 'bgeu': 7}


class AsmError(Exception):
    pass


def reg(tok):
    tok = tok.strip().lower()
    if tok in ABI:
        return ABI[tok]
    m = re.fullmatch(r'x(\d+)', tok)
    if m and int(m.group(1)) < 32:
        return int(m.group(1))
    raise AsmError(f"registro inválido: '{tok}'")


def parse_int(tok):
    tok = tok.strip().replace('_', '')
    try:
        return int(tok, 0)
    except ValueError:
        raise AsmError(f"número inválido: '{tok}'")


def is_number(tok):
    try:
        parse_int(tok)
        return True
    except AsmError:
        return False


def value(tok, labels):
    tok = tok.strip()
    if is_number(tok):
        return parse_int(tok)
    if tok in labels:
        return labels[tok]
    raise AsmError(f"etiqueta desconocida: '{tok}'")


def check_range(v, bits, signed=True, what='inmediato'):
    lo, hi = (-(1 << (bits - 1)), (1 << (bits - 1)) - 1) if signed else (0, (1 << bits) - 1)
    if not lo <= v <= hi:
        raise AsmError(f"{what} fuera de rango ({v} no cabe en {bits} bits)")


def split_mem(op):
    """'imm(rs1)' -> (imm, rs1)"""
    m = re.fullmatch(r'\s*(.*)\(\s*([\w]+)\s*\)\s*', op)
    if not m:
        raise AsmError(f"operando de memoria inválido: '{op}'")
    imm = m.group(1).strip() or '0'
    return imm, m.group(2)


# ----------------------------------------------------------------- codificación
def enc_r(f7, rs2, rs1, f3, rd, opc):
    return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | opc


def enc_i(imm, rs1, f3, rd, opc):
    check_range(imm, 12)
    return ((imm & 0xFFF) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | opc


def enc_s(imm, rs2, rs1, f3, opc):
    check_range(imm, 12)
    imm &= 0xFFF
    return ((imm >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((imm & 0x1F) << 7) | opc


def enc_b(off, rs2, rs1, f3):
    if off & 1:
        raise AsmError("desplazamiento de branch impar")
    check_range(off, 13, what='desplazamiento de branch')
    o = off & 0x1FFF
    return (((o >> 12) & 1) << 31) | (((o >> 5) & 0x3F) << 25) | (rs2 << 20) | (rs1 << 15) | \
           (f3 << 12) | (((o >> 1) & 0xF) << 8) | (((o >> 11) & 1) << 7) | 0x63


def enc_u(imm20, rd, opc):
    return ((imm20 & 0xFFFFF) << 12) | (rd << 7) | opc


def enc_j(off, rd):
    if off & 1:
        raise AsmError("desplazamiento de jal impar")
    check_range(off, 21, what='desplazamiento de jal')
    o = off & 0x1FFFFF
    return (((o >> 20) & 1) << 31) | (((o >> 1) & 0x3FF) << 21) | (((o >> 11) & 1) << 20) | \
           (((o >> 12) & 0xFF) << 12) | (rd << 7) | 0x6F


def li_parts(v):
    """Divide un valor de 32 bits en (hi20, lo12) tal que (hi20<<12) + sext(lo12) = v."""
    v &= 0xFFFFFFFF
    lo = v & 0xFFF
    if lo >= 0x800:
        lo -= 0x1000
    hi = ((v - lo) >> 12) & 0xFFFFF
    return hi, lo


# --------------------------------------------------------------- expansión
def expand(mn, ops, labels, pc, final):
    """Devuelve la lista de (mnemónico, operandos) reales de una línea.
    En la primera pasada (final=False) solo importa cuántas instrucciones son."""
    def lbl(t):
        return value(t, labels) if final else 0

    if mn == 'nop':
        return [('addi', ['x0', 'x0', '0'])]
    if mn in ('li', 'la'):
        rd, src = ops
        if is_number(src):
            v = parse_int(src)
            sv = v if v < (1 << 31) else v - (1 << 32)
            if -2048 <= sv <= 2047:
                return [('addi', [rd, 'x0', str(sv)])]
            two = True
        else:
            two = True
            v = lbl(src)
        if two:
            hi, lo = li_parts(v)
            return [('lui', [rd, str(hi)]), ('addi', [rd, rd, str(lo)])]
    if mn == 'mv':
        return [('addi', [ops[0], ops[1], '0'])]
    if mn == 'not':
        return [('xori', [ops[0], ops[1], '-1'])]
    if mn == 'neg':
        return [('sub', [ops[0], 'x0', ops[1]])]
    if mn == 'seqz':
        return [('sltiu', [ops[0], ops[1], '1'])]
    if mn == 'snez':
        return [('sltu', [ops[0], 'x0', ops[1]])]
    if mn == 'j':
        return [('jal', ['x0', ops[0]])]
    if mn == 'jr':
        return [('jalr', ['x0', '0(' + ops[0] + ')'])]
    if mn == 'ret':
        return [('jalr', ['x0', '0(ra)'])]
    if mn == 'call':
        return [('jal', ['ra', ops[0]])]
    if mn == 'jal' and len(ops) == 1:
        return [('jal', ['ra', ops[0]])]
    if mn == 'jalr' and len(ops) == 1:
        return [('jalr', ['ra', '0(' + ops[0] + ')'])]
    if mn == 'jalr' and len(ops) == 3:
        return [('jalr', [ops[0], ops[2] + '(' + ops[1] + ')'])]
    zb = {'beqz': ('beq', False), 'bnez': ('bne', False), 'bgez': ('bge', False),
          'bltz': ('blt', False), 'blez': ('bge', True), 'bgtz': ('blt', True)}
    if mn in zb:
        real, swap = zb[mn]
        return [(real, ['x0', ops[0], ops[1]] if swap else [ops[0], 'x0', ops[1]])]
    sw = {'bgt': 'blt', 'ble': 'bge', 'bgtu': 'bltu', 'bleu': 'bgeu'}
    if mn in sw:
        return [(sw[mn], [ops[1], ops[0], ops[2]])]
    return [(mn, ops)]


def encode(mn, ops, labels, pc):
    if mn in R_TYPE:
        f3, f7 = R_TYPE[mn]
        return enc_r(f7, reg(ops[2]), reg(ops[1]), f3, reg(ops[0]), 0x33)
    if mn in I_ARITH:
        return enc_i(value(ops[2], labels), reg(ops[1]), I_ARITH[mn], reg(ops[0]), 0x13)
    if mn in I_SHIFT:
        f3, f7 = I_SHIFT[mn]
        sh = value(ops[2], labels)
        check_range(sh, 5, signed=False, what='shamt')
        return enc_r(f7, sh, reg(ops[1]), f3, reg(ops[0]), 0x13)
    if mn in LOADS:
        imm, rs1 = split_mem(ops[1])
        return enc_i(value(imm, labels), reg(rs1), LOADS[mn], reg(ops[0]), 0x03)
    if mn in STORES:
        imm, rs1 = split_mem(ops[1])
        return enc_s(value(imm, labels), reg(ops[0]), reg(rs1), STORES[mn], 0x23)
    if mn in BRANCHES:
        target = value(ops[2], labels)
        return enc_b(target - pc, reg(ops[1]), reg(ops[0]), BRANCHES[mn])
    if mn == 'jal':
        target = value(ops[1], labels)
        return enc_j(target - pc, reg(ops[0]))
    if mn == 'jalr':
        imm, rs1 = split_mem(ops[1])
        return enc_i(value(imm, labels), reg(rs1), 0, reg(ops[0]), 0x67)
    if mn in ('lui', 'auipc'):
        v = value(ops[1], labels)
        check_range(v, 20, signed=False, what='inmediato U')
        return enc_u(v, reg(ops[0]), 0x37 if mn == 'lui' else 0x17)
    if mn == 'fence':
        return 0x0FF0000F  # fence iorw, iorw
    if mn == 'ecall':
        return 0x00000073
    if mn == 'ebreak':
        return 0x00100073
    raise AsmError(f"instrucción desconocida: '{mn}'")


def tokenize(path):
    lines = []
    with open(path, encoding='utf-8') as f:
        for n, raw in enumerate(f, 1):
            line = re.split(r'[#;]', raw, maxsplit=1)[0].strip()
            labels = []
            while True:
                m = re.match(r'^([A-Za-z_.][\w.]*)\s*:\s*(.*)$', line)
                if not m:
                    break
                labels.append(m.group(1))
                line = m.group(2).strip()
            mn, ops = None, []
            if line:
                parts = line.split(None, 1)
                mn = parts[0].lower()
                if len(parts) > 1:
                    ops = [o.strip() for o in parts[1].split(',')]
            lines.append((n, raw.rstrip('\n'), labels, mn, ops))
    return lines


IGNORED = {'.text', '.globl', '.global', '.section', '.align', '.data'}


def assemble(path):
    lines = tokenize(path)
    labels = {}
    # Primera pasada: direcciones
    pc = 0
    for n, raw, lbls, mn, ops in lines:
        try:
            for l in lbls:
                if l in labels:
                    raise AsmError(f"etiqueta repetida: '{l}'")
                labels[l] = pc
            if mn is None or mn in IGNORED:
                continue
            if mn == '.org':
                new = parse_int(ops[0])
                if new < pc or new % 4:
                    raise AsmError(f".org {ops[0]} retrocede o no está alineado")
                pc = new
            elif mn == '.word':
                pc += 4 * len(ops)
            else:
                pc += 4 * len(expand(mn, ops, labels, pc, final=False))
        except (AsmError, IndexError, ValueError) as e:
            raise AsmError(f"{path}:{n}: {e}\n    {raw}")

    # Segunda pasada: codificación
    mem = {}
    listing = []
    pc = 0
    for n, raw, lbls, mn, ops in lines:
        try:
            if mn is None or mn in IGNORED:
                continue
            if mn == '.org':
                pc = parse_int(ops[0])
                continue
            if mn == '.word':
                for o in ops:
                    mem[pc] = value(o, labels) & 0xFFFFFFFF
                    listing.append((pc, mem[pc], raw.strip()))
                    pc += 4
                continue
            for real_mn, real_ops in expand(mn, ops, labels, pc, final=True):
                word = encode(real_mn, real_ops, labels, pc) & 0xFFFFFFFF
                mem[pc] = word
                listing.append((pc, word, raw.strip()))
                pc += 4
        except (AsmError, IndexError, ValueError) as e:
            raise AsmError(f"{path}:{n}: {e}\n    {raw}")
    if mem and max(mem) >= 4096:
        raise AsmError("el programa no cabe en los 4 KB de la memoria de instrucciones")
    return mem, labels, listing


def write_hex(mem, path):
    last = max(mem) if mem else 0
    with open(path, 'w') as f:
        for a in range(0, last + 4, 4):
            f.write(f"{mem.get(a, 0):08x}\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('src')
    ap.add_argument('-o', '--out', required=True)
    ap.add_argument('-l', '--listing')
    a = ap.parse_args()
    try:
        mem, labels, listing = assemble(a.src)
    except AsmError as e:
        sys.exit(f"error: {e}")
    write_hex(mem, a.out)
    if a.listing:
        with open(a.listing, 'w') as f:
            for pc, w, src in listing:
                f.write(f"{pc:08x}  {w:08x}  {src}\n")


if __name__ == '__main__':
    main()
