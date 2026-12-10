#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li    $t0, 0
    ori   $t1, $zero, 0xffff
    andi  $t2, $t1, 0x8000
    addiu $t3, $zero, -1
    addiu $t4, $zero, 1
    addu  $t5, $t3, $t4
    li    $t6, 0x7fffffff
    addiu $t7, $t6, 1
    li    $s0, 0x80000000
    srlv  $s1, $s0, $zero
    sll   $s2, $s0, 1
    sll   $zero, $t1, 8
    ori   $s3, $zero, 0xaaaa
    xor   $s4, $s3, $s3
    or    $s5, $zero, $s3
    andi  $s6, $s5, 0x00ff
    sll   $s7, $s6, 24
    li    $t8, 0xffffff00
    andi  $t9, $t8, 0xff00
    or    $v0, $s7, $t9
    addiu $v1, $v0, -1
    addu  $a0, $v1, $t4
    bne   $a0, $zero, nonzero
    nop
    li    $a1, 0x1234
nonzero:
    li    $a2, 0x5678
    xor   $a3, $a2, $t5
    HIT_GOOD_TRAP
