.include "check.inc"
    lui   $s0, 0x8001
    ori   $t0, $zero, 32
    ori   $t1, $zero, 0
loop:
    addiu $t0, $t0, -1
    bne   $t0, $zero, loop
    addiu $t1, $t1, 1
    ori   $t2, $zero, 32
    check $t1, $t2
    lui   $t3, %hi(callee)
    addiu $t3, $t3, %lo(callee)
    jalr  $ra, $t3
    ori   $t1, $zero, 3
return_here:
    ori   $t2, $zero, 4
    check $t1, $t2
    beq   $t2, $t1, done
    ori   $t0, $zero, 9
    sw    $zero, 0($s0)
done:
    ori   $t2, $zero, 9
    check $t0, $t2
    finish
callee:
    lui   $t2, %hi(return_here)
    addiu $t2, $t2, %lo(return_here)
    check $ra, $t2
    jalr  $zero, $ra
    addiu $t1, $t1, 1