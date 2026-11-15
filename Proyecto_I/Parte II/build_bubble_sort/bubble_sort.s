	.file	"bubble_sort.cpp"
	.option pic
	.attribute arch, "rv32i2p1"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.globl	_Z10bubbleSortPii
	.type	_Z10bubbleSortPii, @function
_Z10bubbleSortPii:
.LFB1:
	.cfi_startproc
	li	a5,1
	ble	a1,a5,.L1
	addi	a2,a0,-4
	slli	a5,a1,2
	add	a2,a2,a5
	addi	t1,a1,-1
	li	a7,0
	li	a6,1
	j	.L5
.L3:
	addi	a5,a5,4
	beq	a5,a2,.L8
.L4:
	lw	a4,0(a5)
	lw	a3,4(a5)
	ble	a4,a3,.L3
	sw	a3,0(a5)
	sw	a4,4(a5)
	mv	a1,a6
	j	.L3
.L8:
	beq	a1,zero,.L1
	addi	a7,a7,1
	beq	a7,t1,.L1
	addi	a2,a2,-4
	beq	a7,t1,.L1
.L5:
	mv	a5,a0
	li	a1,0
	j	.L4
.L1:
	ret
	.cfi_endproc
.LFE1:
	.size	_Z10bubbleSortPii, .-_Z10bubbleSortPii
	.align	2
	.globl	main
	.type	main, @function
main:
.LFB2:
	.cfi_startproc
	addi	sp,sp,-16
	.cfi_def_cfa_offset 16
	sw	ra,12(sp)
	.cfi_offset 1, -4
	li	a1,5
	lla	a0,.LANCHOR0
	call	_Z10bubbleSortPii
	li	a0,0
	lw	ra,12(sp)
	.cfi_restore 1
	addi	sp,sp,16
	.cfi_def_cfa_offset 0
	jr	ra
	.cfi_endproc
.LFE2:
	.size	main, .-main
	.align	2
	.globl	_start
	.type	_start, @function
_start:
.LFB3:
	.cfi_startproc
	addi	sp,sp,-16
	.cfi_def_cfa_offset 16
	sw	ra,12(sp)
	.cfi_offset 1, -4
	call	main
.L12:
	j	.L12
	.cfi_endproc
.LFE3:
	.size	_start, .-_start
	.globl	arreglo
	.data
	.align	2
	.set	.LANCHOR0,. + 0
	.type	arreglo, @object
	.size	arreglo, 20
arreglo:
	.word	29
	.word	-4
	.word	17
	.word	3
	.word	8
	.ident	"GCC: (Ubuntu 15.2.0-16ubuntu1) 15.2.0"
	.section	.note.GNU-stack,"",@progbits
