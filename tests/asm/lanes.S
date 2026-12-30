.include "check.inc"
    lui   $s0, 0x8001
    lui   $t0, 0x80ff
    ori   $t0, $t0, 0x7e01
    sw    $t0, 0($s0)
    lb    $t1, 0($s0)
    ori   $t2, $zero, 1
    check $t1, $t2
    lb    $t1, 1($s0)
    ori   $t2, $zero, 0x7e
    check $t1, $t2
    lb    $t1, 2($s0)
    addiu $t2, $zero, -1
    check $t1, $t2
    lb    $t1, 3($s0)
    addiu $t2, $zero, -128
    check $t1, $t2
    sb    $t2, 1($s0)
    lw    $t1, 0($s0)
    lui   $t3, 0x80ff
    ori   $t3, $t3, 0x8001
    check $t1, $t3
    finish