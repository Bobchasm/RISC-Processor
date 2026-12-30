.set noreorder
.set noat

.macro check actual, expected
    bne \actual, \expected, fail
    nop
.endm

.macro finish
    .word 0x4a000000
fail:
    .word 0xffffffff
.endm

.text
.globl _start
_start: