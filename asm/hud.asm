; The per-frame hook and the drawing helpers shared by the other files.

; In the HUD drawing functions: s0 = hud, s1 = font.
HudHook:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      s4, 0x28(sp)
    sw      s5, 0x24(sp)
    sw      s6, 0x20(sp)
    sw      s7, 0x1C(sp)
    jal     DrawHudItemBar
    move    s0, a0

    jal     LoadSettings
    nop
    lw      s7, HUD_HUNTER(s0)
    beqz    s7, @@return
    nop
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    beqz    s1, @@return
    nop
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x10(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x14(sp)

    jal     LoadColours
    nop
    li      t0, SettingValues       ; the game forgets these two after each quest
    lbu     v0, OPT_GAME_HUD(t0)
    sb      v0, HUD_GAME_HUD(s0)
    lbu     v0, OPT_MAP(t0)
    jal     BarMapGate              ; v0 = 1 also while quick combine needs the map's place
    move    a0, s7
    sb      v0, HUD_MAP(s0)
    jal     KeepQuestTime
    nop

.if DEBUG_BUILD
    jal     DebugTick
    nop
.endif
    li      t0, OptionsShown
    lw      v0, 0(t0)
    addiu   v1, v0, -1
    bgtzl   v0, @@drawn
    sw      v1, 0(t0)

    jal     DrawPanel
    move    a0, s7
    jal     DrawPops
    move    a0, s7
    jal     RingGate
    move    a0, s7
    jal     DrawParty
    nop
    jal     DrawSharpness
    nop
.if DEBUG_BUILD
    jal     DebugShow
    nop
.endif
@@drawn:
    jal     ToastGate
    move    a0, s0
    jal     ScreensInQuest
    nop

    lw      v0, 0x10(sp)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 0x14(sp)
    sb      v0, FONT_LINE(s1)
@@return:
    lw      s7, 0x1C(sp)
    lw      s6, 0x20(sp)
    lw      s5, 0x24(sp)
    lw      s4, 0x28(sp)
    lw      s3, 0x2C(sp)
    lw      s2, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; s1 = font: the mod's own text colours. The game clears them when it loads a town or a quest.
LoadColours:
    li      t0, CustomColours
    addiu   t1, s1, FONT_PALETTE + C_CUSTOM*4
    li      t2, CUSTOM_COLOURS
@@colour:
    lw      v0, 0(t0)
    sw      v0, 0(t1)
    addiu   t0, t0, 4
    addiu   t2, t2, -1
    bnez    t2, @@colour
    addiu   t1, t1, 4
    jr      ra
    nop

; (a0 = width, a1 = height): text size. Keeps all but v0.
SetTextSize:
    sb      a0, FONT_STYLE(s1)
    sb      a1, FONT_STYLE+1(s1)
    jr      ra
    sb      a1, FONT_LINE(s1)

; (a1 = x, a2 = y, a3 = format, t0..t2 = its values, t4 = colour): text with a shadow.
DrawShadowed:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      a1, 0x28(sp)
    sw      a2, 0x24(sp)
    sw      a3, 0x20(sp)
    sw      t0, 0x1C(sp)
    sw      t1, 0x18(sp)
    sw      t2, 0x14(sp)
    sw      t4, 0x10(sp)
    li      v0, C_BLACK
    sb      v0, FONT_STYLE+2(s1)
    addiu   a1, a1, 1
    addiu   a2, a2, 1
    jal     DrawText
    move    a0, s1
    lw      v0, 0x10(sp)
    sb      v0, FONT_STYLE+2(s1)
    lw      a1, 0x28(sp)
    lw      a2, 0x24(sp)
    lw      a3, 0x20(sp)
    lw      t0, 0x1C(sp)
    lw      t1, 0x18(sp)
    lw      t2, 0x14(sp)
    jal     DrawText
    move    a0, s1
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a1 = x, a2 = y, a3 = w, t0 = h): a dark see-through plate.
DrawPlate:
    li      v0, SettingValues
    lbu     v0, OPT_BACKING(v0)
    beqz    v0, @@none
    nop
    li      v1, PlateAlphas
    addu    v0, v0, v1
    lbu     v0, 0(v0)
    sll     v0, v0, 12              ; 4 bits each of alpha, blue, green, red
    addiu   sp, sp, -0x60
    sw      ra, 0x5C(sp)
    sll     a2, a2, 16              ; the packet's corners: colour, x << 16; y, depth 0
    srl     a2, a2, 16
    addu    t1, a1, a3
    addu    t2, a2, t0
    sll     a1, a1, 16
    sll     t1, t1, 16
    or      a1, a1, v0
    or      t1, t1, v0
    sw      a1, 0x18(sp)
    sw      a2, 0x1C(sp)
    sw      t1, 0x20(sp)
    sw      t2, 0x24(sp)
    jal     NewRect
    addiu   a0, sp, 0x10
    li      v0, 0x12800118          ; like FillRect's vertices, but with 4 bits of alpha
    sw      v0, 0x30(sp)
    lui     v0, hi(GRAPHICS_PTR)
    lw      a0, lo(GRAPHICS_PTR)(v0)
    lbu     a2, HUD_LAYER(s0)
    jal     AddPacket
    addiu   a1, sp, 0x10
    lw      ra, 0x5C(sp)
    jr      ra
    addiu   sp, sp, 0x60
@@none:
    jr      ra
    nop

; (a0 = value): v0 = its number of digits. Changes v1, a0.
CountDigits:
    li      v0, 1
@@next:
    sltiu   v1, a0, 10
    bnez    v1, @@done
    li      v1, 10
    divu    a0, v1
    mflo    a0
    b       @@next
    addiu   v0, v0, 1
@@done:
    jr      ra
    nop
