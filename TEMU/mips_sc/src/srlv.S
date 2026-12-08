#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li   $t0, 0x80000000
    li   $t1, 4
    srlv $t2, $t0, $t1       # $t2 = 0x08000000
    li   $t3, 36             # 移位量只取低 5 位 -> 4
    srlv $t4, $t0, $t3       # $t4 = 0x08000000
    li   $t5, 0xffffffff
    li   $t6, 31
    srlv $t7, $t5, $t6       # $t7 = 0x00000001
    HIT_GOOD_TRAP
