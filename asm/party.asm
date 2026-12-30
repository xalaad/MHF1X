; The health of the other hunters, to the right of their names in a quest. The game gets it from
; them several times a second, whether they have the mod or not.

; s0 = hud, s1 = font, s7 = hunter
DrawParty:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    sw      s3, 0x14(sp)
    sw      s4, 0x10(sp)
    lbu     v0, HUD_HIDDEN(s0)
    bnez    v0, @@return
    nop
    li      v0, SettingValues
    lbu     v0, OPT_PARTY(v0)
    beqz    v0, @@return
    li      s2, 0
    li      s3, PARTY_Y             ; our own row is above
@@next:
    lui     v0, hi(HUNTERS_PTR)
    lw      a0, lo(HUNTERS_PTR)(v0)
    beqz    a0, @@return
    nop
    jal     GetHunter
    move    a1, s2
    move    s4, v0
    ; Has it a row? The same questions as the game's
    beqz    s4, @@skip
    lui     v0, hi(SAVE_PTR)
    lw      v1, 4(s4)
    andi    v1, v1, 1
    beqz    v1, @@skip
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v1, SAVE_OWN_PLACE(v0)
    beq     v1, s2, @@skip
    li      v1, 44
    mult    v1, s2
    mflo    v1
    addu    v0, v0, v1
    lbu     v0, SAVE_PLACE_USED(v0)
    beqz    v0, @@skip
    move    a0, s4
    move    a1, s3
    jal     DrawPartyRow
    move    a2, s2
    addiu   s3, s3, PARTY_STEP
@@skip:
    addiu   s2, s2, 1
    slti    v0, s2, 4
    bnez    v0, @@next
    nop
@@return:
    lw      s4, 0x10(sp)
    lw      s3, 0x14(sp)
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = hunter, a1 = y, a2 = place)
DrawPartyRow:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s3, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    sw      s6, 0x18(sp)
    move    s2, a0
    move    s3, a1
    lh      s4, UNIT_HP(s2)
    lh      s5, UNIT_MAX_HP(s2)
    blez    s5, @@return            ; nothing received yet
    slt     v0, s4, zero
    beqz    v0, @@not_below
    slt     v0, s5, s4
    li      s4, 0
@@not_below:
    beqz    v0, @@not_above
    nop
    move    s4, s5
@@not_above:
    ; What was just lost stays white for a moment.
    sll     v0, a2, 2
    li      v1, PartyTrails
    addu    v1, v1, v0
    lw      s6, 0(v1)
    slt     v0, s6, s4
    bnez    v0, @@reset
    slt     v0, s5, s6
    beqz    v0, @@follow
    nop
@@reset:
    move    s6, s4
@@follow:
    beq     s6, s4, @@trail
    nop
    addiu   s6, s6, -1
@@trail:
    sw      s6, 0(v1)

    li      a1, PARTY_X - 3
    move    a2, s3
    li      a3, PARTY_W + 6
    jal     DrawPlate
    li      t0, 16

    ; Frame, background, trail, health
    li      a0, -1
    li      a1, PARTY_W + 2
    li      a2, 5
    li      a3, ColourFrame
    jal     PartyRect
    nop
    li      a0, 0
    li      a1, PARTY_W
    li      a2, 3
    li      a3, ColourBack
    jal     PartyRect
    nop
    li      v0, PARTY_W
    mult    v0, s6
    mflo    v0
    div     v0, s5
    mflo    a1
    li      a0, 0
    li      a2, 3
    li      a3, ColourTrail
    jal     PartyRect
    nop
    blez    s4, @@fainted
    li      v0, PARTY_W
    mult    v0, s4
    mflo    v0
    div     v0, s5
    mflo    a1
    bnez    a1, @@some
    nop
    li      a1, 1                   ; still alive
@@some:
    sll     v0, s4, 1
    slt     v0, s5, v0
    li      a3, ColourGreen
    bnez    v0, @@colour            ; more than half
    sll     v0, s4, 2
    slt     v0, s5, v0
    li      a3, ColourYellow
    bnez    v0, @@colour            ; more than a quarter
    nop
    li      a3, ColourRed
@@colour:
    sw      a1, 0x10(sp)
    sw      a3, 0x14(sp)
    li      a0, 0
    jal     PartyRect
    li      a2, 3
    lw      a1, 0x10(sp)
    lw      a3, 0x14(sp)
    li      a0, 0
    addiu   a3, a3, 4               ; the lighter top
    jal     PartyRect
    li      a2, 1

    li      a0, 8
    jal     SetTextSize
    li      a1, 8
    li      a1, PARTY_X
    addiu   a2, s3, 1
    li      a3, FormatHp
    move    t0, s4
    move    t1, s5
    jal     DrawShadowed
    li      t4, C_WHITE
    b       @@return
    nop
@@fainted:
    li      a0, 8
    jal     SetTextSize
    li      a1, 8
    li      a1, PARTY_X
    addiu   a2, s3, 1
    li      a3, TextFainted
    jal     DrawShadowed
    li      t4, C_RED
@@return:
    lw      s6, 0x18(sp)
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s3, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = 0, or -1 for the frame, a1 = width, a2 = height, a3 = colour): s3 = y of the row
PartyRect:
    blez    a1, @@none
    addiu   v0, s3, PARTY_BAR_DY
    move    t0, a2
    addu    a2, v0, a0
    lbu     t1, 0(a3)
    lbu     t2, 1(a3)
    lbu     t3, 2(a3)
    move    a3, a1
    addiu   a1, a0, PARTY_X
    j       FillRect
    move    a0, s0
@@none:
    jr      ra
    nop

TextFainted:    .asciiz "Fainted"
.align 4
PartyTrails:    .word 0, 0, 0, 0
