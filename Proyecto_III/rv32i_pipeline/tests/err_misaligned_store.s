# =============================================================================
# err_misaligned_store.s - SW desalineado: detención precisa (Sección 9.4).
# Lo anterior a la falla tiene efecto; la falla y lo posterior, no.
# =============================================================================
start:  li    t0, 0x123
        sw    t0, 0x100(x0)         # se ejecuta
        addi  t1, x0, 1             # se ejecuta (está en WB cuando falla el SW)
        sw    t1, 0x102(x0)         # desalineado: no escribe (mem[0x100] sigue en 0x123)
        beq   x0, x0, start         # en EX durante la falla: no debe redirigir
        addi  t2, x0, 2             # más joven: no debe ejecutarse
        sw    t0, 0x104(x0)         # más joven: no debe escribir
        ebreak

#@ err == 0b0010
#@ x6 == 1
#@ x7 == 0
#@ mem[0x100] == 0x123
#@ mem[0x104] == 0
