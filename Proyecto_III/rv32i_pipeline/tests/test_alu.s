# =============================================================================
# test_alu.s - ALU (R e I), LUI, AUIPC, FENCE y forwarding
# Cada resultado se guarda en memoria justo después de calcularse, así el
# dato del store también pasa por el forwarding desde EX/MEM.
# Las líneas "#@" son los valores esperados, calculados a mano desde el ISA.
# =============================================================================
        li    x1, 0x0F0F            # x1 = 0x00000F0F
        li    x2, 0x00FF            # x2 = 0x000000FF

        and   x3, x1, x2
        sw    x3, 0x100(x0)         #@ mem[0x100] == 0x0000000F
        or    x3, x1, x2
        sw    x3, 0x104(x0)         #@ mem[0x104] == 0x00000FFF
        xor   x3, x1, x2
        sw    x3, 0x108(x0)         #@ mem[0x108] == 0x00000FF0
        add   x3, x1, x2
        sw    x3, 0x10C(x0)         #@ mem[0x10C] == 0x0000100E
        sub   x3, x2, x1            # 0xFF - 0xF0F = -3600
        sw    x3, 0x110(x0)         #@ mem[0x110] == 0xFFFFF1F0

        addi  x4, x0, -1            # x4 = 0xFFFFFFFF
        slt   x3, x4, x1            # -1 < 3855 (con signo)
        sw    x3, 0x114(x0)         #@ mem[0x114] == 1
        sltu  x3, x4, x1            # 0xFFFFFFFF < 0xF0F (sin signo): no
        sw    x3, 0x118(x0)         #@ mem[0x118] == 0
        slti  x3, x4, 0
        sw    x3, 0x11C(x0)         #@ mem[0x11C] == 1
        sltiu x3, x1, -1            # inmediato -1 = 0xFFFFFFFF sin signo
        sw    x3, 0x120(x0)         #@ mem[0x120] == 1

        addi  x5, x0, 4
        sll   x3, x1, x5
        sw    x3, 0x124(x0)         #@ mem[0x124] == 0x0000F0F0
        srl   x3, x4, x5
        sw    x3, 0x128(x0)         #@ mem[0x128] == 0x0FFFFFFF
        sra   x3, x4, x5
        sw    x3, 0x12C(x0)         #@ mem[0x12C] == 0xFFFFFFFF

        li    x6, 0x80000000
        srai  x3, x6, 31
        sw    x3, 0x130(x0)         #@ mem[0x130] == 0xFFFFFFFF
        srli  x3, x6, 31
        sw    x3, 0x134(x0)         #@ mem[0x134] == 0x00000001
        slli  x3, x5, 29            # 4 << 29
        sw    x3, 0x138(x0)         #@ mem[0x138] == 0x80000000
        sra   x3, x6, x5
        sw    x3, 0x13C(x0)         #@ mem[0x13C] == 0xF8000000
        addi  x7, x0, 36            # solo cuentan los 5 bits bajos: 36 -> 4
        sll   x3, x1, x7
        sw    x3, 0x140(x0)         #@ mem[0x140] == 0x0000F0F0

        xori  x3, x1, -1
        sw    x3, 0x144(x0)         #@ mem[0x144] == 0xFFFFF0F0
        ori   x3, x2, 0x700
        sw    x3, 0x148(x0)         #@ mem[0x148] == 0x000007FF
        andi  x3, x1, 0x7FF
        sw    x3, 0x14C(x0)         #@ mem[0x14C] == 0x0000070F
        addi  x3, x1, -2048
        sw    x3, 0x150(x0)         #@ mem[0x150] == 0x0000070F

        lui   x3, 0xABCDE
        sw    x3, 0x154(x0)         #@ mem[0x154] == 0xABCDE000
here:   auipc x3, 1
        sw    x3, 0x158(x0)         #@ mem[0x158] == here + 0x1000
        auipc x3, 0
        sw    x3, 0x15C(x0)         #@ mem[0x15C] == here + 8

# ---------------------------------------------------------------- forwarding
        addi  x8, x0, 1
        add   x8, x8, x8            # EX/MEM -> A y B
        add   x8, x8, x8
        add   x8, x8, x8
        sw    x8, 0x160(x0)         #@ mem[0x160] == 8

        addi  x9, x0, 3
        nop
        add   x9, x9, x9            # MEM/WB -> A y B
        sw    x9, 0x164(x0)         #@ mem[0x164] == 6

        addi  x10, x0, 7
        nop
        nop
        add   x10, x10, x10         # bypass WB->ID en el banco de registros
        sw    x10, 0x168(x0)        #@ mem[0x168] == 14

        addi  x11, x0, 10
        addi  x11, x0, 20           # EX/MEM y MEM/WB tienen x11: gana EX/MEM
        add   x12, x11, x0
        sw    x12, 0x16C(x0)        #@ mem[0x16C] == 20

        addi  x0, x0, 5             # escribir x0 no tiene efecto
        add   x13, x0, x0           # y x0 no se adelanta
        sw    x13, 0x170(x0)        #@ mem[0x170] == 0

        addi  x14, x0, 9
        sub   x15, x0, x14          # forwarding solo en el operando B
        sw    x15, 0x174(x0)        #@ mem[0x174] == 0xFFFFFFF7

        fence                       # NOP (Anexo A, decisión 4)
        ebreak                      # fin de programa

#@ err == 0b0001
#@ x8 == 8
#@ x12 == 20
#@ x13 == 0
