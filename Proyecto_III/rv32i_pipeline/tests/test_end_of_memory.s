# =============================================================================
# test_end_of_memory.s - Código al final de la memoria de instrucciones.
# El lazo termina en 0xFF8 y el salto de salida está en 0xFFC; después IF busca
# 0x1000 y 0x1004 (fuera de rango) por la ruta incorrecta. Esas búsquedas se
# descartan y no deben reportarse como error.
# =============================================================================
        addi  t0, x0, 3
        j     tail
fin:    sw    t1, 0x100(x0)         #@ mem[0x100] == 3
        ebreak

        .org  0xFF0
tail:   addi  t1, t1, 1             # 0xFF0
        addi  t0, t0, -1            # 0xFF4
        bnez  t0, tail              # 0xFF8
        j     fin                   # 0xFFC

#@ err == 0b0001
