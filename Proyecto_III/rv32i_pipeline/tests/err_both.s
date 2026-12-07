# =============================================================================
# err_both.s - Una instrucción con dos errores: LW a 0x00001002 es
# desalineada y fuera de rango; err_status guarda ambos bits.
# =============================================================================
        li    t0, 0x1000
        lw    t1, 2(t0)
        ebreak

#@ err == 0b0110
