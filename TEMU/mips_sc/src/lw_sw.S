#include "trap.h"
    .set noat
    .globl main
    .text
main:
    lui $s0, 0x8001
    li  $t0, 0xdeadbeef
    sw  $t0, 0($s0)          # [0x80010000] = 0xdeadbeef（小端）
    lw  $t1, 0($s0)          # $t1 = 0xdeadbeef
    li  $t2, 0x00001000
    sw  $t2, 4($s0)
    lw  $t3, 4($s0)          # $t3 = 0x00001000
    lw  $t4, 0($s0)          # $t4 = 0xdeadbeef
    HIT_GOOD_TRAP
