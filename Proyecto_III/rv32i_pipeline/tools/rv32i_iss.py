#!/usr/bin/env python3
"""
rv32i_iss.py - Modelo de referencia (simulador a nivel de instrucción).

Está escrito a partir del ISA RV32I y de las reglas del documento de
arquitectura v1.0, NO a partir del RTL, para que la verificación sea
independiente (paso 6 del marco de trabajo):
  - Memorias de 4 KB en 0x000-0xFFF; x0 siempre 0.
  - FENCE (funct3=000) es NOP; ECALL/EBREAK y combinaciones inválidas son
    instrucciones ilegales (Sección 5.1).
  - Errores (Sección 9): ilegal (bit 0), acceso desalineado (bit 1), acceso
    fuera de rango (bit 2), búsqueda inválida (bit 3). La instrucción con
    error se retira sin escribir nada y el procesador se detiene.

Produce, para el testbench:
  trace.hex : 4 palabras por instrucción retirada: pc, instr, (we<<8)|rd, dato
  dmem.hex  : contenido final de la memoria de datos (1024 palabras)
  meta.hex  : instrucciones retiradas, err_status
  regs.hex  : banco de registros final (informativo)
"""
import sys

MASK = 0xFFFFFFFF
NOP = 0x00000013


def sext(v, bits):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v


def s32(v):
    return sext(v, 32)


class Halt(Exception):
    pass


class ISS:
    def __init__(self, imem_words, dmem_words=None):
        self.imem = list(imem_words) + [0] * (1024 - len(imem_words))
        self.dmem = bytearray(4096)
        if dmem_words:
            for i, w in enumerate(dmem_words):
                self.dmem[4 * i:4 * i + 4] = (w & MASK).to_bytes(4, 'little')
        self.x = [0] * 32
        self.pc = 0
        self.err = 0
        self.trace = []
        self.halted = False

    # ------------------------------------------------------------ utilidades
    def retire(self, pc, instr, rd=0, val=None):
        we = val is not None and rd != 0
        if we:
            self.x[rd] = val & MASK
        self.trace.append((pc, instr, (1 << 8 | rd) if we else 0, (val & MASK) if we else 0))

    def fail(self, pc, instr, bits):
        self.err |= bits
        self.retire(pc, instr)
        self.halted = True
        raise Halt()

    @staticmethod
    def legal(i):
        op, f3, f7 = i & 0x7F, (i >> 12) & 7, i >> 25
        if op == 0x33:
            return f7 == 0 or (f7 == 0x20 and f3 in (0, 5))
        if op == 0x13:
            if f3 == 1:
                return f7 == 0
            if f3 == 5:
                return f7 in (0, 0x20)
            return True
        if op == 0x03:
            return f3 in (0, 1, 2, 4, 5)
        if op == 0x23:
            return f3 in (0, 1, 2)
        if op == 0x63:
            return f3 not in (2, 3)
        if op == 0x67:
            return f3 == 0
        if op == 0x0F:
            return f3 == 0
        return op in (0x6F, 0x37, 0x17)

    # ------------------------------------------------------------- un paso
    def step(self):
        pc = self.pc
        if (pc >> 12) or (pc & 3):
            self.fail(pc, NOP, 8)               # búsqueda inválida
        i = self.imem[pc >> 2]
        if not self.legal(i):
            self.fail(pc, i, 1)                 # instrucción ilegal

        op = i & 0x7F
        rd = (i >> 7) & 31
        f3 = (i >> 12) & 7
        rs1 = self.x[(i >> 15) & 31]
        rs2 = self.x[(i >> 20) & 31]
        f7 = i >> 25
        imm_i = sext(i >> 20, 12)
        imm_s = sext(((i >> 25) << 5) | ((i >> 7) & 31), 12)
        imm_b = sext((((i >> 31) & 1) << 12) | (((i >> 7) & 1) << 11) |
                     (((i >> 25) & 0x3F) << 5) | (((i >> 8) & 0xF) << 1), 13)
        imm_u = i & 0xFFFFF000
        imm_j = sext((((i >> 31) & 1) << 20) | (((i >> 12) & 0xFF) << 12) |
                     (((i >> 20) & 1) << 11) | (((i >> 21) & 0x3FF) << 1), 21)
        next_pc = (pc + 4) & MASK

        if op in (0x33, 0x13):                  # aritméticas R / I
            b = rs2 if op == 0x33 else imm_i & MASK
            sh = b & 31
            if f3 == 0:
                v = rs1 - b if (op == 0x33 and f7 == 0x20) else rs1 + b
            elif f3 == 1:
                v = rs1 << sh
            elif f3 == 2:
                v = int(s32(rs1) < s32(b))
            elif f3 == 3:
                v = int(rs1 < b)
            elif f3 == 4:
                v = rs1 ^ b
            elif f3 == 5:
                v = (s32(rs1) >> sh) if (f7 == 0x20) else (rs1 >> sh)
            elif f3 == 6:
                v = rs1 | b
            else:
                v = rs1 & b
            self.retire(pc, i, rd, v)
        elif op == 0x37:                         # LUI
            self.retire(pc, i, rd, imm_u)
        elif op == 0x17:                         # AUIPC
            self.retire(pc, i, rd, pc + imm_u)
        elif op == 0x6F:                         # JAL
            self.retire(pc, i, rd, pc + 4)
            next_pc = (pc + imm_j) & MASK
        elif op == 0x67:                         # JALR
            t = (rs1 + imm_i) & MASK & ~1
            self.retire(pc, i, rd, pc + 4)
            next_pc = t
        elif op == 0x63:                         # branches
            cond = {0: rs1 == rs2, 1: rs1 != rs2, 4: s32(rs1) < s32(rs2),
                    5: s32(rs1) >= s32(rs2), 6: rs1 < rs2, 7: rs1 >= rs2}[f3]
            self.retire(pc, i)
            if cond:
                next_pc = (pc + imm_b) & MASK
        elif op in (0x03, 0x23):                 # loads / stores
            addr = (rs1 + (imm_i if op == 0x03 else imm_s)) & MASK
            size = 1 << (f3 & 3)
            bits = (2 if addr % size else 0) | (4 if addr >> 12 else 0)
            if bits:
                self.fail(pc, i, bits)
            if op == 0x03:
                raw = int.from_bytes(self.dmem[addr:addr + size], 'little')
                v = raw if f3 & 4 else sext(raw, 8 * size)
                self.retire(pc, i, rd, v)
            else:
                self.dmem[addr:addr + size] = (rs2 & ((1 << 8 * size) - 1)).to_bytes(size, 'little')
                self.retire(pc, i)
        elif op == 0x0F:                         # FENCE = NOP
            self.retire(pc, i)
        self.pc = next_pc

    def run(self, max_steps=200000):
        try:
            for _ in range(max_steps):
                self.step()
        except Halt:
            return
        raise RuntimeError(f"el programa no terminó en {max_steps} instrucciones")

    def dmem_words(self):
        return [int.from_bytes(self.dmem[4 * k:4 * k + 4], 'little') for k in range(1024)]

    def write_outputs(self, outdir):
        with open(f"{outdir}/trace.hex", 'w') as f:
            for t in self.trace:
                f.write(''.join(f"{w & MASK:08x}\n" for w in t))
        with open(f"{outdir}/dmem.hex", 'w') as f:
            f.write(''.join(f"{w:08x}\n" for w in self.dmem_words()))
        with open(f"{outdir}/meta.hex", 'w') as f:
            f.write(f"{len(self.trace):08x}\n{self.err:08x}\n")
        with open(f"{outdir}/regs.hex", 'w') as f:
            f.write(''.join(f"{r:08x}\n" for r in self.x))


def load_hex(path):
    with open(path) as f:
        return [int(l, 16) for l in f if l.strip()]


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit("uso: rv32i_iss.py prog.hex directorio_salida")
    iss = ISS(load_hex(sys.argv[1]))
    iss.run()
    iss.write_outputs(sys.argv[2])
    print(f"retiradas={len(iss.trace)} err_status={iss.err:04b}")
