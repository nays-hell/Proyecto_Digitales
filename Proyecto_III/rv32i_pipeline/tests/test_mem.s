# =============================================================================
# test_mem.s - Loads y stores de todos los tamaños, extensión de signo/cero,
# riesgos load-use (rs1, rs2 y dato de store) y store seguido de load.
# =============================================================================
        li    t0, 0x12345678
        sw    t0, 0x200(x0)
        lw    t1, 0x200(x0)
        addi  t2, t1, 1             # load-use: stall de 1 ciclo
        sw    t2, 0x204(x0)         #@ mem[0x204] == 0x12345679
        lb    t3, 0x200(x0)         # byte 0 = 0x78
        sw    t3, 0x208(x0)         #@ mem[0x208] == 0x00000078
        lb    t3, 0x203(x0)         # byte 3 = 0x12
        sw    t3, 0x20C(x0)         #@ mem[0x20C] == 0x00000012

        li    t0, 0x80FF7F81
        sw    t0, 0x210(x0)
        lb    a0, 0x210(x0)         # 0x81 con signo
        sw    a0, 0x220(x0)         #@ mem[0x220] == 0xFFFFFF81
        lbu   a0, 0x210(x0)
        sw    a0, 0x224(x0)         #@ mem[0x224] == 0x00000081
        lb    a0, 0x211(x0)
        sw    a0, 0x228(x0)         #@ mem[0x228] == 0x0000007F
        lb    a0, 0x212(x0)
        sw    a0, 0x22C(x0)         #@ mem[0x22C] == 0xFFFFFFFF
        lb    a0, 0x213(x0)
        sw    a0, 0x230(x0)         #@ mem[0x230] == 0xFFFFFF80
        lh    a0, 0x210(x0)         # 0x7F81
        sw    a0, 0x234(x0)         #@ mem[0x234] == 0x00007F81
        lh    a0, 0x212(x0)         # 0x80FF con signo
        sw    a0, 0x238(x0)         #@ mem[0x238] == 0xFFFF80FF
        lhu   a0, 0x212(x0)
        sw    a0, 0x23C(x0)         #@ mem[0x23C] == 0x000080FF

# ----------------------------------------------------- stores parciales
        li    s0, 0xAABBCCDD
        sb    s0, 0x240(x0)
        sb    s0, 0x243(x0)         #@ mem[0x240] == 0xDD0000DD
        sh    s0, 0x244(x0)
        sh    s0, 0x246(x0)         #@ mem[0x244] == 0xCCDDCCDD
        sb    s0, 0x249(x0)         #@ mem[0x248] == 0x0000DD00
        li    s1, 0x11223344
        sw    s1, 0x24C(x0)
        sb    s0, 0x24E(x0)         # 0x11DD3344
        sh    s0, 0x24C(x0)         # pisa los 2 bytes bajos #@ mem[0x24C] == 0x11DDCCDD
        lw    a1, 0x24C(x0)
        sw    a1, 0x250(x0)         #@ mem[0x250] == 0x11DDCCDD

# ------------------------------------------- base + desplazamiento negativo
        li    s2, 0x300
        sw    s2, -4(s2)            #@ mem[0x2FC] == 0x300
        lw    s3, -4(s2)
        sw    s3, 4(s3)             #@ mem[0x304] == 0x300

# --------------------------------- load-use en el dato y en la dirección
        li    s4, 0xCAFE
        sw    s4, 0x260(x0)
        li    s5, 0x260
        sw    s5, 0x258(x0)
        lw    s6, 0x258(x0)         # s6 = 0x260 (puntero)
        lw    s7, 0(s6)             # load-use en rs1
        sw    s7, 0x264(x0)         #@ mem[0x264] == 0xCAFE
        lw    s8, 0x264(x0)
        sw    s8, 0x268(x0)         #@ mem[0x268] == 0xCAFE

# ------------------------------------- store seguido de load misma dirección
        li    s9, 0x5555AAAA
        sw    s9, 0x270(x0)
        lw    s10, 0x270(x0)
        add   s11, s10, s10         # 0xAAAB5554
        sw    s11, 0x274(x0)        #@ mem[0x274] == 0xAAAB5554

# ------------------------------------------------ última palabra de memoria
        li    t4, 0xFFC
        sw    s9, 0(t4)             #@ mem[0xFFC] == 0x5555AAAA
        lb    t5, 3(t4)
        sw    t5, 0x278(x0)         #@ mem[0x278] == 0x00000055

# -------------------------------------- load a x0: sin escritura ni stall
        lw    x0, 0x200(x0)
        add   t6, x0, x0
        sw    t6, 0x27C(x0)         #@ mem[0x27C] == 0

        ebreak

#@ err == 0b0001
#@ x7 == 0x12345679
