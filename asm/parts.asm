; Breakable parts: a strip to the right of the HP bar with an icon per part and
; the damage it still takes to break it. Broken parts keep a dark icon only. A part goes
; dark when the game has really broken it; see BY_... in records.asm.

; (a0 = monster, a1 = the monster's y in the panel)
DrawParts:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s3, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    sw      s6, 0x18(sp)
    sw      s7, 0x14(sp)
    move    s2, a0
    addiu   s3, a1, PARTS_DY
    li      s5, PARTS_X
    lbu     v0, UNIT_ID(s2)
    sll     v0, v0, 2
    li      v1, BASE_IDS
    addu    v0, v0, v1
    lw      v0, 0(v0)
    lbu     s6, 0(v0)
    lbu     v0, UNIT_ID(s2)
    li      v1, ID_FATALIS_2        ; has rules of its own
    bne     v0, v1, @@base_set
    nop
    move    s6, v0
@@base_set:
    li      s4, PartRules
@@rule:
    lbu     v0, PR_MONSTER(s4)
    beqz    v0, @@tail              ; end of the list
    nop
    bne     v0, s6, @@next
    lbu     a1, PR_PART(s4)
    sll     t0, a1, 3
    addu    t0, t0, s2
    lbu     v0, PART_ACTIVE(t0)
    beqz    v0, @@next
    lbu     t1, PART_COUNT(t0)

    ; Find the first break that has not happened yet.
    addiu   t2, s4, PR_BREAKS
    li      t3, PR_MAX_BREAKS
@@stage:
    lbu     v0, 0(t2)
    beqz    v0, @@draw              ; no more: broken
    li      a2, -1
    sltu    v1, t1, v0
    bnez    v1, @@count
    lbu     t4, 1(t2)
    beqz    t4, @@stage_done        ; BY_COUNT
    andi    v1, t4, BY_CREST
    bnez    v1, @@crest
    andi    v1, t4, BY_HORNS
    bnez    v1, @@horns
    andi    v1, t4, 0x20
    beqz    v1, @@quest
    sltu    v1, v0, t1
    bnez    v1, @@stage_done        ; BY_QUEST_ONCE, and the count has moved on
@@quest:
    andi    t4, t4, 0x1F
    addiu   t4, t4, -1
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    beqz    v0, @@stage_done
    nop
    lw      v0, QUEST_BREAKS(v0)
    srlv    v0, v0, t4
    andi    v0, v0, 1
    bnez    v0, @@stage_done
    nop
    b       @@waiting
    nop
@@crest:
    lbu     v0, UNIT_HAS_CREST(s2)
    beqz    v0, @@stage_done
    nop
    b       @@waiting
    nop
@@horns:
    andi    t4, t4, 0x3F
    lbu     v0, UNIT_HORNS_LOST(s2)
    sltu    v1, v0, t4
    beqz    v1, @@stage_done
    nop
@@waiting:                          ; it takes one more flinch
    li      s7, 0
    b       @@add_left
    li      v0, 0
@@stage_done:
    addiu   t3, t3, -1
    bnez    t3, @@stage
    addiu   t2, t2, 2
    b       @@draw
    li      a2, -1
@@count:
    subu    s7, v0, t1
    addiu   s7, s7, -1              ; full refills to go after this one
    jal     GetPartHealth
    move    a0, s2
@@add_left:
    mult    v0, s7
    mflo    a2
    lbu     v1, PR_PART(s4)
    sll     v1, v1, 3
    addu    v1, v1, s2
    lh      v1, PART_LEFT(v1)
    addu    a2, a2, v1
@@draw:
    lbu     v0, PR_ICON(s4)
    sll     v0, v0, 3
    li      a0, PartIcons
    addu    a0, a0, v0
    jal     DrawPart
    move    a1, s5
    move    s5, v0
@@next:
    b       @@rule
    addiu   s4, s4, PR_SIZE

    ; The tail, where the game lets it be cut. Only cutting damage counts there.
@@tail:
    lbu     v0, UNIT_ID(s2)
    li      v1, 400
    mult    v0, v1
    mflo    v0
    li      v1, MONSTER_STATS
    addu    v0, v0, v1
    lbu     v0, STATS_TAIL_CUT(v0)
    beqz    v0, @@return
    lbu     v0, PART_ACTIVE + TAIL_CUT_PART*8(s2)
    beqz    v0, @@return
    lb      v0, UNIT_TAIL_IS_CUT(s2)
    bgtz    v0, @@tail_draw
    li      a2, -1
    lh      a2, PART_LEFT + TAIL_CUT_PART*8(s2)
@@tail_draw:
    li      a0, PartIcons + ICON_TAIL*8
    jal     DrawPart
    move    a1, s5
@@return:
    lw      s7, 0x14(sp)
    lw      s6, 0x18(sp)
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s3, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = monster, a1 = part): v0 = the health the game refills the part with.
; Same sums as the game's 0x09914EB0: high rank quests can add to it.
GetPartHealth:
    lbu     v0, UNIT_ID(a0)
    li      v1, 400
    mult    v0, v1
    mflo    v0
    li      v1, MONSTER_STATS
    addu    v0, v0, v1
    lw      v0, STATS_PART_HEALTH(v0)
    sll     v1, a1, 1
    addu    v0, v0, v1
    lh      v0, 0(v0)
    lhu     v1, UNIT_PART_BONUS(a0)
    srlv    v1, v1, a1
    andi    v1, v1, 1
    beqz    v1, @@return
    lb      t0, UNIT_PART_LEVEL(a0)
    addiu   t0, t0, -9
    bltz    t0, @@return
    nop
    mtc1    t0, f0
    cvt.s.w f0, f0
    li      t1, 0x40400000          ; 3.0
    mtc1    t1, f1
    div.s   f0, f0, f1
    li      t1, 0x3DA3D70A          ; 0.08
    mtc1    t1, f1
    mul.s   f0, f0, f1
    li      t1, 0x3EA8F5C3          ; 0.33
    mtc1    t1, f1
    add.s   f0, f0, f1
    mtc1    v0, f1
    cvt.s.w f1, f1
    mul.s   f0, f0, f1
    trunc.w.s f0, f0
    mfc1    v1, f0
    addu    v0, v0, v1
@@return:
    jr      ra
    nop

; (a0 = icon, a1 = x, a2 = damage left or -1 if broken), s3 = y:
; v0 = the x for the next part. Draws a separator first unless it's at PARTS_X.
DrawPart:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s4, 0x18(sp)
    sw      s5, 0x14(sp)
    sw      s6, 0x10(sp)
    move    s4, a0
    move    s5, a1
    move    s6, a2

    ; Plate, from the end of the last one to the start of the next part
    li      a3, ICON_SIZE + PARTS_GAP
    bltz    s6, @@no_number
    li      v0, 0
    jal     CountDigits
    move    a0, s6
    sll     v0, v0, 2
    addiu   v0, v0, 2
@@no_number:
    addu    a3, a3, v0
    li      v0, PARTS_X
    bne     s5, v0, @@separated
    move    a1, s5
    li      a1, PLATE_RIGHT
    b       @@plate
    addiu   a3, a3, PARTS_X - PLATE_RIGHT
@@separated:
    addiu   a3, a3, PARTS_GAP + 1
@@plate:
    addiu   a2, s3, -PARTS_DY - 1
    jal     DrawPlate
    li      t0, ROW_H
    li      v0, PARTS_X
    beq     s5, v0, @@icon
    nop
    addiu   a1, s5, 1
    addiu   a2, s3, 1
    li      a3, ColourShadow
    jal     DrawSeparator
    nop
    move    a1, s5
    move    a2, s3
    li      a3, ColourSeparator
    jal     DrawSeparator
    nop
    addiu   s5, s5, PARTS_GAP + 1
@@icon:
    addiu   a1, s5, 1
    addiu   a2, s3, 1
    li      a3, ColourShadow
    jal     DrawIcon
    move    a0, s4
    li      a3, ColourPart
    bgez    s6, @@intact
    nop
    li      a3, ColourBroken
@@intact:
    move    a1, s5
    move    a2, s3
    jal     DrawIcon
    move    a0, s4
    addiu   s5, s5, ICON_SIZE
    bltz    s6, @@done
    lb      v0, FONT_LAYER(s1)
    addu    v0, v0, s1
    lbu     v0, FONT_COUNTS(v0)
    sltiu   v0, v0, 100             ; leave the game room in the text queue
    beqz    v0, @@done
    li      a0, 8
    jal     SetTextSize
    li      a1, 10
    addiu   a1, s5, 2
    addiu   a2, s3, -1
    li      a3, FormatNumber
    move    t0, s6
    jal     DrawShadowed
    li      t4, C_PART
    jal     CountDigits
    move    a0, s6
    sll     v0, v0, 2
    addiu   v0, v0, 2
    addu    s5, s5, v0
@@done:
    addiu   v0, s5, PARTS_GAP
    lw      s6, 0x10(sp)
    lw      s5, 0x14(sp)
    lw      s4, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a1 = x, a2 = y, a3 = colour)
DrawSeparator:
    lbu     t1, 0(a3)
    lbu     t2, 1(a3)
    lbu     t3, 2(a3)
    li      a3, 1
    li      t0, ICON_SIZE
    j       FillRect
    move    a0, s0

; (a0 = icon: a byte per row, bit 7 = left; a1 = x, a2 = y, a3 = colour)
DrawIcon:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s3, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    sw      s6, 0x18(sp)
    sw      s7, 0x14(sp)
    move    s2, a0
    move    s4, a1
    move    s3, a2
    move    s5, a3
    addiu   v0, a0, ICON_SIZE
    sw      v0, 0x10(sp)
@@row:
    lbu     s6, 0(s2)               ; pixels not drawn yet
    move    s7, s4                  ; x of its bit 7
@@run:
    andi    v0, s6, 0x80
    bnez    v0, @@found
    nop
    andi    s6, s6, 0x7F
    beqz    s6, @@row_done
    sll     s6, s6, 1
    b       @@run
    addiu   s7, s7, 1
@@found:
    move    a1, s7
    li      a3, 0
@@measure:
    sll     s6, s6, 1
    andi    v0, s6, 0x80
    bnez    v0, @@measure
    addiu   a3, a3, 1
    andi    s6, s6, 0xFF
    addu    s7, s7, a3
    move    a2, s3
    li      t0, 1
    lbu     t1, 0(s5)
    lbu     t2, 1(s5)
    lbu     t3, 2(s5)
    jal     FillRect
    move    a0, s0
    b       @@run
    nop
@@row_done:
    addiu   s2, s2, 1
    lw      v0, 0x10(sp)
    bne     s2, v0, @@row
    addiu   s3, s3, 1
    lw      s7, 0x14(sp)
    lw      s6, 0x18(sp)
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s3, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30
