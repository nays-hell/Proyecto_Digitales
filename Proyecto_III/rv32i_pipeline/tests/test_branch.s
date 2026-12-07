# =============================================================================
# test_branch.s - Branches (tomados y no tomados), JAL, JALR y descarte de la
# ruta incorrecta.
#   s0 cuenta errores: lo incrementan las instrucciones de la ruta incorrecta.
#   s1 acumula un bit por cada caso que se comportó bien.
# Valores: t0 = 1, t1 = -1 (0xFFFFFFFF), t2 = 1
# =============================================================================
        li    t0, 1
        li    t1, -1
        li    t2, 1

        beq   t0, t2, ok0           # 1) BEQ tomado
        addi  s0, s0, 1
        addi  s0, s0, 1
ok0:    ori   s1, s1, 0x001
        beq   t0, t1, bad           # 2) BEQ no tomado
        ori   s1, s1, 0x002
        bne   t0, t1, ok2           # 3) BNE tomado
        addi  s0, s0, 1
ok2:    ori   s1, s1, 0x004
        bne   t0, t2, bad           # 4) BNE no tomado
        ori   s1, s1, 0x008
        blt   t1, t0, ok4           # 5) BLT tomado (-1 < 1)
        addi  s0, s0, 1
ok4:    ori   s1, s1, 0x010
        blt   t0, t1, bad           # 6) BLT no tomado
        ori   s1, s1, 0x020
        bge   t0, t1, ok6           # 7) BGE tomado (1 >= -1)
        addi  s0, s0, 1
ok6:    ori   s1, s1, 0x040
        bge   t1, t0, bad           # 8) BGE no tomado
        ori   s1, s1, 0x080
        bge   t0, t2, ok8           # 9) BGE tomado por igualdad
        addi  s0, s0, 1
ok8:    ori   s1, s1, 0x100
        bltu  t0, t1, ok9           # 10) BLTU tomado (1 < 0xFFFFFFFF)
        addi  s0, s0, 1
ok9:    ori   s1, s1, 0x200
        bltu  t1, t0, bad           # 11) BLTU no tomado
        ori   s1, s1, 0x400
        bgeu  t1, t0, ok11          # 12) BGEU tomado
        addi  s0, s0, 1
ok11:   li    a0, 0x800
        or    s1, s1, a0
        bgeu  t0, t1, bad           # 13) BGEU no tomado
        li    a0, 0x1000
        or    s1, s1, a0
        bgeu  t0, t2, ok13          # 14) BGEU tomado por igualdad
        addi  s0, s0, 1
ok13:   li    a0, 0x2000
        or    s1, s1, a0

# ------------------------------------------- forwarding hacia el comparador
        addi  t3, x0, 7
        addi  t4, x0, 7
        beq   t3, t4, ok14          # 15) t4 desde EX/MEM, t3 desde MEM/WB
        addi  s0, s0, 1
ok14:   li    a0, 0x4000
        or    s1, s1, a0
        sw    t3, 0x300(x0)
        lw    t5, 0x300(x0)
        beq   t5, t4, ok15          # 16) load-use + branch
        addi  s0, s0, 1
ok15:   li    a0, 0x8000
        or    s1, s1, a0

# --------------------------------------------------------- JAL y JALR
        li    a1, 0
        jal   ra, inc               # llamada
        jal   ra, inc
ret2:   la    t0, tgt
        jalr  x0, 1(t0)             # destino impar: el bit 0 se fuerza a 0
        addi  s0, s0, 1
        addi  s0, s0, 1
tgt:    la    t1, tgt2
        jalr  t1, 0(t1)             # rd = rs1: el enlace no afecta el destino
        addi  s0, s0, 1
tgt2:   la    t2, tgt3
        sw    t2, 0x304(x0)
        lw    t3, 0x304(x0)
        jalr  x0, 0(t3)             # load-use + JALR
        addi  s0, s0, 1
        sw    t3, 0x3F0(x0)         # ruta incorrecta: no debe escribir
tgt3:   j     loop_init
        .word 0x00000000            # ilegal en la ruta incorrecta: sin error
        .word 0xFFFFFFFF

inc:    addi  a1, a1, 1
        ret

# ----------------------------------------------------------- bucle 10..1
loop_init:
        li    t0, 10
        li    a2, 0
loop:   add   a2, a2, t0
        addi  t0, t0, -1
        bnez  t0, loop

        sw    s0, 0x310(x0)         #@ mem[0x310] == 0
        sw    s1, 0x314(x0)         #@ mem[0x314] == 0xFFFF
        sw    a1, 0x318(x0)         #@ mem[0x318] == 2
        sw    a2, 0x31C(x0)         #@ mem[0x31C] == 55
        sw    ra, 0x320(x0)         #@ mem[0x320] == ret2
        ebreak

bad:    addi  s0, s0, 100
        sw    s0, 0x310(x0)
        ebreak

#@ err == 0b0001
#@ mem[0x3F0] == 0
#@ x6 == tgt + 12
