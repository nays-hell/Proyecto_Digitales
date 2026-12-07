# =============================================================================
# test_programs.s - Programas realistas: ordenamiento burbuja con signo de un
# arreglo de 8 palabras y Fibonacci(20). Mezcla loads, stores, branches,
# forwarding y riesgos load-use en lazos.
# =============================================================================
        li    t0, 0x400
        li    t1, 37
        sw    t1, 0(t0)
        li    t1, -5
        sw    t1, 4(t0)
        li    t1, 12
        sw    t1, 8(t0)
        sw    x0, 12(t0)
        li    t1, 99
        sw    t1, 16(t0)
        li    t1, -40
        sw    t1, 20(t0)
        li    t1, 7
        sw    t1, 24(t0)
        li    t1, 12
        sw    t1, 28(t0)

# --------------------------------------------- burbuja (orden ascendente)
        li    a0, 0x400
        li    a1, 8
outer:  addi  a1, a1, -1
        blez  a1, sorted
        mv    t0, a0
        mv    t2, a1
inner:  lw    t3, 0(t0)
        lw    t4, 4(t0)
        ble   t3, t4, noswap        # depende del load anterior: stall
        sw    t4, 0(t0)
        sw    t3, 4(t0)
noswap: addi  t0, t0, 4
        addi  t2, t2, -1
        bnez  t2, inner
        j     outer
sorted:

# --------------------------------------------------------- Fibonacci(20)
        li    t0, 0                 # F(0)
        li    t1, 1                 # F(1)
        li    t2, 20
fib:    add   t3, t0, t1
        mv    t0, t1
        mv    t1, t3
        addi  t2, t2, -1
        bnez  t2, fib
        sw    t0, 0x500(x0)         #@ mem[0x500] == 6765
        ebreak

#@ mem[0x400] == 0xFFFFFFD8
#@ mem[0x404] == 0xFFFFFFFB
#@ mem[0x408] == 0
#@ mem[0x40C] == 7
#@ mem[0x410] == 12
#@ mem[0x414] == 12
#@ mem[0x418] == 37
#@ mem[0x41C] == 99
#@ err == 0b0001
