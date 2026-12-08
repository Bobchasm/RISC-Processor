#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li  $t0, 0x00000003
    li  $t1, 0x00000004
    add $t2, $t0, $t1        # $t2 = 0x00000007
    li  $t3, 0xffffffff
    li  $t4, 0x00000001
    add $t5, $t3, $t4        # $t5 = 0x00000000（回绕）
    HIT_GOOD_TRAP
