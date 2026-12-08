#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li    $t0, 0x00000001
    addiu $t1, $t0, 0x0001       # $t1 = 0x00000002
    addiu $t2, $zero, -1         # $t2 = 0xffffffff
    addiu $t3, $zero, 0x7fff     # $t3 = 0x00007fff
    addiu $t4, $t3, 0x7fff       # $t4 = 0x0000fffe
    addiu $t5, $t2, 0x8000       # $t5 = 0xffff7fff
    HIT_GOOD_TRAP
