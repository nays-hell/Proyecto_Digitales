# =============================================================================
# err_misaligned_load.s - LH desalineado: no escribe rd y detiene.
# =============================================================================
        li    t1, 77
        sw    t1, 0x100(x0)
        lh    t1, 0x101(x0)         # desalineado: t1 conserva 77
        addi  t2, t1, 1             # no debe ejecutarse
        ebreak

#@ err == 0b0010
#@ x6 == 77
#@ x7 == 0
