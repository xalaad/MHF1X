; The Options of the game's title menu: a row of ours above theirs, which opens the Options screen of the mod (options.asm), the same one
; as in towns and quests. The game's rows are 0 to 7. While ours is chosen the game has none, and sees no buttons.
; The ways here are in title_gate.asm.

TITLE_ROW       equ 0x1C                ; in the game's task: the row, and what it is doing
TITLE_STATE     equ 0x18
TITLE_ROWS      equ 2                   ; its state while the rows can be used
TITLE_Y         equ 52                  ; the game's first row is at 70
TITLE_X         equ 60
TITLE_LAST      equ 7                   ; Exit

; (s0 = task): v1 = the buttons that the game gets
TitleInput:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lui     v0, hi(PRESSED)
    lw      t0, lo(PRESSED)(v0)
    lui     v0, hi(REPEATED)
    lw      t1, lo(REPEATED)(v0)
    andi    t1, t1, BUTTON_UP | BUTTON_DOWN | BUTTON_SIDES
    or      a1, t0, t1                  ; the directions again and again while held
    li      t2, TitleChosen
    lw      v0, 0(t2)
    beqz    v0, @@theirs
    addiu   v0, v0, -1
    bnez    v0, @@open
    andi    v1, a1, BUTTON_X
    bnez    v1, @@opens
    andi    v1, a1, BUTTON_CIRCLE | BUTTON_UP
    bnez    v1, @@leave
    li      v0, TITLE_LAST
    andi    v1, a1, BUTTON_DOWN
    beqz    v1, @@none
    li      v0, 0
@@leave:
    sw      v0, TITLE_ROW(s0)
    b       @@moved
    sw      zero, 0(t2)

@@theirs:
    lw      v0, TITLE_ROW(s0)
    beqz    v0, @@edge
    andi    v1, a1, BUTTON_UP           ; up from the first and down from the last one lead to ours
    li      v1, TITLE_LAST
    bne     v0, v1, @@game
    andi    v1, a1, BUTTON_DOWN
@@edge:
    beqz    v1, @@game
    li      v0, -1
    sw      v0, TITLE_ROW(s0)
    li      v0, 1
    sw      v0, 0(t2)
@@moved:
    jal     @@sound
    li      a2, 0x72
    b       @@none
    nop

@@opens:
    li      v0, 2
    sw      v0, 0(t2)
    jal     LoadSettings
    nop
    b       @@done
    nop
@@open:
    andi    v1, a1, BUTTON_CIRCLE | BUTTON_START
    beqz    v1, @@window
    li      v0, 1
    sw      v0, 0(t2)
@@done:
    jal     MenuSound
    li      a2, 0x14
    b       @@none
    nop
@@window:
    lui     v0, hi(HUD_PTR)
    jal     OptionsInput
    lw      a0, lo(HUD_PTR)(v0)
@@none:
    lui     v0, hi(PRESSED)
    sw      zero, lo(PRESSED)(v0)
    lui     v0, hi(REPEATED)
    sw      zero, lo(REPEATED)(v0)
    li      t0, 0
@@game:
    lw      ra, 0x0C(sp)
    move    v1, t0
    jr      ra
    addiu   sp, sp, 0x10
@@sound:                                ; the one of the game's rows here: (a2 = which)
    lui     v0, hi(SOUNDS_PTR)
    lw      a0, lo(SOUNDS_PTR)(v0)
    li      a1, 0
    li      a3, 0
    li      t0, 0
    li      t1, 0
    li      t2, 0
    j       PlaySound
    li      t3, 0

; In place of the game's: (a0 = task)
TitleDraw:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    li      t2, TitleChosen
    lw      v0, TITLE_STATE(a0)
    li      v1, TITLE_ROWS
    bnel    v0, v1, @@shown             ; it comes or goes: ours is closed
    sw      zero, 0(t2)
@@shown:
    lw      v0, 0(t2)
    li      v1, 2
    bne     v0, v1, @@rows
    li      t1, TITLE_SHIFT
    li      t0, OptionsShift
    sw      t1, 0(t0)
    lui     v0, hi(HUD_PTR)
    jal     OptionsDraw
    lw      a0, lo(HUD_PTR)(v0)
    li      t0, OptionsShift
    b       @@return
    sw      zero, 0(t0)
@@rows:
    jal     TitleRows
    nop
    lui     v0, hi(FONT_PTR)
    lw      a0, lo(FONT_PTR)(v0)
    li      a1, 0x18
    jal     TitleFont
    li      a2, 0x0C
    lui     v0, hi(FONT_PTR)
    lw      a0, lo(FONT_PTR)(v0)
    li      t0, TitleName
    li      v0, TitleChosen
    lw      v0, 0(v0)
    li      a3, 0
    bnezl   v0, @@colour
    li      a3, 0x0B
@@colour:
    li      a1, TITLE_X
    jal     TitleText
    li      a2, TITLE_Y
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

    nop                                 ; keeps what is behind it off a round address, which armips gets stuck on
    nop
    nop
    nop
.align 4
TitleChosen:    .word 0                 ; 0 = one of the game's rows, 1 = ours, 2 = its screen is open
TitleName:      .asciiz "MHF1X OPTIONS"
.align 4
