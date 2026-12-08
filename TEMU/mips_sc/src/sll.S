#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li  $t0, 0x00000001
    sll $t1, $t0, 4          # $t1 = 0x00000010
    sll $t2, $t0, 31         # $t2 = 0x80000000
    li  $t3, 0xffffffff
    sll $t4, $t3, 8          # $t4 = 0xffffff00
    sll $zero, $t3, 8        # 写 $zero 应无效
    nop                      # sll $zero, $zero, 0
    or  $t5, $zero, $zero    # $t5 = 0
    HIT_GOOD_TRAP
