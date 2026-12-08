#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li  $s0, 0
    li  $s1, 4
loop:
    addiu $s0, $s0, 1        # $s0 依次为 1 2 3 4
    bne $s0, $s1, loop       # 负偏移循环，跳 3 次
    nop
    li  $t0, 0x3333          # 循环结束才执行
    bne $s0, $s1, L1         # 相等 -> 不跳
    nop
    li  $t1, 0x4444          # $t1 = 0x4444
L1:
    HIT_GOOD_TRAP
