#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li    $t0, 0x12345678
    li    $t1, 0x0f0f0f0f
    or    $t2, $t0, $t1
    xor   $t3, $t0, $t1
    ori   $t4, $zero, 0x00ff
    andi  $t5, $t0, 0xff00
    sll   $t6, $t4, 8
    addu  $t7, $t2, $t3
    addiu $s0, $t7, -1
    lui   $s1, 0xabcd
    ori   $s1, $s1, 0xef01
    xor   $s2, $s1, $t2
    or    $s3, $s2, $t6
    addiu $s4, $s3, 0x7fff
    addu  $s5, $s4, $s0
    andi  $s6, $s5, 0x0f0f
    ori   $s7, $s6, 0xf0f0
    sll   $t8, $s7, 1
    srlv  $t9, $t8, $t1
    xor   $v0, $t9, $s1
    addu  $v1, $v0, $t2
    ori   $a0, $v1, 0x8000
    andi  $a1, $a0, 0x7fff
    addiu $a2, $a1, 0x1000
    addu  $a3, $a2, $t5
    xor   $at, $a3, $t4
    sll   $k0, $at, 4
    ori   $k1, $k0, 0x00aa
    addiu $gp, $k1, 1
    HIT_GOOD_TRAP
