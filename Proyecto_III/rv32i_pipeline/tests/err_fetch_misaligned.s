# =============================================================================
# err_fetch_misaligned.s - JALR a 0x102: el bit 0 ya es 0, pero la dirección
# no es múltiplo de 4, así que la búsqueda es desalineada.
# =============================================================================
        li    t0, 0x103
        jalr  x0, 0(t0)             # destino = 0x103 & ~1 = 0x102
        addi  t1, x0, 1
        ebreak

#@ err == 0b1000
#@ x6 == 0
