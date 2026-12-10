#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li    $t0, 0
    li    $t1, 8
    li    $t2, 0
sum_loop:
    addiu $t0, $t0, 1
    addu  $t2, $t2, $t0
    bne   $t0, $t1, sum_loop
    nop
    li    $t3, 36
    beq   $t2, $t3, sum_ok
    nop
    li    $t4, 0xdead
sum_ok:
    li    $t4, 0x1111
    li    $t5, 0
    li    $t6, 3
count_loop:
    addiu $t5, $t5, 1
    bne   $t5, $t6, count_loop
    nop
    li    $s0, 0
    beq   $s0, $zero, skip_store
    nop
    li    $s1, 0x2222
skip_store:
    li    $s1, 0x3333
    la    $s2, func
    jalr  $ra, $s2
    nop
    li    $s3, 0x4444
    li    $s4, 0
    beq   $s4, $zero, finish
    nop
    li    $s5, 0x5555
finish:
    HIT_GOOD_TRAP
func:
    addiu $s6, $zero, 5
    addiu $s7, $s6, 5
    addu  $t7, $s6, $s7
    ori   $t8, $t7, 0x0101
    jalr  $zero, $ra
    nop
