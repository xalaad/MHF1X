; HP panel: name, HP, bar and status buildup of up to PANEL_MAX large monsters.

; (a0 = hunter)
DrawPanel:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s2, 0x38(sp)
    sw      s3, 0x34(sp)
    sw      s4, 0x30(sp)
    sw      s5, 0x2C(sp)
    sw      s6, 0x28(sp)
    sw      s7, 0x24(sp)
    move    s7, a0
    li      v1, SettingValues
    lbu     v0, OPT_HP(v1)
    lbu     t0, OPT_STATUS(v1)
    or      v0, v0, t0
    lbu     t0, OPT_PARTS(v1)
    or      v0, v0, t0
    beqz    v0, @@done              ; all off
    nop
    li      s2, MONSTER_LIST
    li      s3, HpTrails
    li      s4, PANEL_Y
    li      s6, PANEL_MAX
    li      v0, MONSTER_SLOTS
    sw      v0, 0x20(sp)
@@next:
    lw      s5, 0(s2)
    beqz    s5, @@skip
    nop
    lbu     v0, UNIT_ID(s5)
    beqz    v0, @@skip
    li      v1, ID_ITEM_TAKER
    beq     v0, v1, @@skip
    sltiu   v1, v0, MAX_ID+1
    beqz    v1, @@skip
    li      v1, 400
    mult    v0, v1
    mflo    v0
    li      v1, MONSTER_STATS
    addu    v0, v0, v1
    lbu     v0, STATS_LARGE(v0)
    beqz    v0, @@skip              ; small monster
    lbu     v0, UNIT_AREA(s5)
    lbu     v1, UNIT_AREA(s7)
    bne     v0, v1, @@skip          ; not in the hunter's area
    lh      v0, UNIT_HP(s5)
    blez    v0, @@skip              ; dead
    lh      v0, UNIT_MAX_HP(s5)
    blez    v0, @@skip
    nop
    move    a0, s5
    move    a1, s4
    jal     DrawMonster
    move    a2, s3
    subu    s4, s4, v0              ; the next one goes above
    addiu   s6, s6, -1
    beqz    s6, @@done
    nop
@@skip:
    addiu   s2, s2, 4
    addiu   s3, s3, 8
    lw      v0, 0x20(sp)
    addiu   v0, v0, -1
    bnez    v0, @@next
    sw      v0, 0x20(sp)
@@done:
    lw      s7, 0x24(sp)
    lw      s6, 0x28(sp)
    lw      s5, 0x2C(sp)
    lw      s4, 0x30(sp)
    lw      s3, 0x34(sp)
    lw      s2, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; (a0 = monster, a1 = y, a2 = its trail): v0 = the height used.
DrawMonster:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s3, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    sw      s6, 0x18(sp)
    move    s2, a0
    move    s3, a1

    ; The trail follows the HP down slowly, to show what was just lost.
    lh      s4, UNIT_HP(s2)
    lh      s6, UNIT_MAX_HP(s2)
    slt     v0, s6, s4
    beqz    v0, @@capped
    nop
    move    s4, s6
@@capped:
    lw      v0, 0(a2)
    lw      s5, 4(a2)
    bne     v0, s2, @@reset
    slt     v0, s5, s4
    bnez    v0, @@reset
    slt     v0, s6, s5
    bnez    v0, @@reset
    subu    v0, s5, s4
    beqz    v0, @@trail_set
    sra     v0, v0, 4
    addiu   v0, v0, 1
    b       @@trail_set
    subu    s5, s5, v0
@@reset:
    move    s5, s4
@@trail_set:
    sw      s2, 0(a2)
    sw      s5, 4(a2)

    li      a1, PANEL_X - PLATE_LEFT
    addiu   a2, s3, -1
    li      a3, PLATE_RIGHT - PANEL_X + PLATE_LEFT
    jal     DrawPlate
    li      t0, ROW_H

    ; Name, always there to tell whose status and parts these are
    li      a0, 8
    jal     SetTextSize
    li      a1, 10
    lbu     v0, UNIT_ID(s2)
    sll     v0, v0, 2
    li      v1, MonsterNames
    addu    v0, v0, v1
    lw      t0, 0(v0)
    li      a1, PANEL_X
    move    a2, s3
    li      a3, FormatText
    jal     DrawShadowed
    li      t4, C_WHITE

    ; HP numbers against the bar's right end
    li      v0, SettingValues
    lbu     v0, OPT_HP(v0)
    beqz    v0, @@statuses
    nop
    jal     CountDigits
    move    a0, s4
    move    t5, v0
    jal     CountDigits
    move    a0, s6
    addu    v0, v0, t5
    addiu   v0, v0, 1
    sll     v0, v0, 2               ; 4 pixels per character
    li      a1, PANEL_X + BAR_W
    subu    a1, a1, v0
    move    a2, s3
    li      a3, FormatHp
    move    t0, s4
    move    t1, s6
    jal     DrawShadowed
    li      t4, C_WHITE

    ; Frame, background
    li      a0, 0
    li      a1, BAR_W + 4
    li      a2, BAR_H + 4
    li      a3, ColourFrame
    jal     DrawBarPart
    nop
    li      a0, 1
    li      a1, BAR_W + 2
    li      a2, BAR_H + 2
    li      a3, ColourBack
    jal     DrawBarPart
    nop

    ; Trail
    li      v0, BAR_W
    mult    s5, v0
    mflo    v0
    div     v0, s6
    mflo    a1
    li      a0, 2
    li      a2, BAR_H
    li      a3, ColourTrail
    jal     DrawBarPart
    nop

    ; HP: green above 1/2, yellow above 1/5, then red; a lighter top gives it depth
    li      v0, BAR_W
    mult    s4, v0
    mflo    v0
    div     v0, s6
    mflo    s5
    bnez    s5, @@width_set
    sll     v0, s4, 1
    li      s5, 1
@@width_set:
    li      s4, ColourGreen
    slt     v0, s6, v0
    bnez    v0, @@colour_set
    slti    v0, s5, BAR_W/5 + 1
    li      s4, ColourYellow
    beqz    v0, @@colour_set
    nop
    li      s4, ColourRed
@@colour_set:
    li      a0, 2
    move    a1, s5
    li      a2, BAR_H
    jal     DrawBarPart
    move    a3, s4
    li      a0, 2
    move    a1, s5
    li      a2, 1
    jal     DrawBarPart
    addiu   a3, s4, 4

    ; Status buildup above the name, only what has started
@@statuses:
    li      s4, Statuses
    li      s5, PANEL_X
    move    s6, s3
    li      v0, SettingValues
    lbu     v0, OPT_STATUS(v0)
    beqz    v0, @@parts
    nop
@@status:
    lhu     v0, ST_LIMIT(s4)
    addu    v0, v0, s2
    lh      t2, 0(v0)
    blez    t2, @@status_next       ; immune
    lhu     v0, ST_METER(s4)
    addu    v0, v0, s2
    lh      t1, 0(v0)
    lbu     v0, UNIT_STATUS_ON(s2)
    lbu     v1, ST_ON(s4)
    and     v0, v0, v1
    beqz    v0, @@building
    lw      t0, ST_LABEL(s4)
    lw      t0, ST_LABEL_ON(s4)
    li      a3, FormatText
    b       @@status_draw
    nop
@@building:
    blez    t1, @@status_next
    li      v0, 100
    mult    t1, v0
    mflo    t1
    div     t1, t2
    mflo    t1                      ; percent of the limit
    li      a3, FormatStatus
@@status_draw:
    ; The first one, and any that would run off the bar's end, starts a line.
    li      v0, PANEL_X
    beq     s5, v0, @@status_line
    slti    v0, s5, PANEL_X + STATUS_WRAP + 1
    bnez    v0, @@status_placed
    nop
@@status_line:
    li      s5, PANEL_X
    addiu   s6, s6, -STATUS_ROW
@@status_placed:
    ; Plate: up to the next text, and to the panel's edge on the left
    sw      a3, 0x14(sp)
    sw      t0, 0x10(sp)
    sw      t1, 0x0C(sp)
    lbu     a3, ST_LENGTH(s4)
    sll     a3, a3, 2
    addiu   a3, a3, 4
    li      v0, PANEL_X
    bne     s5, v0, @@status_plate
    move    a1, s5
    addiu   a1, a1, -PLATE_LEFT
    addiu   a3, a3, PLATE_LEFT
@@status_plate:
    addiu   a2, s6, -1
    jal     DrawPlate
    li      t0, STATUS_ROW
    lw      a3, 0x14(sp)
    lw      t0, 0x10(sp)
    lw      t1, 0x0C(sp)
    move    a1, s5
    move    a2, s6
    jal     DrawShadowed
    lbu     t4, ST_COLOUR(s4)
    lbu     v0, ST_LENGTH(s4)
    sll     v0, v0, 2
    addiu   v0, v0, 4
    addu    s5, s5, v0
@@status_next:
    addiu   s4, s4, ST_SIZE
    li      v0, StatusesEnd
    bne     s4, v0, @@status
    nop

@@parts:
    li      v0, SettingValues
    lbu     v0, OPT_PARTS(v0)
    beqz    v0, @@parts_done
    move    a0, s2
    jal     DrawParts
    move    a1, s3
@@parts_done:
    subu    v0, s3, s6
    addiu   v0, v0, ROW_H
    lw      s6, 0x18(sp)
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s3, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = inset from the frame, a1 = w, a2 = h, a3 = colour), s3 = the monster's y.
DrawBarPart:
    blez    a1, @@return
    move    t4, a0
    lbu     t1, 0(a3)
    lbu     t2, 1(a3)
    lbu     t3, 2(a3)
    move    t0, a2
    move    a3, a1
    addiu   a1, t4, PANEL_X - 2
    addu    a2, s3, t4
    addiu   a2, a2, BAR_DY - 2
    j       FillRect
    move    a0, s0
@@return:
    jr      ra
    nop
