; The Weakness tab of the drop list: how much of each kind of damage every part of the quest's large monsters
; takes, in percent, with a drawing of the monster in the colours of the chosen kind. The drawing is a list of
; triangles, already in the order to draw them in, so it is sharp at any resolution. The numbers and the
; drawings were made by scripts/weakness.py and are read from the ISO: first two sectors of numbers, then
; the drawings.

; A record of the numbers. Those of the monsters' IDs are where record 0 would be.
W_PICTURE       equ 0               ; u8
W_BEST          equ 1               ; u8, bits: fire, water, thunder, dragon
W_NAMES         equ 2               ; u8 x 7, into WeakNames; 0 = the monster has no such part
W_VALUES        equ 12              ; 7 parts of u8 x 7: cut, impact, shot, fire, water, thunder, dragon
W_SIZE_BITS     equ 6
WEAK_COMMANDS   equ 10
W_TWO           equ 0x80            ; in the byte per ID: the next record is of its other state
WEAK_DATA_SIZE  equ 0x940
WEAK_PICTURES   equ 4096            ; where the drawings start
WEAK_STATUSES   equ 0x740           ; by ID, 10 bytes: limit, rise and duration of poison, of paralysis and of sleep,
                                    ; all / 5; then poison's damage in 5 seconds, + 0x80 if it can be captured
PICTURE_W       equ 152
PICTURE_SIZE    equ 8192            ; at most: u16 corners, u16 triangles; corners of s16 x, y in 1/64 pixels,
                                    ; u8 part, u8 light; three u16 corners per triangle

; v0 = 1 if the numbers are there, or 0
ReadWeakness:
    li      a3, WeakData
    lw      v0, 0(a3)
    bnez    v0, @@there
    li      a1, 0
    li      a0, WeakPath
    j       ReadDisc
    li      a2, WEAK_DATA_SIZE
@@there:
    jr      ra
    li      v0, 1

; Goes on for AddMonster: (a0 = ID, a2 = name)
AddWeakness:
    li      t4, WeakData
    addu    v0, t4, a0
    lbu     t1, 0(v0)
    beqz    t1, @@return
    move    t6, ra
    andi    v0, t1, W_TWO - 1
    sll     v0, v0, W_SIZE_BITS
    addu    t5, t4, v0
    li      a1, FormatText
    jal     AddGroup
    li      t7, 0
    sb      a0, G_USES(t8)          ; never without room: they are the first
    andi    v0, t1, W_TWO
    beqz    v0, @@return
    addiu   t5, t5, 1 << W_SIZE_BITS
    li      a1, FormatBroken
    li      v0, ID_FATALIS_2
    bne     a0, v0, @@add
    li      t7, 1
    li      a1, FormatHardened
    li      t7, 2
@@add:
    jal     AddGroup
    nop
    sb      a0, G_USES(t8)
@@return:
    jr      t6
    nop

; s0 = hud, s1 = font, s2 = DropsOpen, s4 = the chosen group. Changes s3 to s7: s3 = row, s4 = column,
; s5 = y, s6 = record, s7 = x.
DrawWeakness:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      s6, G_TABLE(s4)
    lw      v0, D_STATUS(s2)
    beqz    v0, @@damage
    nop
    jal     DrawStatuses
    nop
    b       @@legend_start
    nop
@@damage:
    lbu     v0, G_KIND(s4)          ; its other state: when
    beqz    v0, @@best
    addiu   v0, v0, -1
    li      a3, TextBroken
    beqz    v0, @@when
    nop
    li      a3, TextHardened
@@when:
    li      a1, WEAK_X
    li      a2, WEAK_WHEN_Y
    jal     DrawColoured
    li      t4, C_LIGHT

@@best:
    li      a1, WEAK_X
    li      a2, WEAK_BEST_Y
    li      a3, TextBest
    jal     DrawColoured
    li      t4, C_YELLOW
    li      s7, WEAK_X + 14*6
    li      s4, 3
    lbu     v0, W_BEST(s6)
    bnez    v0, @@element
    nop
    move    a1, s7
    li      a2, WEAK_BEST_Y
    li      a3, TextNoElement
    jal     DrawColoured
    li      t4, C_GREY
    b       @@columns
    nop
@@element:
    lbu     v0, W_BEST(s6)
    addiu   v1, s4, -3
    srlv    v0, v0, v1
    andi    v0, v0, 1
    beqz    v0, @@next_element
    nop
    jal     GetWeakColumn
    move    a0, s4
    lw      a3, 0(v0)
    lbu     t4, 4(v0)
    move    a1, s7
    lbu     v0, 5(v0)
    addu    s7, s7, v0
    addiu   s7, s7, 12
    jal     DrawColoured
    li      a2, WEAK_BEST_Y
@@next_element:
    addiu   s4, s4, 1
    sltiu   v0, s4, 7
    bnez    v0, @@element
    nop

@@columns:
    lw      v0, D_COLUMN(s2)        ; behind the chosen one
    li      v1, WEAK_STEP
    mult    v0, v1
    mflo    a1
    addiu   a1, a1, WEAK_COLUMNS_X - 2
    li      a2, WEAK_HEAD_Y - 1
    li      a3, WEAK_STEP
    li      t0, WEAK_ROW_DY + 7*WEAK_ROW_STEP + 1
    li      t1, 0
    li      t2, 72
    li      t3, 40
    jal     FillRect
    move    a0, s0
    li      s4, 0
    li      s7, WEAK_COLUMNS_X
@@head:
    jal     GetWeakColumn
    move    a0, s4
    lbu     v1, 4(v0)
    sb      v1, FONT_STYLE+2(s1)
    addiu   t0, v0, 6
    move    a1, s7
    li      a2, WEAK_HEAD_Y
    li      a3, FormatText
    jal     DrawText
    move    a0, s1
    addiu   s4, s4, 1
    sltiu   v0, s4, 7
    bnez    v0, @@head
    addiu   s7, s7, WEAK_STEP

    li      s3, 0
    li      s5, WEAK_HEAD_Y + WEAK_ROW_DY
@@row:
    addu    v0, s6, s3
    lbu     v0, W_NAMES(v0)
    beqz    v0, @@next_row
    nop
    jal     WeakValue               ; the name has the colour of the part in the drawing
    lw      a1, D_COLUMN(s2)
    jal     WeakGrade
    move    a0, v0
    lbu     t7, 3(v0)
    addu    v0, s6, s3
    lbu     v0, W_NAMES(v0)
    sll     v0, v0, 2
    li      v1, WeakNames - 4
    addu    v1, v1, v0
    lw      a3, 0(v1)
    li      a1, WEAK_X
    move    a2, s5
    jal     DrawColoured
    move    t4, t7
    li      s4, 0
    li      s7, WEAK_COLUMNS_X
@@value:
    jal     WeakValue
    move    a1, s4
    jal     WeakGrade
    move    a0, v0
    lbu     v0, 3(v0)
    bnez    a0, @@value_colour
    nop
    li      v0, C_GREY              ; nothing at all
@@value_colour:
    sb      v0, FONT_STYLE+2(s1)
    move    t0, a0
    move    a1, s7
    move    a2, s5
    li      a3, FormatWeak
    jal     DrawText
    move    a0, s1
    addiu   s4, s4, 1
    sltiu   v0, s4, 7
    bnez    v0, @@value
    addiu   s7, s7, WEAK_STEP
    addiu   s5, s5, WEAK_ROW_STEP
@@next_row:
    addiu   s3, s3, 1
    sltiu   v0, s3, 7
    bnez    v0, @@row
    nop

    ; What the colours mean
@@legend_start:
    li      a0, 10
    jal     SetTextSize
    li      a1, 11
    li      s4, WeakLegend
@@legend:
    lhu     a1, 4(s4)
    li      a2, WEAK_LEGEND_Y
    lhu     t4, 6(s4)
    jal     DrawColoured
    lw      a3, 0(s4)
    addiu   s4, s4, 8
    li      v0, WeakLegendEnd
    bne     s4, v0, @@legend
    nop
    li      a0, 12
    jal     SetTextSize
    li      a1, 14

    ; The kind of damage and the drawing in its colours
    jal     GetWeakColumn
    lw      a0, D_COLUMN(s2)
    lw      a3, 0(v0)
    lbu     t4, 4(v0)
    lbu     v0, 5(v0)
    srl     v0, v0, 1
    li      a1, PICTURE_X + PICTURE_W/2
    subu    a1, a1, v0
    jal     DrawColoured
    li      a2, WEAK_KIND_Y
    li      a1, PICTURE_X + 22
    li      a2, WEAK_KIND_Y
    li      a3, WeakLess
    jal     DrawColoured
    li      t4, C_LIGHT
    li      a1, PICTURE_X + PICTURE_W - 28
    li      a2, WEAK_KIND_Y
    li      a3, WeakMore
    jal     DrawColoured
    li      t4, C_LIGHT

    lbu     a0, W_PICTURE(s6)
    li      s4, WeakShown
    addiu   v0, a0, 1
    lw      v1, 0(s4)
    beq     v0, v1, @@read
    nop
    sw      v0, 0(s4)
    li      v0, PICTURE_SIZE
    mult    a0, v0
    mflo    a1
    addiu   a1, a1, WEAK_PICTURES
    li      a0, WeakPath
    li      a2, PICTURE_SIZE
    li      a3, WeakPicture
    jal     ReadDisc
    nop
    sw      v0, 4(s4)
    li      a0, WeakPicture
    jal     DcacheWriteback
    li      a1, PICTURE_SIZE
@@read:
    lw      v0, 4(s4)
    beqz    v0, @@return
    nop

    li      s5, WeakPalette         ; a colour per part
    li      s3, 0
@@part:
    jal     WeakValue
    lw      a1, D_COLUMN(s2)
    move    a0, v0
    jal     WeakGrade
    lw      a1, D_COLUMN(s2)
    lw      v0, 0(v0)
    sw      v0, 0(s5)
    addiu   s3, s3, 1
    sltiu   v0, s3, 7
    bnez    v0, @@part
    addiu   s5, s5, 4
    jal     DrawWeakPicture
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; As DrawWeakness, for the right window. Changes s3, s5, s7: s3 = entry of StatusRows, s7 = numbers.
DrawStatuses:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lbu     v0, G_USES(s4)
    sll     v1, v0, 2
    addu    v0, v0, v1
    sll     v0, v0, 1
    li      s7, WeakData + WEAK_STATUSES
    addu    s7, s7, v0
    lbu     v0, 0(s7)
    li      v1, C_GOOD
    beqz    v0, @@head
    sb      v1, FONT_STYLE+2(s1)
    lbu     t1, 2(s7)
    lbu     t0, 9(s7)
    andi    t0, t0, 0x7F
    mult    t0, t1
    mflo    t0
    sll     v0, t1, 2
    addu    t1, t1, v0
    li      a1, WEAK_X
    li      a2, WEAK_BEST_Y
    li      a3, FormatPoison
    jal     DrawText
    move    a0, s1
@@head:
    li      a1, WEAK_X
    li      a2, WEAK_WHEN_Y
    li      a3, TextRises
    jal     DrawColoured
    li      t4, C_LIGHT
    li      s3, StatusHeads
@@next_head:
    lhu     a1, 4(s3)
    lw      a3, 0(s3)
    li      a2, WEAK_HEAD_Y
    jal     DrawColoured
    li      t4, C_LIGHT
    addiu   s3, s3, 8
    li      v0, StatusRows
    bne     s3, v0, @@next_head
    nop

    li      s5, WEAK_HEAD_Y + WEAK_ROW_DY + 2
@@row:
    lw      a3, 0(s3)
    lbu     t4, 4(s3)
    li      a1, WEAK_X
    jal     DrawColoured
    move    a2, s5
    lbu     t0, 0(s7)
    beqz    t0, @@immune
    li      v0, C_WEAK
    sltiu   v1, t0, STATUS_EASY/5 + 1
    bnez    v1, @@limit
    sltiu   v1, t0, STATUS_FAIR/5 + 1
    li      v0, C_GOOD
    bnez    v1, @@limit
    sltiu   v1, t0, STATUS_HARD/5 + 1
    li      v0, C_WHITE
    bnez    v1, @@limit
    nop
    li      v0, C_POOR
@@limit:
    sb      v0, FONT_STYLE+2(s1)
    sll     v0, t0, 2
    addu    t0, t0, v0
    li      a1, STATUS_LIMIT_X
    move    a2, s5
    li      a3, FormatWeak
    jal     DrawText
    move    a0, s1
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    lbu     t0, 1(s7)
    sll     v0, t0, 2
    addu    t0, t0, v0
    li      a1, STATUS_RISE_X
    move    a2, s5
    li      a3, FormatRise
    jal     DrawText
    move    a0, s1
    lbu     t0, 1(s7)               ; after rising 4 times
    sll     t0, t0, 2
    lbu     v0, 0(s7)
    addu    t0, t0, v0
    sll     v0, t0, 2
    addu    t0, t0, v0
    li      a1, STATUS_MOST_X
    move    a2, s5
    li      a3, FormatWeak
    jal     DrawText
    move    a0, s1
    lbu     t0, 2(s7)
    sll     v0, t0, 2
    addu    t0, t0, v0
    li      a1, STATUS_LASTS_X
    move    a2, s5
    li      a3, FormatSeconds
    jal     DrawText
    move    a0, s1
    b       @@next_row
    nop
@@immune:
    li      a1, STATUS_LIMIT_X
    move    a2, s5
    li      a3, TextImmune
    jal     DrawColoured
    li      t4, C_POOR
@@next_row:
    addiu   s5, s5, STATUS_STEP
    addiu   s3, s3, 8
    li      v0, StatusRowsEnd
    bne     s3, v0, @@row
    addiu   s7, s7, 3

    li      a1, WEAK_X
    addiu   a2, s5, 4
    lb      v0, 0(s7)               ; negative: it can be captured
    li      a3, TextCapture
    li      t4, C_GREEN
    bltz    v0, @@capture
    nop
    li      a3, TextNoCapture
    li      t4, C_POOR
@@capture:
    jal     DrawColoured
    nop
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = 0 to 6): v0 = its entry in WeakColumns
GetWeakColumn:
    sll     v0, a0, 1
    addu    v0, v0, a0
    sll     v0, v0, 2
    li      v1, WeakColumns
    jr      ra
    addu    v0, v0, v1

; (a1 = column), s3 = row, s6 = record: v0 = percent
WeakValue:
    sll     v0, s3, 3
    subu    v0, v0, s3
    addu    v0, v0, a1
    addu    v0, v0, s6
    jr      ra
    lbu     v0, W_VALUES(v0)

; (a0 = percent, a1 = column): v0 = its colours in WeakGrades. Keeps a0 to t3.
WeakGrade:
    li      t4, WeakLimits
    sltiu   v0, a1, 3
    bnez    v0, @@limits
    li      t6, 3                   ; how many
    addiu   t4, t4, 3               ; those of the elements
@@limits:
    li      v0, WeakGrades
@@next:
    lbu     t5, 0(t4)
    sltu    t5, a0, t5
    bnez    t5, @@return
    addiu   t6, t6, -1
    addiu   v0, v0, 4
    bnez    t6, @@next
    addiu   t4, t4, 1
@@return:
    jr      ra
    nop

; s0 = hud. Its corners with their colours go to the end of the graphics buffer, then the commands. The GPU
; takes the triangles from WeakPicture.
DrawWeakPicture:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, WeakPicture
    lhu     t1, 0(t0)
    sll     a0, t1, 2
    jal     PacketRoom
    addiu   a0, a0, WEAK_COMMANDS
    beqz    v0, @@return
    addiu   t0, t0, 4
    move    a1, v0
    li.s    f0, 0.015625
    li.s    f1, PICTURE_X
    li.s    f2, PICTURE_Y
    li      t3, WeakPalette
    li      t9, 0x00FF00FF
@@corner:
    lbu     t4, 4(t0)
    sll     t4, t4, 2
    addu    t4, t4, t3
    lw      t4, 0(t4)               ; red, green, blue; the text colour is not used
    lbu     t5, 5(t0)               ; light
    and     t6, t4, t9
    multu   t6, t5
    mflo    t6
    srl     t6, t6, 8
    and     t6, t6, t9
    andi    t4, t4, 0xFF00
    multu   t4, t5
    mflo    t4
    srl     t4, t4, 8
    andi    t4, t4, 0xFF00
    or      t6, t6, t4
    lui     t4, 0xFF00
    or      t6, t6, t4
    sw      t6, 0(a1)
    lh      t4, 0(t0)
    lh      t5, 2(t0)
    mtc1    t4, f3
    mtc1    t5, f4
    cvt.s.w f3, f3
    cvt.s.w f4, f4
    mul.s   f3, f3, f0
    mul.s   f4, f4, f0
    add.s   f3, f3, f1
    add.s   f4, f4, f2
    swc1    f3, 4(a1)
    swc1    f4, 8(a1)
    sw      zero, 12(a1)
    addiu   t0, t0, 6
    addiu   t1, t1, -1
    bnez    t1, @@corner
    addiu   a1, a1, 16

    lui     t1, 0x1E00              ; no texture
    sw      t1, 0(a1)
    li      t1, 0x50000001          ; colours blend
    sw      t1, 4(a1)
    li      t1, 0x1280119C          ; corners as in SendPacket, chosen by u16
    sw      t1, 8(a1)
    lui     t2, 0x1000
    srl     t1, v0, 24
    sll     t1, t1, 16
    or      t1, t1, t2
    sw      t1, 12(a1)              ; where the corners are
    sll     t1, v0, 8
    srl     t1, t1, 8
    lui     t3, 0x0100
    or      t1, t1, t3
    sw      t1, 16(a1)
    srl     t1, t0, 24
    sll     t1, t1, 16
    or      t1, t1, t2
    sw      t1, 20(a1)              ; and the triangles, which are after the corners
    sll     t1, t0, 8
    srl     t1, t1, 8
    lui     t3, 0x0200
    or      t1, t1, t3
    sw      t1, 24(a1)
    li      t0, WeakPicture
    lhu     t1, 2(t0)
    sll     t0, t1, 1
    addu    t1, t1, t0
    lui     t3, 0x0403
    or      t1, t1, t3
    sw      t1, 28(a1)
    sw      t2, 32(a1)              ; two places for the link to the next packet
    lui     t1, 0x0800
    sw      t1, 36(a1)
    lui     v0, hi(GRAPHICS_PTR)
    lw      a0, lo(GRAPHICS_PTR)(v0)
    lui     v1, 8
    addu    v1, a0, v1
    addiu   v0, a1, 4*WEAK_COMMANDS
    sw      v0, GRAPHICS_NEXT(v1)
    li      a2, WEAK_COMMANDS
    jal     LinkPacket
    lbu     a3, HUD_LAYER(s0)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
WeakShown:      .word 0             ; the drawing that was read last, + 1
                .word 0             ; did that work?
WeakColumns:                        ; name, colour, width, name in 4 letters
.macro column, name, colour, width, short
    .word   name
    .byte   colour, width
    .ascii  short
    .fill   6 - strlen(short)
.endmacro
    column  WCut, C_WHITE, 42, "Cut"
    column  WImpact, C_WHITE, 36, "Imp"
    column  WShot, C_WHITE, 30, "Shot"
    column  WFire, C_FIRE, 24, "Fire"
    column  WWater, C_WATER, 30, "Wat"
    column  WThunder, C_THUNDER, 42, "Thu"
    column  WDragon, C_DRAGON, 36, "Dra"
WeakNames:                          ; as NAMES in scripts/weakness.py
    .word WHead, WNeck, WBack, WBelly, WTail, WWings, WLegs, WBody, WFins, WHorn, WChest
    .word WBackTail, WUpperBack, WUpperLegs
StatusHeads:
    .word SLimit
    .halfword STATUS_LIMIT_X - 6, 0
    .word SRise
    .halfword STATUS_RISE_X, 0
    .word SMost
    .halfword STATUS_MOST_X - 6, 0
    .word SLasts
    .halfword STATUS_LASTS_X - 6, 0
StatusRows:
    .word SPoison, C_POISON
    .word SParalysis, C_PARALYSIS
    .word SSleep, C_SLEEP
StatusRowsEnd:
WeakLegend:
    .word TextTakes
    .halfword WEAK_X, C_LIGHT
    .word TextLittle
    .halfword WEAK_X + 40, C_POOR
    .word TextSome
    .halfword WEAK_X + 80, C_WHITE
    .word TextMuch
    .halfword WEAK_X + 110, C_GOOD
    .word TextMost
    .halfword WEAK_X + 140, C_WEAK
WeakLegendEnd:
WeakGrades:                         ; the drawing's colour, and the text's
    .byte 140, 156, 184, C_POOR
    .byte 248, 244, 228, C_WHITE
    .byte 255, 214, 66, C_GOOD
    .byte 255, 108, 32, C_WEAK
WeakLimits:     .byte 25, 45, 70    ; cut, impact and shots, as the damage numbers
                .byte 10, 20, 30    ; elements

WeakPath:       .asciiz WEAKNESS_PATH
FormatPoison:   .asciiz "Poison takes %d HP in %d seconds"
FormatRise:     .asciiz "+%d"
FormatSeconds:  .asciiz "%3ds"
TextRises:      .asciiz "The limit rises each time, 4 times at most"
TextImmune:     .asciiz "Immune"
TextCapture:    .asciiz "Can be captured"
TextNoCapture:  .asciiz "Cannot be captured"
SLimit:         .asciiz "Limit"
SRise:          .asciiz "Rise"
SMost:          .asciiz "Most"
SLasts:         .asciiz "Lasts"
SPoison:        .asciiz "Poison"
SParalysis:     .asciiz "Paralysis"
SSleep:         .asciiz "Sleep"
FormatWeak:     .asciiz "%3d"
FormatBroken:   .asciiz "%s (broken)"
FormatHardened: .asciiz "%s (hard)"
TextBroken:     .asciiz "Once its chest is broken"
TextHardened:   .asciiz "Hardened: at 1/2 to 1/5 of its health"
TextBest:       .asciiz "Best element:"
TextNoElement:  .asciiz "None"
TextTakes:      .asciiz "Takes:"
TextLittle:     .asciiz "little"
TextSome:       .asciiz "some"
TextMuch:       .asciiz "much"
TextMost:       .asciiz "most"
WeakLess:       .asciiz "<"
WeakMore:       .asciiz ">"
WCut:           .asciiz "Cutting"
WImpact:        .asciiz "Impact"
WShot:          .asciiz "Shots"
WFire:          .asciiz "Fire"
WWater:         .asciiz "Water"
WThunder:       .asciiz "Thunder"
WDragon:        .asciiz "Dragon"
WHead:          .asciiz "Head"
WNeck:          .asciiz "Neck"
WBack:          .asciiz "Back"
WBelly:         .asciiz "Belly"
WTail:          .asciiz "Tail"
WWings:         .asciiz "Wings"
WLegs:          .asciiz "Legs"
WBody:          .asciiz "Body"
WFins:          .asciiz "Fins"
WHorn:          .asciiz "Horn"
WChest:         .asciiz "Chest"
WBackTail:      .asciiz "Back, tail"
WUpperBack:     .asciiz "Upper back"
WUpperLegs:     .asciiz "Upper legs"

.align 4
WeakPalette:    .fill 7*4
.align 64
WeakPicture:    .fill PICTURE_SIZE
.definelabel BoxCopy, WeakPicture   ; the item box borrows this room, and clears WeakShown
; Behind it, what sets.asm, farm.asm and players.asm only need for a moment
.definelabel SetsIn, WeakPicture + BOX_MOST*4
.definelabel PouchLeft, WeakPicture + BOX_MOST*4 + 4 + SET_TOTAL*SET_BYTES
.definelabel PouchNew, WeakPicture + BOX_MOST*4 + 4 + (SET_TOTAL + 1)*SET_BYTES
.definelabel FarmGot, WeakPicture + BOX_MOST*4 + 4 + (SET_TOTAL + 2)*SET_BYTES      ; u16 item, u16 how many; then FARM_..._AT
                                    ; and 1,200 bytes, for the list of halls
.definelabel PlayerNames, WeakPicture + BOX_MOST*4 + 4 + (SET_TOTAL + 2)*SET_BYTES + FARM_BYTES
WeakData:       .fill WEAK_DATA_SIZE
