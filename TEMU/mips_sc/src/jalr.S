#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li   $t0, 0xaaaa
    la   $t1, func
    jalr $ra, $t1            # 调用 func，$ra = 返回地址
    nop
    li   $t2, 0xbbbb         # 返回后执行
    HIT_GOOD_TRAP
func:
    li   $t3, 0xcccc
    jalr $zero, $ra          # 用 jalr rd=$zero 返回
    nop
