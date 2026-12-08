#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li   $t0, 0xffffffff
    andi $t1, $t0, 0x8000        # $t1 = 0x00008000（零扩展；若符号扩展则是 0xffff8000）
    li   $t2, 0x12345678
    andi $t3, $t2, 0x00ff        # $t3 = 0x00000078
    andi $t4, $t2, 0xff00        # $t4 = 0x00005600
    andi $t5, $t2, 0x0f0f        # $t5 = 0x00000608
    HIT_GOOD_TRAP
