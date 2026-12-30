; The sharpness as a line in the game's blade.

; After SharpLevel
SHARP_SHOWN_AT  equ 4
SHARP_FLASH_AT  equ 8
SHARP_GLEAM_AT  equ 12
SHARP_CLOCK_AT  equ 16
SHARP_LAST_AT   equ 20
SHARP_SPARKS_AT equ 24

; s0 = hud, s7 = hunter
DrawSharpness:
    lbu     v0, HUD_HIDDEN(s0)
    bnez    v0, @@none
    nop
    li      v0, SettingValues
    lbu     v0, OPT_SHARP(v0)
    bnez    v0, DrawSharpBar
    nop
@@none:
    jr      ra
    nop

; The game's blade as a bar: it empties from the tip to the hilt while the current colour lasts,
; with the next one down showing dimly behind it. Then it is full again, in that colour.
DrawSharpBar:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    swc1    f20, 0x24(sp)
    swc1    f21, 0x20(sp)
    lbu     v0, UNIT_ID(s7)         ; the kind of weapon
    li      v1, 1
    beq     v0, v1, @@return        ; a bowgun
    li      v1, 5
    beq     v0, v1, @@return
    sltiu   v1, v0, 7
    beqz    v1, @@return
    sll     v0, v0, 2
    li      v1, SharpLimits
    addu    v1, v1, v0
    lw      t0, 0(v1)
    lhu     v0, HUNTER_WEAPON(s7)
    sll     v1, v0, 2
    addu    v1, v1, v0
    sll     v1, v1, 2               ; 20 bytes each
    li      v0, WeaponSharpness
    addu    v0, v0, v1
    lbu     v0, 0(v0)
    sll     v1, v0, 1
    addu    v1, v1, v0
    sll     v1, v1, 2               ; 6 limits, s16
    addu    t0, t0, v1
    lh      t1, HUNTER_SHARP(s7)
    lh      t2, HUNTER_SHARP_MAX(s7)
    blez    t2, @@return
    li      t3, 0                   ; lower limit
    li      s2, 0                   ; colour, 0 red to 5 white
@@level:
    lh      t4, 0(t0)               ; upper limit
    slt     v0, t4, t1
    beqz    v0, @@found
    slti    v0, s2, 5
    beqz    v0, @@found
    nop
    move    t3, t4
    addiu   s2, s2, 1
    b       @@level
    addiu   t0, t0, 2
@@found:
    slt     v0, t2, t4
    beqz    v0, @@range
    nop
    move    t4, t2                  ; the weapon never had more of this colour
@@range:
    subu    t4, t4, t3
    blez    t4, @@return
    subu    v0, t1, t3
    bltzl   v0, @@some              ; below red's
    li      v0, 0
@@some:
    mtc1    v0, f20
    mtc1    t4, f0
    cvt.s.w f20, f20
    cvt.s.w f0, f0
    div.s   f20, f20, f0            ; what is left
    li.s    f0, 1.0
    c.lt.s  f0, f20
    nop
    bc1f    @@fits
    nop
    mov.s   f20, f0
@@fits:

    li      t0, SharpLevel
    lw      v0, SHARP_CLOCK_AT(t0)
    addiu   v0, v0, 1
    sw      v0, SHARP_CLOCK_AT(t0)
    lw      v0, SHARP_LAST_AT(t0)   ; sparks fly when a hit takes some
    sw      t1, SHARP_LAST_AT(t0)
    slt     v0, t1, v0
    beqz    v0, @@no_hit
    li      v0, SHARP_SPARKS
    sw      v0, SHARP_SPARKS_AT(t0)
@@no_hit:

    ; SharpShown follows slowly: the bright part between them is what the hits just took.
    lw      v0, 0(t0)
    lwc1    f21, SHARP_SHOWN_AT(t0)
    beq     v0, s2, @@same
    sw      s2, 0(t0)
    slt     v1, s2, v0
    beqz    v1, @@sharpened
    mov.s   f21, f20
    li      v0, SHARP_FLASH
    b       @@followed
    sw      v0, SHARP_FLASH_AT(t0)
@@same:
    li.s    f0, 0.01                ; more than rounding
    add.s   f0, f0, f21
    c.lt.s  f0, f20
    nop
    bc1t    @@sharpened
    nop
    li.s    f0, 0.94
    sub.s   f21, f21, f20
    mul.s   f21, f21, f0
    add.s   f21, f21, f20
    b       @@followed
    nop
@@sharpened:
    mov.s   f21, f20
    li      v0, SHARP_GLEAM
    sw      v0, SHARP_GLEAM_AT(t0)
    sw      zero, SHARP_FLASH_AT(t0)
@@followed:
    swc1    f21, SHARP_SHOWN_AT(t0)

    li      v0, SharpColours        ; the whole blade in the colour of the sharpness
    sll     v1, s2, 2
    addu    v0, v0, v1
    lw      a0, 0(v0)
    mtc1    zero, f12
    li.s    f13, 1.0
    jal     DrawBlade
    nop
    li      v0, SharpGrooves        ; the line's place: a dark shade of it
    sll     v1, s2, 2
    addu    v0, v0, v1
    lw      a0, 0(v0)
    move    a1, a0
    mtc1    zero, f12
    li.s    f13, 1.0
    li.s    f14, LINE_Y
    li.s    f15, LINE_H
    jal     DrawStreak
    nop
    li      v0, SharpLines          ; what is left: a line in another shade
    sll     v1, s2, 2
    addu    v0, v0, v1
    lw      s2, 0(v0)
    move    a0, s2
    move    a1, s2
    mtc1    zero, f12
    mov.s   f13, f20
    li.s    f14, LINE_Y
    li.s    f15, LINE_H
    jal     DrawStreak
    nop
    li      a0, SHARP_LOST          ; just lost, fading out to the right
    li      a1, SHARP_LOST_END
    mov.s   f12, f20
    mov.s   f13, f21
    li.s    f14, LINE_Y
    li.s    f15, LINE_H
    jal     DrawStreak
    nop
    ; A sheen runs over the blade now and then
    li      t0, SharpLevel
    lw      v0, SHARP_CLOCK_AT(t0)
    li      v1, SHARP_SHEEN_EVERY
    divu    v0, v1
    mfhi    v0
    slti    v1, v0, SHARP_SHEEN
    beqz    v1, @@point
    li      v1, SHARP_SHEEN
    li.s    f16, 1.0
    jal     DrawSheen
    nop

    ; The end of the line pulses
@@point:
    li      t0, SharpLevel
    lw      v0, SHARP_CLOCK_AT(t0)
    andi    v0, v0, 63
    slti    v1, v0, 32
    bnez    v1, @@rising
    li      v1, 63
    subu    v0, v1, v0
@@rising:
    sll     v0, v0, 2               ; 0 to 124
    addiu   v0, v0, 0x50
    sll     v0, v0, 24
    lui     a0, 0x00FF
    ori     a0, a0, 0xFFFF
    or      a1, a0, v0
    li.s    f0, POINT_GLOW
    sub.s   f12, f20, f0
    mov.s   f13, f20
    li.s    f14, LINE_Y
    li.s    f15, LINE_H
    jal     DrawStreak
    nop

    jal     DrawSparks
    nop

    li      t0, SharpLevel
    lw      v0, SHARP_FLASH_AT(t0)
    blez    v0, @@gleam
    addiu   v0, v0, -1
    sw      v0, SHARP_FLASH_AT(t0)
    andi    v1, v0, 15              ; three pulses of the whole blade that fade
    sll     v1, v1, 28
    srl     v1, v1, 1
    lui     v0, 0x00FF
    ori     v0, v0, 0xFFFF
    or      a0, v0, v1
    mtc1    zero, f12
    li.s    f13, 1.0
    jal     DrawBlade
    nop
@@gleam:
    li      t0, SharpLevel
    lw      v0, SHARP_GLEAM_AT(t0)
    blez    v0, @@return
    addiu   v0, v0, -1
    sw      v0, SHARP_GLEAM_AT(t0)
    li      v1, SHARP_GLEAM
    subu    v0, v1, v0
    li.s    f16, 1.0
    jal     DrawSheen
    nop
@@return:
    lwc1    f21, 0x20(sp)
    lwc1    f20, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (v0 of v1 = how far it has come, f16 = where it ends): a soft light on the blade
DrawSheen:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    mtc1    v0, f0
    mtc1    v1, f1
    cvt.s.w f0, f0
    cvt.s.w f1, f1
    div.s   f0, f0, f1
    li.s    f1, 1.0 + 2*SHEEN_HALF
    mul.s   f0, f0, f1
    li.s    f1, SHEEN_HALF
    sub.s   f0, f0, f1              ; its middle
    swc1    f0, 0x18(sp)
    swc1    f16, 0x14(sp)
    lui     a0, 0x00FF
    ori     a0, a0, 0xFFFF
    lui     a1, 0xE0FF
    ori     a1, a1, 0xFFFF
    sub.s   f12, f0, f1
    jal     @@half
    mov.s   f13, f0
    lui     a0, 0xE0FF
    ori     a0, a0, 0xFFFF
    lui     a1, 0x00FF
    ori     a1, a1, 0xFFFF
    lwc1    f12, 0x18(sp)
    li.s    f1, SHEEN_HALF
    add.s   f13, f12, f1
    jal     @@half
    nop
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
@@half:                             ; not past the end
    lwc1    f16, 0x14(sp)
    c.lt.s  f16, f13
    nop
    bc1f    @@draw
    nop
    mov.s   f13, f16
@@draw:
    li.s    f14, BLADE_Y
    li.s    f15, BLADE_H
    j       DrawStreak
    nop

; f20 = where the line ends: sparks that fly from there and fade
DrawSparks:
    li      t0, SharpLevel
    lw      v0, SHARP_SPARKS_AT(t0)
    blez    v0, @@none
    addiu   v0, v0, -1
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      v0, SHARP_SPARKS_AT(t0)
    li      s3, SparkPaths          ; s0 stays the hud: SendPacket needs it
    li      s1, SPARKS
@@spark:
    li      t0, SharpLevel
    lw      v0, SHARP_SPARKS_AT(t0)
    li      v1, SHARP_SPARKS
    subu    v1, v1, v0              ; its age
    mtc1    v1, f0
    cvt.s.w f0, f0
    li.s    f1, LINE_W
    mul.s   f12, f20, f1
    li.s    f1, LINE_X
    add.s   f12, f12, f1
    lwc1    f1, 0(s3)
    mul.s   f1, f1, f0
    add.s   f12, f12, f1            ; x
    lwc1    f1, 4(s3)
    mul.s   f1, f1, f0
    li.s    f14, LINE_Y
    add.s   f14, f14, f1
    li.s    f1, SPARK_FALL
    mul.s   f1, f1, f0
    mul.s   f1, f1, f0
    add.s   f14, f14, f1            ; y
    li      v1, 255 / SHARP_SPARKS
    mult    v0, v1
    mflo    v0
    sll     v0, v0, 24
    lw      a0, 8(s3)
    or      a0, a0, v0
    move    a1, a0
    li.s    f15, 1.0
    jal     DrawQuad
    add.s   f13, f12, f15
    addiu   s1, s1, -1
    bnez    s1, @@spark
    addiu   s3, s3, 12
    lw      s1, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    addiu   sp, sp, 0x20
@@none:
    jr      ra
    nop

; (a0 = colour 0xAABBGGRR, f12 = from, f13 = to; 0 the hilt, 1 the tip): a part of the inside of
; the blade, a rectangle for each of its rows of pixels.
DrawBlade:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    move    t9, a0
    mtc1    zero, f0
    c.lt.s  f12, f0
    nop
    bc1f    @@from
    nop
    mov.s   f12, f0
@@from:
    li.s    f1, BLADE_W
    li.s    f2, BLADE_X
    mul.s   f12, f12, f1
    mul.s   f13, f13, f1
    add.s   f12, f12, f2
    add.s   f13, f13, f2
    li      a0, BLADE_ROWS*8 + 16
    jal     PacketRoom
    nop
    beqz    v0, @@return
    move    t8, v0
    move    t0, v0
    li      t1, BladeEnds
    li      t2, 0
    li      t3, 0                   ; corners
    li.s    f3, BLADE_Y
    li.s    f4, 1.0
@@row:
    lbu     v0, 0(t1)
    mtc1    v0, f5
    cvt.s.w f5, f5
    c.lt.s  f13, f5
    nop
    bc1f    @@end
    nop
    mov.s   f5, f13
@@end:
    c.lt.s  f12, f5
    nop
    bc1f    @@skip
    add.s   f6, f3, f4
    sw      t9, 0(t0)
    swc1    f12, 4(t0)
    swc1    f3, 8(t0)
    sw      zero, 12(t0)
    sw      t9, 16(t0)
    swc1    f5, 20(t0)
    swc1    f6, 24(t0)
    sw      zero, 28(t0)
    addiu   t0, t0, 32
    addiu   t3, t3, 2
@@skip:
    mov.s   f3, f6
    addiu   t2, t2, 1
    slti    v0, t2, BLADE_ROWS
    bnez    v0, @@row
    addiu   t1, t1, 1
    beqz    t3, @@return
    move    a0, t8
    move    a1, t0
    lui     a2, 0x0406              ; rectangles
    jal     SendPacket
    or      a2, a2, t3
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0, a1 = colours of its left and right end, 0xAABBGGRR; f12 = from, f13 = to, 0 the hilt and 1
; the tip; f14 = y, f15 = height): a part of the line in the blade.
DrawStreak:
    mtc1    zero, f0
    c.lt.s  f12, f0
    li.s    f1, 1.0
    bc1f    @@from
    nop
    mov.s   f12, f0
@@from:
    c.lt.s  f1, f13
    nop
    bc1f    @@to
    nop
    mov.s   f13, f1
@@to:
    li.s    f1, LINE_W
    li.s    f2, LINE_X
    mul.s   f12, f12, f1
    mul.s   f13, f13, f1
    add.s   f12, f12, f2
    add.s   f13, f13, f2
; The same with f12 and f13 = x on the screen
DrawQuad:
    c.lt.s  f12, f13
    nop
    bc1f    @@nothing
    nop
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a0, 0x18(sp)
    sw      a1, 0x14(sp)
    jal     PacketRoom
    li      a0, 4*4 + 16
    beqz    v0, @@return
    move    a0, v0
    lw      t0, 0x18(sp)
    lw      t1, 0x14(sp)
    add.s   f15, f14, f15
    sw      t0, 0(a0)
    swc1    f12, 4(a0)
    swc1    f14, 8(a0)
    sw      zero, 12(a0)
    sw      t0, 16(a0)
    swc1    f12, 20(a0)
    swc1    f15, 24(a0)
    sw      zero, 28(a0)
    sw      t1, 32(a0)
    swc1    f13, 36(a0)
    swc1    f14, 40(a0)
    sw      zero, 44(a0)
    sw      t1, 48(a0)
    swc1    f13, 52(a0)
    swc1    f15, 56(a0)
    sw      zero, 60(a0)
    addiu   a1, a0, 64
    li      a2, 0x04040004          ; a strip of 4 corners
    jal     SendPacket
    nop
@@return:
    lw      ra, 0x1C(sp)
    addiu   sp, sp, 0x20
@@nothing:
    jr      ra
    nop

; (a0 = words needed): v0 = where the next packet goes, 0 if the graphics buffer is full
PacketRoom:
    lui     v0, hi(GRAPHICS_PTR)
    lw      a1, lo(GRAPHICS_PTR)(v0)
    lui     v1, 8
    addu    v1, a1, v1
    lw      v0, GRAPHICS_NEXT(v1)
    lw      v1, 4(a1)
    sll     v1, v1, 18
    addu    v1, v1, a1
    addiu   v1, v1, GRAPHICS_NEXT
    subu    v1, v0, v1
    sra     v1, v1, 2               ; words used
    addu    v1, v1, a0
    lui     a0, 1
    sltu    v1, v1, a0
    beqzl   v1, @@return
    li      v0, 0
@@return:
    jr      ra
    nop

; (a0 = corners, a1 = their end, a2 = shape and how many): straight into the graphics buffer, as
; the game's AddPacket does. A corner is a colour of 32 bits and 3 floats, on the screen.
SendPacket:
    lui     v0, 0x1E00              ; no texture
    sw      v0, 0(a1)
    li      v0, 0x50000001          ; colours blend
    sw      v0, 4(a1)
    li      v0, 0x1280019C
    sw      v0, 8(a1)
    srl     v0, a0, 24
    sll     v0, v0, 16
    lui     v1, 0x1000
    or      v0, v0, v1
    sw      v0, 12(a1)              ; where the corners are
    sll     v0, a0, 8
    srl     v0, v0, 8
    lui     v1, 0x0100
    or      v0, v0, v1
    sw      v0, 16(a1)
    sw      a2, 20(a1)
    lui     v0, 0x1000              ; two places for the link to the next packet
    sw      v0, 24(a1)
    lui     v0, 0x0800
    sw      v0, 28(a1)
    lui     v0, hi(GRAPHICS_PTR)
    lw      a0, lo(GRAPHICS_PTR)(v0)
    lui     v1, 8
    addu    v1, a0, v1
    addiu   v0, a1, 32
    sw      v0, GRAPHICS_NEXT(v1)
    li      a2, 8
    j       LinkPacket
    lbu     a3, HUD_LAYER(s0)

.align 4
SharpLevel:     .word 0
                .float 0            ; SHARP_SHOWN_AT
                .word 0, 0          ; SHARP_FLASH_AT, SHARP_GLEAM_AT
                .word 0, 0, 0       ; SHARP_CLOCK_AT, SHARP_LAST_AT, SHARP_SPARKS_AT
SparkPaths:                         ; for each: x and y a frame, colour 0x00BBGGRR
                .float 0.55, -0.75
                .word 0xC8F0FF
                .float -0.35, -0.9
                .word 0x78DCFF
                .float 0.9, -0.3
                .word 0xFFFFFF
                .float -0.7, -0.4
                .word 0x50B4FF
                .float 0.2, -1.1
                .word 0xFFFFFF

SharpColours:   .word 0xD02828E6, 0xD01478F5, 0xD014BEF0, 0xD032B432, 0xD0E6782D, 0xD0E6D2D2
SharpGrooves:   .word 0xFF0A0A5A, 0xFF08305F, 0xFF084B5A, 0xFF0F500F, 0xFF5A280C, 0xFFC8BEBE
SharpLines:     .word 0xFFA0A0FF, 0xFF96D2FF, 0xFFB4FAFF, 0xFFAAFFAA, 0xFFFFDCAA, 0xFF966E64  ; darker in white
BladeEnds:      .byte 101, 100, 99, 97, 95, 92  ; where each row stops, inside the outline
.align 4
