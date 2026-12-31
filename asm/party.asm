; How good the connection to each hunter is: signal bars with the ping under them, before the names of the party in a quest and
; before those in the table of an online Gathering Hall. The health needs nothing: the game draws a green line under each name.

; v0 = 1 if the bars are to be shown in a quest: online, and somebody else is in it
PartyShown:
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    li      t0, 4
    li      t1, 0
@@place:
    lbu     v1, SAVE_PLACE_USED(v0)
    sltu    v1, zero, v1
    addu    t1, t1, v1
    addiu   t0, t0, -1
    bnez    t0, @@place
    addiu   v0, v0, 44
ShownIfTwo:                         ; t1 = how many hunters
    slti    v1, t1, 2
    beqz    v1, @@others
    nop
    jr      ra
    li      v0, 0
@@others:
    j       PingShown
    nop

; The same in a hall
HallShown:
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    beqz    v0, ShownIfTwo
    li      t1, 0
    b       ShownIfTwo
    lb      t1, MEMBER_COUNT(v0)

; In place of the call that draws the party's rows (a0 = hud): online they make room for the bars.
PartyRows:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     PartyShown
    sw      a0, 0x08(sp)
    li      v1, PARTY_ROW_X
    beqz    v0, @@place
    li      t0, PARTY_X
    li      t0, PARTY_X + PARTY_ROOM
@@place:
    sh      t0, 0(v1)
    lw      a0, 0x08(sp)
    lw      ra, 0x0C(sp)
    j       DrawPartyRows
    addiu   sp, sp, 0x10

; s0 = hud, s1 = font, s7 = hunter
DrawParty:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    sw      s3, 0x14(sp)
    lbu     v0, HUD_HIDDEN(s0)
    bnez    v0, @@return
    nop
    jal     PartyShown
    nop
    beqz    v0, @@return
    li      s3, PARTY_Y             ; our own row is above the others
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     a0, SAVE_OWN_PLACE(v0)
    jal     PartySignal
    move    a1, s3
    li      s2, 0
@@next:
    addiu   s3, s3, PARTY_STEP
@@place:
    lui     v0, hi(HUNTERS_PTR)
    lw      a0, lo(HUNTERS_PTR)(v0)
    beqz    a0, @@return
    nop
    jal     GetHunter
    move    a1, s2
    ; Has it a row? The same questions as the game's
    beqz    v0, @@skip
    nop
    lw      v1, 4(v0)
    andi    v1, v1, 1
    beqz    v1, @@skip
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v1, SAVE_OWN_PLACE(v0)
    beq     v1, s2, @@skip
    li      v1, 44
    mult    v1, s2
    mflo    v1
    addu    v0, v0, v1
    lbu     v0, SAVE_PLACE_USED(v0)
    beqz    v0, @@skip
    move    a0, s2
    jal     PartySignal
    move    a1, s3
    addiu   s2, s2, 1
    slti    v0, s2, 4
    bnez    v0, @@next
    nop
    b       @@return
    nop
@@skip:
    addiu   s2, s2, 1
    slti    v0, s2, 4
    bnez    v0, @@place
    nop
@@return:
    lw      s3, 0x14(sp)
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = place, a1 = y of the row)
PartySignal:
    andi    a0, a0, 3
    li      v1, MEMBER_SIZE
    mult    a0, v1
    mflo    a0
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    beqz    v0, @@return
    addiu   v0, v0, QUEST_MEMBERS
    move    a2, a1
    addu    a0, a0, v0
    li      a3, 3
    j       DrawSignal
    li      a1, PARTY_X
@@return:
    jr      ra
    nop

; In place of the call that draws the window with everybody's names in a hall (a1 = its x, y, width, height):
; wider to the left, for the bars before the names.
HallWindow:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a0, 0x18(sp)
    sw      a1, 0x14(sp)
    sw      a2, 0x10(sp)
    sw      a3, 0x0C(sp)
    sw      t0, 0x08(sp)
    jal     HallShown
    sw      t1, 0x04(sp)
    lw      a1, 0x14(sp)
    beqz    v0, @@draw
    lhu     v0, 0(a1)
    lhu     v1, 4(a1)
    addiu   v0, v0, -HALL_ROOM
    addiu   v1, v1, HALL_ROOM
    sh      v0, 0(a1)
    sh      v1, 4(a1)
@@draw:
    lw      t1, 0x04(sp)
    lw      t0, 0x08(sp)
    lw      a3, 0x0C(sp)
    lw      a2, 0x10(sp)
    lw      a0, 0x18(sp)
    lw      ra, 0x1C(sp)
    j       DrawHallWindow
    addiu   sp, sp, 0x20

; In place of the call that draws one name in it (a0 = hud, a1 = x, a2 = y, a3 = member, t0)
NameRow:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      a1, 0x20(sp)
    sw      a2, 0x1C(sp)
    sw      a3, 0x18(sp)
    jal     DrawHallRow
    move    s0, a0
    jal     HallShown
    nop
    beqz    v0, @@return
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    beqz    s1, @@return
    lui     v0, hi(NETWORK_PTR)
    lw      a0, lo(NETWORK_PTR)(v0)
    beqz    a0, @@return
    lw      v0, 0x18(sp)
    li      v1, MEMBER_SIZE
    mult    v0, v1
    mflo    v0
    addu    a0, a0, v0
    addiu   a0, a0, MEMBERS
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x14(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x10(sp)
    lw      a1, 0x20(sp)
    lw      a2, 0x1C(sp)
    addiu   a1, a1, -(HALL_ROOM - 2)
    jal     DrawSignal
    li      a3, 2
    lw      v0, 0x14(sp)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 0x10(sp)
    sb      v0, FONT_LINE(s1)
@@return:
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = network address, a1 = x, a2 = y, a3 = height of the first bar): three bars, and the milliseconds under them. s0 = hud, s1 = font
DrawSignal:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s3, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    sw      s6, 0x18(sp)
    sw      s7, 0x10(sp)
    move    s7, a3
    move    s2, a1
    jal     PingOf
    move    s3, a2
    move    s4, v0
    li      s5, 0                   ; how many bars, in which colour
    li      s6, ColourRed + 4
    li      v1, -1
    beq     s4, v1, @@bars          ; never heard: without the mod, or just met
    slt     v0, s4, zero
    bnez    v0, @@bars
    li      s5, 1                   ; lost: one red bar
    sltiu   v0, s4, PING_FAIR
    beqz    v0, @@bars
    nop
    li      s5, 2
    li      s6, ColourYellow + 4
    sltiu   v0, s4, PING_GOOD
    beqz    v0, @@bars
    nop
    li      s5, 3
    li      s6, ColourGreen + 4
@@bars:
    sw      s4, 0x14(sp)
    li      s4, 0
@@bar:
    ; A dark edge, then the bar: 3 wide, each higher than the one before
    sll     a1, s4, 2
    addu    a1, a1, s2
    li      v0, 2
    subu    v0, v0, s4
    mult    v0, s7
    mflo    v0
    addu    a2, s3, v0
    addiu   a2, a2, -1
    addiu   v0, s4, 1
    mult    v0, s7
    mflo    t0
    addiu   t0, t0, 2
    addiu   a1, a1, -1
    li      a3, 5
    li      t1, 16
    li      t2, 16
    li      t3, 16
    jal     FillRect
    move    a0, s0
    addiu   s4, s4, 1
    slti    v0, s4, 3
    bnez    v0, @@bar
    nop
    li      s4, 0
@@fill:
    sll     a1, s4, 2
    addu    a1, a1, s2
    li      v0, 2
    subu    v0, v0, s4
    mult    v0, s7
    mflo    v0
    addu    a2, s3, v0
    addiu   v0, s4, 1
    mult    v0, s7
    mflo    t0
    slt     v0, s4, s5
    bnez    v0, @@colour
    move    v1, s6
    li      v1, ColourBroken
@@colour:
    lbu     t1, 0(v1)
    lbu     t2, 1(v1)
    lbu     t3, 2(v1)
    li      a3, 3
    jal     FillRect
    move    a0, s0
    addiu   s4, s4, 1
    slti    v0, s4, 3
    bnez    v0, @@fill
    nop

    li      a0, 8
    jal     SetTextSize
    li      a1, 8
    lw      t0, 0x14(sp)
    addiu   a1, s2, 3               ; one sign, two or three: in the middle
    li      a3, FormatPing
    bltz    t0, @@none
    nop
    slti    v0, t0, 10
    bnez    v0, @@write
    slti    v0, t0, 100
    addiu   a1, a1, -2
    bnez    v0, @@write
    nop
    b       @@write
    addiu   a1, a1, -2
@@none:
    li      a3, TextNoPing
@@write:
    sll     v0, s7, 2
    addu    a2, s3, v0
    addiu   a2, a2, -1
    jal     DrawShadowed
    li      t4, C_WHITE
    lw      s7, 0x10(sp)
    lw      s6, 0x18(sp)
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s3, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

FormatPing:     .asciiz "%d"
TextNoPing:     .asciiz "-"
.align 4
