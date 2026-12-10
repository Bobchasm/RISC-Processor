#include "trap.h"
    .set noat
    .globl main
    .text
main:
    lui   $s0, 0x8001
    li    $t0, 1
    sw    $t0, 0($s0)
    li    $t0, 2
    sw    $t0, 4($s0)
    li    $t0, 3
    sw    $t0, 8($s0)
    li    $t0, 4
    sw    $t0, 12($s0)
    nop
    li    $s1, 0
    li    $s2, 0
    li    $s3, 4
sum_loop:
    sll   $t1, $s2, 2
    addu  $t2, $s0, $t1
    lw    $t3, 0($t2)
    nop
    addu  $s1, $s1, $t3
    addiu $s2, $s2, 1
    bne   $s2, $s3, sum_loop
    nop
    la    $s4, transform
    jalr  $ra, $s4
    nop
    sw    $v0, 16($s0)
    nop
    lw    $t8, 16($s0)
    nop
    li    $t9, 0x9999
    xor   $a0, $t8, $t9
    ori   $a1, $a0, 0x0101
    sw    $a1, 20($s0)
    nop
    lw    $a2, 20($s0)
    nop
    beq   $a2, $a1, equal
    nop
    li    $a3, 0xdead
equal:
    addiu $s5, $s2, -1
    sll   $s6, $s5, 2
    addu  $s7, $s0, $s6
    lb    $t0, 23($s0)
    nop
    HIT_GOOD_TRAP
transform:
    sll   $t4, $s1, 1
    addu  $t5, $t4, $s1
    xor   $t6, $t5, $s0
    ori   $t7, $t6, 0x1111
    addu  $v0, $t7, $zero
    jalr  $zero, $ra
    nop
