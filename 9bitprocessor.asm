# 9-bit Processor Simulator
# Author: Wesley Charlton

# This program simulates the behaviour of a 9-bit processor.
# It executes a small test program stored in
# "instruction memory" and prints the contents of R0-R3 afterwards.
#
# Instruction formatting I used (9 bits):
#   [ opcode (3) | dr (2) | lr (2) | rr (2) = 9 total bits ]
#
# Opcodes:
#   000 = AND  dr = lr & rr
#   001 = OR   dr = lr | rr
#   010 = ADD  dr = lr + rr
#   110 = SUB  dr = lr - rr
#   011 = JMP  PC = dr (lr, rr ignored)
#   100 = NOP
#   101 = NOP
#   111 = NOP
#
# 9-bit processor, so every register value needs masked to 9 bits
# (0x000 .. 0x1FF).
# I did this by AND(ing) immediate opperations with 0x1FF.
        
        .data
        
# Test: 6 instructions that use opcodes.
# Program is stored as 9-bit words, which should be as it'd look in
# instruction RAM starting at address 0x100.

#Calculated word addresses off given values in program description
test_program:
        .word   0x1A4           # OR   R2, R0, R1   -> R2 = R0 | R1
        .word   0x0E4           # AND  R1, R0, R2   -> R1 = R0 & R2
        .word   0x264           # ADD  R1, R0, R1   -> R1 = R0 + R1
        .word   0x16A           # SUB  R2, R2, R2   -> R2 = R2 - R2 (becomes 0)
        .word   0x1C0           # NOP  (opcode 111)
        .word   0x000           # AND  R0, R0, R0   -> R0 = R0 & R0 (no change)

# Learned how to write strings in mars/mips/assembly code! :)

msg_header: .asciiz "\n--- 9-bit processor finished ---\n"
msg_r0:     .asciiz "R0 = "
msg_r1:     .asciiz "R1 = "
msg_r2:     .asciiz "R2 = "
msg_r3:     .asciiz "R3 = "
newline:    .asciiz "\n"

        .text
        .globl main

# main: creates registers, run test program, print results.

main:
        # creates the four 9-bit registers
        # R0 = 5, R1 = 3, R2 = 0, R3 = 0.
        # Had to make small values so the arithmetic results fit into 9 bits.
        li      $s0, 5          # $s0 is R0
        li      $s1, 3          # $s1 is R1
        li      $s2, 0          # $s2 is R2
        li      $s3, 0          # $s3 is R3

        # PC and instruction-memory pointer
        li      $t0, 0          # $t0 = PC (indexed test_program, word offset)
        la      $t1, test_program # $t1 = base address of instruction memory

# fetch_decode_execute: one iteration per instruction.
# Loops until PC reaches the end of test_program (6 words).

fetch_loop:
        li      $t2, 6          # number of instructions in the program
        beq     $t0, $t2, done  # if PC == 6, stop

        # FETCH
        sll     $t3, $t0, 2     # word offset = PC * 4
        add     $t3, $t1, $t3   # address of instruction word
        lw      $t4, 0($t3)     # $t4 = 9-bit instruction

        # DECODE
        # opcode = bits [8:6]
        srl     $t5, $t4, 6     # $t5 = opcode
        andi    $t5, $t5, 0x7   # keep only 3 bits

        # dr = bits [5:4]
        srl     $t6, $t4, 4
        andi    $t6, $t6, 0x3   # $t6 = dr

        # lr = bits [3:2]
        srl     $t7, $t4, 2
        andi    $t7, $t7, 0x3   # $t7 = lr

        # rr = bits [1:0]
        andi    $t8, $t4, 0x3   # $t8 = rr

        # EXECUTE 
        # on opcode, used a compare chain because
        # there are only three distinct ALU opcodes plus JMP.
        # And because a (Youtube vid told me to...)
        li      $t9, 0          # opcode 000 = AND
        beq     $t5, $t9, do_and

        li      $t9, 1          # opcode 001 = OR
        beq     $t5, $t9, do_or

        li      $t9, 2          # opcode 010 = ADD
        beq     $t5, $t9, do_add

        li      $t9, 6          # opcode 110 = SUB
        beq     $t5, $t9, do_sub

        li      $t9, 3          # opcode 011 = JMP
        beq     $t5, $t9, do_jmp

        # opcodes 100, 101, 111 are NOPs
        j       next_instr

# ALU
# Each reads the source registers, computes, masks to
# 9 bits, writes result back.
# this was lowk ez because its just copy & pasted when i first found
# a solution

do_and:
        # AND: dr = lr & rr
        jal     read_lr         # $a0 = value of R[lr]
        move    $a1, $a0        # save first operand
        jal     read_rr         # $a0 = value of R[rr]
        and     $a0, $a1, $a0   # result = lr & rr
        andi    $a0, $a0, 0x1FF # mask to 9 bits
        move    $a1, $t6        # dr
        jal     write_dr        # write result to R[dr]
        j       next_instr

do_or:
        # OR: dr = lr | rr
        jal     read_lr
        move    $a1, $a0
        jal     read_rr
        or      $a0, $a1, $a0
        andi    $a0, $a0, 0x1FF
        move    $a1, $t6
        jal     write_dr
        j       next_instr

do_add:
        # ADD: dr = lr + rr
        jal     read_lr
        move    $a1, $a0
        jal     read_rr
        add     $a0, $a1, $a0
        andi    $a0, $a0, 0x1FF
        move    $a1, $t6
        jal     write_dr
        j       next_instr

do_sub:
        # SUB: dr = lr - rr
        jal     read_lr
        move    $a1, $a0
        jal     read_rr
        sub     $a0, $a1, $a0
        andi    $a0, $a0, 0x1FF
        move    $a1, $t6
        jal     write_dr
        j       next_instr

do_jmp:
        # JMP: PC = dr (the value of the destination register)
        # Used PC as a word index, so ima just use the register
        # value directly as the new PC. (IGNORE LR AND RR!!).
        move    $t0, $t6        # PC = dr
        j       fetch_loop      # skip the normal PC increment

# next_instr: iterate over PC and repeat.

next_instr:
        addi    $t0, $t0, 1     # PC = PC + 1
        j       fetch_loop


# done: print the final register values and exit.

done:
        li      $v0, 4
        la      $a0, msg_header
        syscall

        li      $v0, 4
        la      $a0, msg_r0
        syscall
        move    $a0, $s0
        li      $v0, 1
        syscall
        li      $v0, 4
        la      $a0, newline
        syscall

        li      $v0, 4
        la      $a0, msg_r1
        syscall
        move    $a0, $s1
        li      $v0, 1
        syscall
        li      $v0, 4
        la      $a0, newline
        syscall

        li      $v0, 4
        la      $a0, msg_r2
        syscall
        move    $a0, $s2
        li      $v0, 1
        syscall
        li      $v0, 4
        la      $a0, newline
        syscall

        li      $v0, 4
        la      $a0, msg_r3
        syscall
        move    $a0, $s3
        li      $v0, 1
        syscall
        li      $v0, 4
        la      $a0, newline
        syscall

        li      $v0, 10          # exit
        syscall

# extra stuff (to because computing-wise, would be a pain to include in main)

# These next lines of code just use
# $t6 (dr), $t7 (lr), $t8 (rr) set by decoder

#otherwise, if included in main, (and because its finals week)
# I didn't want to try to figure out jumping back and forth
# between different computing techniques, so it's easier
# to add the extra stuff at the bottom of the program

# These help return values in $a0 and take the destination in $a1


# read_lr: return R[lr] in $a0
read_lr:
        # $t7 = lr (0..3)
        beq     $t7, 0, rl_r0
        beq     $t7, 1, rl_r1
        beq     $t7, 2, rl_r2
        # lr == 3
        move    $a0, $s3
        jr      $ra
rl_r0:  move    $a0, $s0
        jr      $ra
rl_r1:  move    $a0, $s1
        jr      $ra
rl_r2:  move    $a0, $s2
        jr      $ra

# read_rr: return R[rr] in $a0
read_rr:
        # $t8 = rr (0..3)
        beq     $t8, 0, rr_r0
        beq     $t8, 1, rr_r1
        beq     $t8, 2, rr_r2
        # rr == 3
        move    $a0, $s3
        jr      $ra
rr_r0:  move    $a0, $s0
        jr      $ra
rr_r1:  move    $a0, $s1
        jr      $ra
rr_r2:  move    $a0, $s2
        jr      $ra

# write_dr: R[dr] = $a0, where dr is in $a1
write_dr:
        # $a1 = dr (0..3), $a0 = value
        beq     $a1, 0, wr_r0
        beq     $a1, 1, wr_r1
        beq     $a1, 2, wr_r2
        # dr == 3
        move    $s3, $a0
        jr      $ra
wr_r0:  move    $s0, $a0
        jr      $ra
wr_r1:  move    $s1, $a0
        jr      $ra
wr_r2:  move    $s2, $a0
        jr      $ra
