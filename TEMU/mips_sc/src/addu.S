#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li   $t0, 0x7fffffff
    li   $t1, 0x00000001
    addu $t2, $t0, $t1       # $t2 = 0x80000000（不触发例外）
    li   $t3, 0xffffffff
    li   $t4, 0x00000002
    addu $t5, $t3, $t4       # $t5 = 0x00000001
    HIT_GOOD_TRAP
