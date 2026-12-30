.include "check.inc"
    addiu $t0, $zero, 1
    sll   $t1, $t0, 31
    lui   $t2, 0x8000
    check $t1, $t2
    sll   $t1, $t1, 0
    check $t1, $t2
    addiu $t3, $zero, 31
    srlv  $t4, $t1, $t3
    check $t4, $t0
    addiu $t3, $zero, 63
    srlv  $t4, $t1, $t3
    check $t4, $t0
    addiu $t3, $zero, 32
    srlv  $t4, $t1, $t3
    check $t4, $t2
    addiu $t3, $zero, 33
    srlv  $t4, $t1, $t3
    lui   $t2, 0x4000
    check $t4, $t2
    finish