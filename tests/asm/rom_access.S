.include "check.inc"
    lui   $s0, 0x8001
    lui   $s1, %hi(constant)
    addiu $s1, $s1, %lo(constant)
    lui   $t0, 0x1234
    ori   $t0, $t0, 0xabcd
    ori   $t3, $zero, 8
loop:
    lw    $t1, 0($s1)
    beq   $t1, $t0, good
    addiu $t3, $t3, -1
    sw    $zero, 4($s0)
    beq   $zero, $zero, fail
    nop
good:
    sw    $t1, 0($s0)
    lw    $t2, 0($s0)
    check $t2, $t0
    bne   $t3, $zero, loop
    nop
    lb    $t2, 3($s1)
    ori   $t0, $zero, 0x12
    check $t2, $t0
    finish
constant:
    .word 0x1234abcd