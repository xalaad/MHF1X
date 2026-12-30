; Event quests: the Gathering Hall's list gets its Event entry back, and the quests come
; from the ISO instead of a download in the save. scripts/events.py puts them there.

; (a0 = page): how many levels its cursor can choose from, less one for Urgent Quests.
EventRows:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     CountStars
    sw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    lb      v1, PAGE_KIND(a0)
    addiu   v1, v1, -1
    sltiu   v1, v1, 2               ; only the Gathering Hall
    addu    v0, v0, v1
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; At the end of drawing the list. s3 = page, s7 = the cursor's colour, s0 = layout;
; the function's own registers are restored after this.
DrawEventRow:
    lb      v0, PAGE_KIND(s3)
    addiu   v0, v0, -1
    sltiu   v0, v0, 2
    beqz    v0, @@return
    nop
    jal     CountStars
    move    a0, s3
    addiu   s1, v0, 1               ; its row, after Urgent Quests
    lh      v0, PAGE_CURSOR(s3)
    li      s5, 0
    bne     v0, s1, @@shift_set
    nop
    li      s5, -8
@@shift_set:
    lw      v0, 0x14(s0)
    mult    v0, s1
    mflo    v0
    lh      a2, 0x0E(s0)
    addu    a2, a2, v0
    move    s2, a2                  ; y
    lh      a1, 0x0C(s0)
    addu    a1, a1, s5
    andi    a1, a1, 0xFFFF
    lhu     a3, 0x10(s0)
    lhu     t0, 0x12(s0)
    lui     v0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(v0)
    jal     DrawTexture
    li      t1, 0xAE
    beqz    s5, @@text
    nop
    lhu     a1, 0(s0)
    lw      v0, 8(s0)
    mult    v0, s1
    mflo    v0
    lh      a2, 2(s0)
    addu    a2, a2, v0
    ext     a3, s7, 16, 8
    ext     t0, s7, 8, 8
    andi    t1, s7, 0xFF
    ext     t2, s7, 24, 8
    lui     v0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(v0)
    jal     DrawTextureTint
    li      t3, 0x8E
@@text:
    lh      a2, 0x0C(s0)
    addu    a2, a2, s5
    lh      v0, 0x10(s0)
    sra     v0, v0, 1
    addu    a2, a2, v0
    li      a1, EventLabel
    lui     v0, hi(TEXTS_PTR)
    lw      a0, lo(TEXTS_PTR)(v0)
    jal     CentreText
    li      a3, 16
    seh     a1, v0
    addiu   a2, s2, 8
    li      t1, EventLabel
    li      a3, 1
    li      t0, 5
    lui     v0, hi(FONT_PTR)
    jal     DrawTextShadow
    lw      a0, lo(FONT_PTR)(v0)
@@return:
    lb      v1, PAGE_KIND(s3)
    j       EVENT_DRAW_DONE
    lw      ra, 0x2C(sp)

; (a1 = slot): v0 = something with the quest's ID where its header has it.
EventSlot:
    li      v0, EventIdHeader
    li      v1, EVENT_FIRST_ID
    addu    v1, v1, a1
    jr      ra
    sh      v1, QUEST_ID(v0)

; (a0 = page, a1 = quest ID): v0 = its header, or 0.
EventFind:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    andi    a3, a1, 0xFFFF
    li      v0, EVENT_FIRST_ID
    subu    a1, a3, v0
    sltiu   v0, a1, EVENTS
    beqz    v0, @@return
    li      v0, 0
    li      a2, EVENT_SIZE
    mult    a1, a2
    mflo    a1
    li      a0, EventPath
    jal     ReadQuest
    nop
    beqz    v0, @@return
    lw      a0, 0x08(sp)
    sw      v0, PAGE_SLOT(a0)
    lw      v1, 0(v0)
    addu    v0, v0, v1
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = quest ID): v0 = its file, or 0. For the quests of the game, and the event quest that was shown.
LoadQuest:
    li      v0, EventLoaded
    lw      v1, 0(v0)
    beq     v1, a0, @@loaded
    nop
    li      t0, QuestSectors
@@next:
    lhu     v1, 0(t0)
    beqz    v1, @@none
    lhu     a1, 2(t0)
    bne     v1, a0, @@next
    addiu   t0, t0, 4
    move    a3, a0
    li      a0, QuestsPath
    sll     a1, a1, 11
    j       ReadQuest
    li      a2, QUEST_READ
@@none:
    jr      ra
    li      v0, 0
@@loaded:
    li      v0, EventQuest
    jr      ra
    nop

; (a0 = path, a1 = offset, a2 = size, a3 = quest ID): v0 = EventQuest with that quest, or 0. It is only
; read if another one is there.
ReadQuest:
    li      v1, EventLoaded
    lw      v0, 0(v1)
    beq     v0, a3, @@quick
    nop
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a3, 0x08(sp)
    li      a3, EventQuest
    jal     ReadDisc
    sw      zero, 0(v1)
    beqz    v0, @@return
    li      v1, 0
    li      v0, EventQuest          ; is it the right one?
    lhu     v0, 0x3C + QUEST_ID(v0)
    lw      t0, 0x08(sp)
    bne     v0, t0, @@return
    nop
    li      v1, EventLoaded
    sw      v0, 0(v1)
    li      v1, EventQuest
@@return:
    move    v0, v1
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
@@quick:
    li      v0, EventQuest
    jr      ra
    nop

; (a0 = path, a1 = offset, a2 = size, a3 = where to): v0 = 1 if all of it was read, or 0
ReadDisc:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      a1, 0x10(sp)
    sw      a2, 0x0C(sp)
    sw      a3, 0x08(sp)
    li      a1, 1                   ; read
    jal     IoOpen
    li      a2, 0
    bltz    v0, @@return
    li      v1, 0
    move    s0, v0
    move    a0, s0
    lw      a2, 0x10(sp)
    li      a3, 0
    jal     IoLseek
    li      t0, 0
    move    a0, s0
    lw      a1, 0x08(sp)
    jal     IoRead
    lw      a2, 0x0C(sp)
    move    s1, v0
    jal     IoClose
    move    a0, s0
    lw      v0, 0x0C(sp)
    xor     v1, s1, v0
    sltiu   v1, v1, 1
@@return:
    move    v0, v1
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

EventLabel:     .asciiz "Event Quests"
EventPath:      .asciiz EVENT_PATH
.align 4
EventIdHeader:  .fill 0x20
EventLoaded:    .word 0             ; quest ID
