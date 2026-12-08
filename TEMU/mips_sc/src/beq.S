#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li  $t0, 5
    li  $t1, 5
    beq $t0, $t1, L1         # 相等 -> 跳到 L1
    nop
    li  $t2, 0x9999          # 不应执行
L1:
    li  $t3, 0x1111          # $t3 = 0x1111
    li  $t4, 6
    beq $t0, $t4, L2         # 不等 -> 顺序执行
    nop
    li  $t5, 0x2222          # $t5 = 0x2222
L2:
    HIT_GOOD_TRAP
