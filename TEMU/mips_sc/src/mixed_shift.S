#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li    $t0, 1
    sll   $t1, $t0, 0
    sll   $t2, $t0, 1
    sll   $t3, $t0, 8
    sll   $t4, $t0, 16
    sll   $t5, $t0, 31
    li    $t6, 0x80000000
    li    $t7, 4
    srlv  $s0, $t6, $t7
    li    $s1, 36
    srlv  $s2, $t6, $s1
    li    $s3, 31
    srlv  $s4, $t6, $s3
    li    $s5, 0xffffffff
    srlv  $s6, $s5, $s3
    li    $s7, 0x12345678
    sll   $t8, $s7, 4
    srlv  $t9, $t8, $t7
    xor   $v0, $t9, $s7
    ori   $v1, $v0, 0x00ff
    andi  $a0, $v1, 0x0f0f
    sll   $a1, $a0, 2
    srlv  $a2, $a1, $t7
    addu  $a3, $a2, $s0
    xor   $at, $a3, $t5
    HIT_GOOD_TRAP
