#include "trap.h"
    .set noat
    .globl main
    .text
main:
    lui   $s0, 0x8001
    li    $t0, 0x11223344
    sw    $t0, 0($s0)
    nop
    lw    $t1, 0($s0)
    nop
    li    $t2, 0x55667788
    sw    $t2, 4($s0)
    nop
    lw    $t3, 4($s0)
    nop
    addu  $t4, $t1, $t3
    sw    $t4, 8($s0)
    nop
    lw    $t5, 8($s0)
    nop
    li    $t6, 0x00000080
    sb    $t6, 12($s0)
    nop
    lb    $t7, 12($s0)
    nop
    li    $s1, 0x0000007f
    sb    $s1, 13($s0)
    nop
    lb    $s2, 13($s0)
    nop
    li    $s3, 0xffffff80
    sb    $s3, 14($s0)
    nop
    lb    $s4, 14($s0)
    nop
    li    $s5, 0x01020304
    sw    $s5, 16($s0)
    nop
    lb    $s6, 19($s0)
    nop
    lb    $s7, 16($s0)
    nop
    addu  $t8, $s6, $s7
    sw    $t8, 20($s0)
    nop
    lw    $t9, 20($s0)
    nop
    xor   $v0, $t9, $t5
    ori   $v1, $v0, 0x00ff
    sb    $v1, 24($s0)
    nop
    lb    $a0, 24($s0)
    nop
    HIT_GOOD_TRAP
