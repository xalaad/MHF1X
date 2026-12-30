; Floating numbers per hit: raw damage, elemental damage, status buildup.

; Floating numbers
; (a0 = hunter)
DrawPops:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s3, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    li      s2, PopList
    addiu   s3, s2, POPS*POP_SIZE

    ; Numbers don't follow the hunter to another area.
    lbu     v0, UNIT_AREA(a0)
    li      v1, PopArea
    lbu     t0, 0(v1)
    beq     t0, v0, @@next
    sb      v0, 0(v1)
    move    t0, s2
@@clear:
    sb      zero, POP_LIVE(t0)
    addiu   t0, t0, POP_SIZE
    bne     t0, s3, @@clear
    nop
@@next:
    lbu     v0, POP_LIVE(s2)
    beqz    v0, @@skip
    lbu     v0, POP_AGE(s2)
    addiu   s4, v0, 1
    slti    v0, s4, POP_LIFE
    bnez    v0, @@alive
    sb      s4, POP_AGE(s2)
    b       @@skip
    sb      zero, POP_LIVE(s2)
@@alive:
    ; Leave the game room in the text queue.
    lb      v0, FONT_LAYER(s1)
    addu    v0, v0, s1
    lbu     v0, FONT_COUNTS(v0)
    sltiu   v0, v0, 110
    beqz    v0, @@skip
    nop

    li      a2, ProjectIn
    lw      v0, POP_X(s2)
    sw      v0, 0(a2)
    lw      v0, POP_X+4(s2)
    sw      v0, 4(a2)
    lw      v0, POP_X+8(s2)
    sw      v0, 8(a2)
    lui     v0, 0x3F80
    sw      v0, 12(a2)
    lui     v0, hi(CAMERA_PTR)
    lw      a0, lo(CAMERA_PTR)(v0)
    beqz    a0, @@skip
    nop
    jal     Project
    addiu   a1, a2, 0x10

    ; Behind the camera or off the screen: not shown
    li      t0, ProjectOut
    lwc1    f0, 8(t0)
    trunc.w.s f0, f0
    mfc1    v0, f0
    blez    v0, @@skip
    srl     v0, v0, 16
    bnez    v0, @@skip
    lwc1    f0, 0(t0)
    trunc.w.s f0, f0
    mfc1    t5, f0
    lwc1    f0, 4(t0)
    trunc.w.s f0, f0
    mfc1    t6, f0
    sltiu   v0, t5, 480
    beqz    v0, @@skip
    addiu   v0, t6, 20
    sltiu   v0, v0, 292
    beqz    v0, @@skip
    nop

    ; It starts big, settles, rises, and shrinks away at the end.
    lbu     s5, POP_WIDTH(s2)
    slti    v0, s4, 4
    beqz    v0, @@settled
    li      v0, 4
    subu    v0, v0, s4
    sll     v0, v0, 1
    addu    s5, s5, v0
@@settled:
    addiu   v0, s4, -(POP_LIFE - 5)
    blez    v0, @@sized
    nop
    subu    s5, s5, v0
@@sized:
    slti    v0, s4, 12
    bnez    v0, @@risen
    move    v1, s4
    addiu   v1, s4, -12
    sra     v1, v1, 1
    addiu   v1, v1, 12
@@risen:
    subu    t6, t6, v1
    lb      v0, POP_DY(s2)
    addu    t6, t6, v0
    lb      v0, POP_DX(s2)
    addu    t5, t5, v0

    move    a0, s5
    jal     SetTextSize
    addiu   a1, s5, 2
    jal     CountDigits
    lh      a0, POP_VALUE(s2)
    mult    v0, s5                  ; a character is half its width setting
    mflo    v0
    sra     v0, v0, 2
    subu    a1, t5, v0              ; centred
    bgez    a1, @@left_ok
    nop
    li      a1, 0
@@left_ok:
    slti    v0, t6, 2
    beqz    v0, @@top_ok
    move    a2, t6
    li      a2, 2
@@top_ok:
    lw      a3, POP_FORMAT(s2)
    lh      t0, POP_VALUE(s2)
    jal     DrawShadowed
    lbu     t4, POP_COLOUR(s2)
@@skip:
    addiu   s2, s2, POP_SIZE
    bne     s2, s3, @@next
    nop
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s3, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = value, a1 = colour, a2 = width, a3 = format), s2 = hit position,
; s7 = y offset, moved down for the next number. The oldest number makes way.
; Changes only v0, v1, t8, t9.
AddPop:
    ; Damage and status buildup can be switched off on their own.
    li      v0, SettingValues
    li      v1, FormatNumber
    beq     a3, v1, @@kind_set
    lbu     v1, OPT_DAMAGE(v0)
    lbu     v1, OPT_BUILDUP(v0)
@@kind_set:
    bnez    v1, @@shown
    nop
    jr      ra
    nop
@@shown:
    li      v1, PopNext
    lw      v0, 0(v1)
    addiu   t8, v0, 1
    andi    t8, t8, POPS-1
    sw      t8, 0(v1)
    sll     v0, v0, 5
    li      v1, PopList
    addu    v0, v0, v1
    lw      t8, 0(s2)
    sw      t8, POP_X(v0)
    lw      t8, 4(s2)
    sw      t8, POP_X+4(v0)
    lw      t8, 8(s2)
    sw      t8, POP_X+8(v0)
    sh      a0, POP_VALUE(v0)
    sb      zero, POP_AGE(v0)
    sb      a1, POP_COLOUR(v0)
    sb      a2, POP_WIDTH(v0)
    sw      a3, POP_FORMAT(v0)
    sb      s7, POP_DY(v0)
    ; Hits in a row fan out sideways.
    li      v1, HitCount
    lw      t8, 0(v1)
    andi    t8, t8, 3
    li      t9, Fan
    addu    t8, t8, t9
    lb      t8, 0(t8)
    sb      t8, POP_DX(v0)
    li      t8, 1
    sb      t8, POP_LIVE(v0)
    jr      ra
    addiu   s7, s7, 11

; Runs at the end of the game's hit calculation, where:
;   s0 = damage (raw + element), f23 = element damage, s2 = hit position,
;   s3 = target, s4 = attacker or 0, s5 = attack, s6 = the hurtbox struck
HitHook:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s7, 0x20(sp)
    jal     AddStatusBuild
    nop

    lbu     v0, UNIT_TYPE(s3)
    beqz    v0, @@return
    lbu     v0, UNIT_ID(s3)
    beqz    v0, @@return
    sltiu   v0, v0, MAX_ID+1
    beqz    v0, @@return
    lh      v0, UNIT_HP(s3)
    blez    v0, @@return            ; already dead
    nop
    beqz    s4, @@ours
    nop
    lbu     v0, UNIT_TYPE(s4)
    bnez    v0, @@return            ; a monster's attack
    nop
@@ours:
    li      v1, HitCount
    lw      v0, 0(v1)
    addiu   v0, v0, 1
    sw      v0, 0(v1)
    li      s7, 0
    blez    s0, @@status
    nop

    move    t6, s0

    ; What the HP will lose: the game multiplies by this and takes at least 1.
    lwc1    f1, UNIT_DAMAGE_MUL(s3)
    mtc1    s0, f0
    cvt.s.w f0, f0
    mul.s   f0, f0, f1
    trunc.w.s f0, f0
    mfc1    s0, f0
    bgtz    s0, @@at_least_1
    nop
    li      s0, 1
@@at_least_1:
    trunc.w.s f0, f23
    cvt.s.w f0, f0
    mul.s   f0, f0, f1
    trunc.w.s f0, f0
    mfc1    s1, f0                  ; element's share
    subu    s0, s0, s1              ; raw's share

    ; Not more than the HP the monster has left after the frame's earlier hits
    addiu   t0, s3, UNIT_PART_HITS
    li      t1, 8
    subu    t2, zero, t6            ; the game has already added this one
@@pending:
    lh      v0, 0(t0)
    addu    t2, t2, v0
    addiu   t1, t1, -1
    bnez    t1, @@pending
    addiu   t0, t0, 2
    mtc1    t2, f0
    cvt.s.w f0, f0
    mul.s   f0, f0, f1
    trunc.w.s f0, f0
    mfc1    t2, f0
    lh      v0, UNIT_HP(s3)
    subu    t2, v0, t2
    bgtz    t2, @@alive
    nop
    li      t2, 0
@@alive:
    slt     v0, t2, s0
    beqz    v0, @@raw_capped
    nop
    move    s0, t2
@@raw_capped:
    subu    t2, t2, s0
    slt     v0, t2, s1
    beqz    v0, @@capped
    nop
    move    s1, t2
@@capped:
    blez    s0, @@element
    nop

    ; Raw damage: the colour tells how good the hitzone is.
    jal     GetHitzone
    nop
    li      a1, C_POOR
    li      a2, 11
    sltiu   v1, v0, ZONE_FAIR
    bnez    v1, @@raw
    sltiu   v1, v0, ZONE_GOOD
    li      a1, C_WHITE
    li      a2, 12
    bnez    v1, @@raw
    sltiu   v1, v0, ZONE_WEAK
    li      a1, C_GOOD
    li      a2, 14
    bnez    v1, @@raw
    nop
    li      a1, C_WEAK
    li      a2, 16
@@raw:
    li      a3, FormatNumber
    jal     AddPop
    move    a0, s0

@@element:
    blez    s1, @@status
    lbu     v0, ATK_ELEMENT(s5)
    li      a1, C_FIRE
    andi    v1, v0, 0x10
    bnez    v1, @@element_add
    andi    v1, v0, 0x20
    li      a1, C_WATER
    bnez    v1, @@element_add
    andi    v1, v0, 0x40
    li      a1, C_THUNDER
    bnez    v1, @@element_add
    nop
    li      a1, C_DRAGON
@@element_add:
    li      a2, 11
    li      a3, FormatNumber
    jal     AddPop
    move    a0, s1

@@status:
    li      s0, Statuses
@@status_next:
    lbu     v0, ATK_ELEMENT(s5)
    lbu     v1, ST_FLAG(s0)
    and     v0, v0, v1
    beqz    v0, @@status_skip
    lhu     v0, ST_LIMIT(s0)
    addu    v0, v0, s3
    lh      v0, 0(v0)
    blez    v0, @@status_skip       ; immune
    lbu     v0, UNIT_STATUS_ON(s3)
    lbu     v1, ST_ON(s0)
    and     v0, v0, v1
    bnez    v0, @@status_skip       ; already in effect
    lbu     a0, ATK_ELEMENT_VAL(s5)
    beqz    a0, @@status_skip
    lbu     a1, ST_COLOUR(s0)
    li      a2, 11
    li      a3, FormatPlus
    jal     AddPop
    nop
@@status_skip:
    addiu   s0, s0, ST_SIZE
    li      v0, StatusesEnd
    bne     s0, v0, @@status_next
    nop
@@return:
    lw      s7, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; v0 = the hitzone value the raw damage met, chosen as the game does.
; Attacks without one (bombs) give ZONE_FAIR, which shows white.
GetHitzone:
    lbu     v0, UNIT_ID(s3)
    li      v1, 400
    mult    v0, v1
    mflo    v0
    li      v1, MONSTER_HITZONE
    addu    v0, v0, v1
    lw      v0, 0(v0)
    lb      v1, UNIT_ZONE_SET(s3)
    sll     v1, v1, 2
    addu    v0, v0, v1
    lw      v0, 0(v0)
    lh      v1, 4(s6)
    sll     v1, v1, 3
    addu    t0, v0, v1
    lhu     t1, ATK_FLAGS(s5)
    andi    v1, t1, ATK_IS_MELEE
    beqz    v1, @@not_melee
    andi    v1, t1, ATK_IS_SHOT
    beqz    s4, @@none
    lbu     t2, 1(t0)
    lbu     t3, 2(t0)
    lbu     v0, HUNTER_CUT(s4)
    mult    v0, t2
    mflo    t4
    lbu     v0, HUNTER_IMPACT(s4)
    mult    v0, t3
    mflo    t5
    slt     v1, t4, t5
    beqz    v1, @@return
    move    v0, t2
@@return_impact:
    move    v0, t3
@@return:
    jr      ra
    nop
@@not_melee:
    beqz    v1, @@none
    nop
    jr      ra
    lbu     v0, 3(t0)
@@none:
    jr      ra
    li      v0, ZONE_FAIR
