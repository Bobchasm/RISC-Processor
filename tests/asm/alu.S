.include "check.inc"
    lui   $t0, 0x7fff
    ori   $t0, $t0, 0xffff
    addiu $t1, $zero, 1
    add   $t2, $t0, $t1
    lui   $t3, 0x8000
    check $t2, $t3
    addiu $t4, $zero, -1
    addu  $t5, $t2, $t4
    check $t5, $t0
    xor   $t5, $t5, $t4
    check $t5, $t3
    or    $t5, $t5, $t0
    check $t5, $t4
    andi  $t5, $t4, 0xffff
    ori   $t6, $zero, 0xffff
    check $t5, $t6
    and   $t5, $t0, $t3
    ori   $zero, $zero, 1
    check $t5, $zero
    finish