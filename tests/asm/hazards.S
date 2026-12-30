.include "check.inc"
    lui   $s0, 0x8001
    addiu $t0, $zero, 1
    addiu $t0, $t0, 1
    addu  $t1, $t0, $t0
    addiu $t2, $zero, 4
    check $t1, $t2
    sw    $t1, 0($s0)
    lw    $t3, 0($s0)
    sw    $t3, 4($s0)
    lw    $t4, 4($s0)
    bne   $t4, $t2, fail
    addiu $t0, $t0, 3
    lw    $t4, 0($s0)
    addu  $t5, $t4, $t0
    addiu $t6, $zero, 9
    check $t5, $t6
    addiu $t7, $zero, 9
    nop
    nop
    check $t7, $t5
    finish