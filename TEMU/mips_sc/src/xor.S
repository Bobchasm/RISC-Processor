#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li  $t0, 0xffffffff
    li  $t1, 0x0f0f0f0f
    xor $t2, $t0, $t1       # $t2 = 0xf0f0f0f0
    xor $t3, $t0, $t0       # $t3 = 0x00000000
    xor $t4, $zero, $t1     # $t4 = 0x0f0f0f0f
    HIT_GOOD_TRAP
