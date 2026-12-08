#include "trap.h"
    .set noat
    .globl main
    .text
main:
    lui $s0, 0x8001
    li  $t0, 0x12
    sb  $t0, 0($s0)          # [0x80010000] = 0x12
    lb  $t1, 0($s0)          # $t1 = 0x00000012
    li  $t2, 0xff
    sb  $t2, 1($s0)          # [0x80010001] = 0xff
    lb  $t3, 1($s0)          # $t3 = 0xffffffff（符号扩展）
    li  $t4, 0x80
    sb  $t4, 2($s0)          # [0x80010002] = 0x80
    lb  $t5, 2($s0)          # $t5 = 0xffffff80
    HIT_GOOD_TRAP
