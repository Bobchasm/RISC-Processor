#include "trap.h"
    .set noat
    .globl main
    .text
main:
    li $t0, 0x0f0f0f0f
    li $t1, 0x00ff00ff
    or $t2, $t0, $t1        # $t2 = 0x0fff0fff
    or $t3, $zero, $t0      # $t3 = 0x0f0f0f0f
    HIT_GOOD_TRAP
