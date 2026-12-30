.include "check.inc"
    lui   $s0, 0xbfd0
    ori   $s0, $s0, 0x03f8
    lui   $s1, 0x8001
    lui   $s2, %hi(tx)
    addiu $s2, $s2, %lo(tx)
    lui   $s3, %hi(hex_digits)
    addiu $s3, $s3, %lo(hex_digits)

# UART protocol: R, eight input bytes, then eight sorted bytes and ':HH\n'.
round:
    jalr  $ra, $s2
    ori   $a0, $zero, 82
    ori   $s4, $zero, 0
    ori   $s5, $zero, 8
    ori   $s7, $zero, 0
rx_poll:
    lw    $t0, 4($s0)
    andi  $t0, $t0, 2
    beq   $t0, $zero, rx_poll
    nop
    lb    $t0, 0($s0)
    andi  $t0, $t0, 255
    addu  $t1, $s1, $s4
    sb    $t0, 0($t1)
    addu  $s7, $s7, $t0
    addiu $s4, $s4, 1
    bne   $s4, $s5, rx_poll
    sw    $s4, 8($s0)

    lw    $s6, 12($s0)
    andi  $s6, $s6, 1
    addiu $t7, $s5, -1
sort_pass:
    ori   $t0, $zero, 0
sort_pair:
    addu  $t1, $s1, $t0
    lb    $t2, 0($t1)
    lb    $t3, 1($t1)
    andi  $t2, $t2, 255
    andi  $t3, $t3, 255
    beq   $t2, $t3, next_pair
    addiu $t4, $zero, -1
    xor   $t4, $t2, $t4
    addiu $t4, $t4, 1
    addu  $t4, $t3, $t4
    ori   $t5, $zero, 31
    srlv  $t4, $t4, $t5
    xor   $t4, $t4, $s6
    beq   $t4, $zero, next_pair
    nop
    sb    $t3, 0($t1)
    sb    $t2, 1($t1)
next_pair:
    addiu $t0, $t0, 1
    bne   $t0, $t7, sort_pair
    nop
    addiu $t7, $t7, -1
    bne   $t7, $zero, sort_pass
    nop

    andi  $s7, $s7, 255
    ori   $t0, $s7, 256
    sw    $t0, 8($s0)
    ori   $s4, $zero, 0
send_sorted:
    addu  $t0, $s1, $s4
    jalr  $ra, $s2
    lb    $a0, 0($t0)
    addiu $s4, $s4, 1
    bne   $s4, $s5, send_sorted
    nop
    jalr  $ra, $s2
    ori   $a0, $zero, 58
    ori   $t1, $zero, 4
    srlv  $t0, $s7, $t1
    addu  $t0, $s3, $t0
    jalr  $ra, $s2
    lb    $a0, 0($t0)
    andi  $t0, $s7, 15
    addu  $t0, $s3, $t0
    jalr  $ra, $s2
    lb    $a0, 0($t0)
    jalr  $ra, $s2
    ori   $a0, $zero, 10
    beq   $zero, $zero, round
    nop

tx:
    lw    $t0, 4($s0)
    andi  $t0, $t0, 1
    beq   $t0, $zero, tx
    nop
    sb    $a0, 0($s0)
    jalr  $zero, $ra
    nop
hex_digits:
    .ascii "0123456789ABCDEF"