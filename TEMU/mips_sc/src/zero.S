#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li    $t0, 0x12345678
    ori   $zero, $zero, 0xffff     # 写 $zero 应无效
    lui   $zero, 0xbeef            # 写 $zero 应无效
    addiu $zero, $t0, 1            # 写 $zero 应无效
    andi  $zero, $t0, 0xff         # 写 $zero 应无效
    or    $t1, $zero, $zero        # $t1 应为 0
    xor   $t2, $zero, $zero        # $t2 应为 0
    HIT_GOOD_TRAP
