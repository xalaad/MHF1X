; For the armor search, here because its own room is full.
; (a0 = place, a1 = ID): puts a piece on
PutPiece:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    li      v0, WayPieces
    sll     v1, a0, 1
    addu    v0, v0, v1
    sh      a1, 0(v0)
    li      v0, SearchKinds
    addu    v0, v0, a0
    jal     UsePiece
    lbu     a0, 0(v0)
    li      v0, NewPoints
    lw      v0, 0(v0)
    lw      a0, 0x08(sp)
    li      v1, WayWorn
    sll     a0, a0, 2
    addu    v1, v1, a0
    sw      v0, 0(v1)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = place): v0 = 1 if a piece with NewPoints can be worn there: everything is still enough, and no part of
; the pieces would be enough alone. Only those parts can be new that it belongs to. Keeps a0 and a1.
Suits:
    li      t8, WayWorn
    li      t9, WayNeed
    sll     v0, a0, 2
    addu    a3, t8, v0
    lw      a2, 0(a3)
    li      v0, NewPoints
    lw      v0, 0(v0)
    sw      v0, 0(a3)
    move    t0, a0
@@enough:                           ; on its place, and with another chest on those with Torso Inc
    sll     v0, t0, 2
    addu    t1, t9, v0
    addu    t2, t8, v0
    lbu     v0, 3(t1)
    beqz    v0, @@next_enough
    lbu     v0, 3(t2)
    bnezl   v0, @@its_points
    move    t2, t8
@@its_points:
    li      t3, 3
@@skill:
    lb      v0, 0(t2)
    lb      v1, 0(t1)
    slt     v0, v0, v1
    bnez    v0, @@return
    li      v0, 0
    addiu   t1, t1, 1
    addiu   t3, t3, -1
    bnez    t3, @@skill
    addiu   t2, t2, 1
@@next_enough:
    bnez    a0, @@parts
    addiu   t0, t0, 1
    sltiu   v0, t0, ARMOR_KINDS
    bnez    v0, @@enough
    nop
@@parts:
    li      t0, ARMOR_KINDS - 1
    li      t7, 0                   ; the places in use, a bit each
@@used:
    sll     v0, t0, 2
    addu    v0, v0, t9
    lbu     v0, 3(v0)
    sll     t7, t7, 1
    or      t7, t7, v0
    bnez    t0, @@used
    addiu   t0, t0, -1
    li      t6, 30
@@part:
    srlv    v0, t6, a0
    andi    v0, v0, 1
    beqz    v0, @@next_part
    and     v0, t6, t7
    bne     v0, t6, @@next_part
    nop
    beq     t6, t7, @@next_part
    li      t0, 0
    li      t3, 0
    li      t4, 0
    li      t5, 0
@@place:
    srlv    v0, t6, t0
    andi    v0, v0, 1
    beqz    v0, @@next_place
    sll     v0, t0, 2
    addu    t2, t8, v0
    lbu     v0, 3(t2)
    beqz    v0, @@add
    andi    v0, t6, 1
    beqz    v0, @@next_place        ; without the chest Torso Inc gives nothing
    move    t2, t8
@@add:
    lb      v0, 0(t2)
    addu    t3, t3, v0
    lb      v0, 1(t2)
    addu    t4, t4, v0
    lb      v0, 2(t2)
    addu    t5, t5, v0
@@next_place:
    addiu   t0, t0, 1
    sltiu   v0, t0, ARMOR_KINDS
    bnez    v0, @@place
    nop
    li      t0, Search
    lw      v0, S_NEED(t0)
    slt     v0, t3, v0
    bnez    v0, @@next_part
    lw      v0, S_NEED+4(t0)
    slt     v0, t4, v0
    bnez    v0, @@next_part
    lw      v0, S_NEED+8(t0)
    slt     v0, t5, v0
    beqz    v0, @@return
    li      v0, 0
@@next_part:
    addiu   t6, t6, -1
    bnez    t6, @@part
    nop
    li      v0, 1
@@return:
    jr      ra
    sw      a2, 0(a3)

; (a0 = the frame of SearchSets): v0 = where the way in it belongs in the list, the lower the better. It takes
; the same pieces as ShowWay.
RankWay:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    sw      s4, 0x18(sp)
    sw      s5, 0x14(sp)
    sw      s6, 0x10(sp)
    move    s0, a0
    li      t0, 0
    li      t3, WayNeed
@@need:
    sll     v0, t0, 2
    addu    v1, s0, v0
    lw      t1, F_VALUES(v1)
    beqz    t1, @@set
    move    t2, t1
    lui     v0, 0x0100
    or      t1, t1, v0
    beqz    t0, @@set
    lw      v1, F_TORSO(v1)
    addu    t4, s0, t0
    lbu     t4, F_INDEX(t4)
    beql    t4, v1, @@set
    or      t2, t2, v0
@@set:
    sw      t1, 0(t3)
    sw      t2, 4*ARMOR_KINDS(t3)
    addiu   t0, t0, 1
    sltiu   v0, t0, ARMOR_KINDS
    bnez    v0, @@need
    addiu   t3, t3, 4

    li      s1, 0                   ; the place
    li      s5, 0                   ; defense
    li      s6, 0                   ; the rest of the order
@@place:
    sll     v0, s1, 2
    li      v1, WayNeed
    addu    v1, v1, v0
    lw      v1, 0(v1)
    beqz    v1, @@next_place
    addu    v0, v0, s0
    lw      s3, F_COUNTS(v0)
    li      v0, CLASS_MOST*C_SIZE
    mult    s1, v0
    mflo    v0
    li      s2, Classes
    addu    s2, s2, v0
    li      s4, 0                   ; the best class
@@class:
    beqz    s4, @@try
    lw      v0, 4(s2)
    lw      v1, 4(s4)
    sltu    v0, v0, v1
    beqz    v0, @@next_class
    nop
@@try:
    lw      v0, 0(s2)
    li      v1, NewPoints
    sw      v0, 0(v1)
    jal     Suits
    move    a0, s1
    bnezl   v0, @@next_class
    move    s4, s2
@@next_class:
    addiu   s3, s3, -1
    bnez    s3, @@class
    addiu   s2, s2, C_SIZE
    lw      v0, 0(s4)
    li      v1, WayWorn
    sll     t0, s1, 2
    addu    v1, v1, t0
    sw      v0, 0(v1)
    lw      v0, 4(s4)
    addiu   s6, s6, 1 << 10
    srl     v1, v0, 20
    sltu    t0, zero, v1
    sll     t0, t0, 7
    addu    s6, s6, t0
    srl     v1, v1, 1
    sll     v1, v1, 13
    addu    s6, s6, v1
    srl     v0, v0, 12
    andi    v0, v0, 0xFF
    li      v1, 255
    subu    v0, v1, v0
    addu    s5, s5, v0
@@next_place:
    addiu   s1, s1, 1
    sltiu   v0, s1, ARMOR_KINDS
    bnez    v0, @@place
    nop
    srl     v0, s5, 2
    sltiu   v1, v0, 128
    beqzl   v1, @@defense
    li      v0, 127
@@defense:
    li      v1, 127
    subu    v0, v1, v0
    or      v0, v0, s6
    lw      s6, 0x10(sp)
    lw      s5, 0x14(sp)
    lw      s4, 0x18(sp)
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30
