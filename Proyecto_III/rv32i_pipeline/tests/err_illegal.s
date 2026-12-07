# =============================================================================
# err_illegal.s - Instrucción ilegal (0xFFFFFFFF) ejecutada de verdad.
# =============================================================================
        addi  t0, x0, 3
        sw    t0, 0x100(x0)
        .word 0xFFFFFFFF            # ilegal: detiene
        addi  t1, x0, 4             # no debe ejecutarse
        sw    t1, 0x104(x0)
        ebreak

#@ err == 0b0001
#@ x5 == 3
#@ x6 == 0
#@ mem[0x100] == 3
#@ mem[0x104] == 0
