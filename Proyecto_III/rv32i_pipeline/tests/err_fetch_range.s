# =============================================================================
# err_fetch_range.s - Salto a una dirección fuera de la memoria de
# instrucciones. JALR escribe el enlace; la búsqueda en 0x2000 falla.
# =============================================================================
        li    t0, 0x2000
        jalr  ra, 0(t0)
back:   addi  t1, x0, 1             # no debe ejecutarse
        ebreak

#@ err == 0b1000
#@ x1 == back
#@ x6 == 0
