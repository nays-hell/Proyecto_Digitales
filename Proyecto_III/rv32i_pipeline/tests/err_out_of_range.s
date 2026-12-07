# =============================================================================
# err_out_of_range.s - LW fuera de rango (0x1000) y SW fuera de rango.
# =============================================================================
        li    t0, 0x1000
        addi  t1, x0, 5
        sw    t1, 0x0FC(x0)
        lw    t1, 0(t0)             # fuera de rango: t1 conserva 5
        sw    t1, 0x0F8(x0)         # no debe ejecutarse
        ebreak

#@ err == 0b0100
#@ x6 == 5
#@ mem[0x0F8] == 0
#@ mem[0x0FC] == 5
