; Who is drawn in an online Gathering Hall. The game has room for our own hunter and three more,
; and gives it only to hunters of our own quest. But everybody's position is sent to the whole
; hall anyway, so before a quest starts the free places go to anyone who is there.
;
; In place of the game's function: a0 = network, a1 = addresses of the hunters drawn, 4 of 8 bytes,
; the first our own. Fills them, and returns a bit for each new one. The caller loads those, and
; unloads the places that are empty.
ShowHunters:
    lbu     v0, NETWORK_STATE(a0)
    addiu   v0, v0, -NETWORK_IN_HALL
    sltiu   v0, v0, 2               ; only in the hall, or also in a quest that waits
    bnez    v0, @@everybody
    nop
    j       ShowParty               ; ready to leave: the game's own rule
    nop
@@everybody:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    sw      s4, 0x18(sp)
    sw      s5, 0x14(sp)
    move    s0, a0
    move    s1, a1
    jal     FindMember
    li      s2, 0
    beqz    v0, @@return
    move    s5, v0                  ; our own entry

    ; Those who left the hall, or left for a quest without us
    li      s3, 3
    addiu   s4, s1, 8
@@check:
    lw      v0, 0(s4)
    lhu     v1, 4(s4)
    or      v0, v0, v1
    beqz    v0, @@checked
    move    a0, s0
    jal     FindMember
    move    a1, s4
    beqz    v0, @@remove
    nop
    lbu     v1, MEMBER_STATE(v0)
    li      a0, MEMBER_LEAVING
    bne     v1, a0, @@checked
    nop
    jal     SameParty
    move    a0, v0
    bnez    v0, @@checked
    nop
@@remove:
    sw      zero, 0(s4)
    sw      zero, 4(s4)
    li      a0, 4
    jal     CancelLoad              ; one who waits to be loaded would come and stay
    subu    a0, a0, s3
@@checked:
    addiu   s3, s3, -1
    bnez    s3, @@check
    addiu   s4, s4, 8

    ; New ones: first those of our quest, then anyone
    sw      zero, 0x10(sp)
@@pass:
    lb      s3, MEMBER_COUNT(s0)
    addiu   s4, s0, MEMBERS
@@member:
    blez    s3, @@passed
    addiu   s3, s3, -1
    lbu     v0, MEMBER_STATE(s4)
    addiu   v0, v0, -1
    sltiu   v0, v0, MEMBER_LEAVING - 1
    beqz    v0, @@next
    lw      v0, 0x10(sp)
    bnez    v0, @@candidate
    nop
    jal     SameParty
    move    a0, s4
    beqz    v0, @@next
    nop
@@candidate:
    li      a0, 0                   ; place
    li      a1, 0                   ; the first free one
    move    a2, s1
    lw      t0, 0(s4)
    lhu     t1, 4(s4)
@@place:
    lw      v0, 0(a2)
    lhu     v1, 4(a2)
    bne     v0, t0, @@other
    or      t2, v0, v1
    beq     v1, t1, @@next          ; already there, or our own
    nop
@@other:
    bnez    t2, @@taken
    nop
    bnez    a1, @@taken
    nop
    move    a1, a0
@@taken:
    addiu   a0, a0, 1
    slti    v0, a0, 4
    bnez    v0, @@place
    addiu   a2, a2, 8
    beqz    a1, @@full
    sll     v0, a1, 3
    addu    v0, v0, s1
    lw      v1, 4(s4)
    sw      t0, 0(v0)
    sw      v1, 4(v0)
    li      v0, 1
    sllv    v0, v0, a1
    b       @@next
    or      s2, s2, v0

    ; Our party comes first: somebody else makes room, and the place is given in the next frame.
@@full:
    lw      v0, 0x10(sp)
    bnez    v0, @@return
    li      s3, 3
    addiu   s4, s1, 8
@@guest:
    move    a0, s0
    jal     FindMember
    move    a1, s4
    beqz    v0, @@next_guest
    nop
    jal     SameParty
    move    a0, v0
    bnez    v0, @@next_guest
    nop
    sw      zero, 0(s4)
    b       @@return
    sw      zero, 4(s4)
@@next_guest:
    addiu   s3, s3, -1
    bnez    s3, @@guest
    addiu   s4, s4, 8
    b       @@return
    nop
@@next:
    b       @@member
    addiu   s4, s4, MEMBER_SIZE
@@passed:
    lw      v0, 0x10(sp)
    bnez    v0, @@return
    li      v0, 1
    b       @@pass
    sw      v0, 0x10(sp)
@@return:
    move    v0, s2
    lw      s5, 0x14(sp)
    lw      s4, 0x18(sp)
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; a0 = member, s5 = our own entry: v0 = 1 if both are in the same quest
SameParty:
    lw      v0, MEMBER_PARTY(a0)
    lw      v1, MEMBER_PARTY(s5)
    bne     v0, v1, @@no
    lhu     a1, MEMBER_PARTY + 4(a0)
    lhu     v1, MEMBER_PARTY + 4(s5)
    bne     a1, v1, @@no
    or      v0, v0, a1              ; all zero: no quest
    jr      ra
    sltu    v0, zero, v0
@@no:
    jr      ra
    li      v0, 0
