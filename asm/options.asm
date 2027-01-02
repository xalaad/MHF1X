; The Options screen itself, in the extra memory: the groups on the left, the settings of the chosen one on the right.
; The tables of the settings and their file are in settings.asm.
OPT_SIDE_X      equ (WIN_X + 8)
OPT_SIDE_W      equ 76
OPT_SIDE_STEP   equ 19
OPT_NAME_X      equ 214
OPT_ROWS_X      equ 206
OPT_ROWS_W      equ (WIN_X + WIN_W - 13 - OPT_ROWS_X) ; the scroll bar is beside them
OPT_CENTRE      equ 401                 ; of the chosen option
OPT_SIDES       equ 7                   ; groups that fit, as MENU_ROWS settings do. With more the lists scroll
TITLE_SHIFT     equ ((480 - WIN_W)/2 - WIN_X) ; from its place in the game, beside the menu, to the middle
GROUPS_SHOWN    equ 8                   ; entries in Groups

; (a0 = hud, a1 = buttons)
OptionsInput:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    move    s2, a0
    move    s0, a1
    li      t0, CurrentGroup
    lw      s1, 0(t0)
    andi    v0, s0, BUTTON_R
    bnez    v0, @@next_group
    andi    v0, s0, BUTTON_L
    beqz    v0, @@same_group
    nop
    li      v0, Groups
    bne     s1, v0, @@set_group
    addiu   s1, s1, -GROUP_SIZE
    li      s1, GroupLast
    b       @@set_group
    nop
@@next_group:
    li      v0, GroupLast
    bne     s1, v0, @@set_group
    addiu   s1, s1, GROUP_SIZE
    li      s1, Groups
@@set_group:
    li      t0, CurrentGroup
    sw      s1, 0(t0)
    li      t0, OptionRow
    sw      zero, 0(t0)
    jal     MenuSound
    li      a2, 0x11
    b       @@return
    nop
@@same_group:
    li      a1, OptionRow
    move    a0, s2
    move    a2, s0
    jal     MoveRow
    lhu     a3, GROUP_COUNT(s1)
    andi    v0, s0, BUTTON_X | BUTTON_SIDES | BUTTON_SQUARE
    beqz    v0, @@return
    nop
    li      t0, OptionRow
    lbu     t0, 0(t0)
    lhu     a0, GROUP_FIRST(s1)
    jal     FindSetting
    addu    a0, a0, t0
    move    t0, v0
    lbu     t1, SET_COUNT(v1)
    lhu     s1, SET_SAVE(v1)
    andi    v0, s0, BUTTON_X | BUTTON_SIDES
    bnez    v0, @@change
    nop
    li      v0, SettingDefaults     ; square: as the mod came
    addu    v0, v0, a0
    b       @@set
    lbu     v0, 0(v0)

    ; X and right take the next option, left the one before
@@change:
    lbu     v0, 0(t0)
    andi    v1, s0, BUTTON_LEFT
    bnez    v1, @@previous
    nop
    addiu   v0, v0, 1
    sltu    v1, v0, t1
    bnez    v1, @@set
    nop
    b       @@set
    li      v0, 0
@@previous:
    bnez    v0, @@set
    addiu   v0, v0, -1
    addiu   v0, t1, -1
@@set:
    beqz    s1, @@ours
    sb      v0, 0(t0)
    lui     v0, hi(SAVE_PTR)        ; the game works with copies of those in the save
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v1, SAVE_TARGETING(v0)
    sb      v1, HUD_TARGETING(s2)
    lbu     v1, SAVE_CAMERA_TYPE(v0)
    sb      v1, HUD_CAMERA_TYPE(s2)
    lbu     v1, SAVE_CAMERA(v0)
    b       @@sound
    sb      v1, HUD_CAMERA(s2)
@@ours:
    jal     SaveSettings
    nop
    jal     SetAngles
    nop
@@sound:
    jal     MenuSound
    li      a2, 0x17
@@return:
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = hud). In the function: s0 = hud, s1 = font, s2 = group.
OptionsDraw:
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
    jal     LoadSettings
    move    s0, a0
    li      v1, OptionsShown
    li      v0, 2
    sw      v0, 0(v1)
    lw      v0, HUD_FLAGS(s0)       ; the help is in the window, not in the game's box
    li      v1, ~HUD_SHOW_HELP
    and     v0, v0, v1
    sw      v0, HUD_FLAGS(s0)
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    li      v0, CurrentGroup
    lw      s2, 0(v0)
    li      v0, OptionRow
    lbu     a0, 0(v0)
    lhu     a1, GROUP_COUNT(s2)
    jal     FirstShown
    li      a2, MENU_ROWS
    sw      v0, 0x14(sp)
    li      v1, OptionRow
    lbu     a3, 0(v1)
    subu    a3, a3, v0
    li      a1, OptionsWindow
    li      v0, OptionsShift
    lw      v0, 0(v0)
    beqz    v0, @@window
    nop
    li      a1, TitleWindow
@@window:
    li      a2, ModTitle
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a1, OPT_NAME_X          ; what the group is about, in the title bar
    li      a2, WIN_Y + 10
    lw      a3, GROUP_ABOUT(s2)
    jal     OptText
    li      t4, C_WHITE

    ; The groups
    li      v0, Groups
    subu    a0, s2, v0
    li      v1, GROUP_SIZE
    divu    a0, v1
    mflo    a0
    li      a1, GROUPS_SHOWN
    jal     FirstShown
    li      a2, OPT_SIDES
    sw      v0, 0x18(sp)
    li      v1, GROUP_SIZE
    mult    v0, v1
    mflo    v0
    li      s3, Groups
    addu    s3, s3, v0
    li      s4, ROWS_Y
@@group:
    bne     s3, s2, @@group_name
    li      t4, C_GREY
    li      a1, OPT_SIDE_X
    addiu   a2, s4, -2
    li      a3, OPT_SIDE_W
    li      t0, OPT_SIDE_STEP - 1
    li      t1, 0
    li      t2, 104
    li      t3, 40
    jal     OptFill
    move    a0, s0
    li      a1, OPT_SIDE_X
    addiu   a2, s4, -2
    li      a3, 3
    li      t0, OPT_SIDE_STEP - 1
    li      t1, 0xF0
    li      t2, 0xE0
    li      t3, 0x40
    jal     OptFill
    move    a0, s0
    li      t4, C_WHITE
@@group_name:
    li      a1, OPT_SIDE_X + 9
    move    a2, s4
    jal     OptText
    lw      a3, GROUP_NAME(s3)
    addiu   s4, s4, OPT_SIDE_STEP
    li      v0, GroupLast
    beq     s3, v0, @@groups_done
    addiu   s3, s3, GROUP_SIZE
    li      v0, ROWS_Y + OPT_SIDES*OPT_SIDE_STEP
    bne     s4, v0, @@group
    nop
@@groups_done:
    lw      a0, 0x18(sp)
    li      a1, GROUPS_SHOWN
    li      a2, OPT_SIDES
    jal     DrawScroll
    li      a3, OPT_ROWS_X - 5      ; the line between the two lists

    ; Its settings
    lw      s3, 0x14(sp)
    li      s4, ROWS_Y
@@row:
    li      a1, OPT_ROWS_X
    addiu   a2, s4, ROWS_STEP - 4
    li      a3, OPT_ROWS_W
    jal     OptLine
    li      t0, 1
    lhu     a0, GROUP_FIRST(s2)
    jal     FindSetting
    addu    a0, a0, s3
    move    s6, v1
    lbu     s7, 0(v0)
    lbu     v0, SET_COUNT(v1)
    sltu    v0, s7, v0
    beqzl   v0, @@known
    li      s7, 0
@@known:
    li      v0, SettingDefaults     ; a mark beside those that were changed
    addu    v0, v0, a0
    lbu     v0, 0(v0)
    beq     v0, s7, @@name
    li      a1, OPT_ROWS_X + 1
    addiu   a2, s4, 5
    li      a3, 3
    li      t0, 3
    li      t1, 0xF0
    li      t2, 0xA0
    li      t3, 0x30
    jal     OptFill
    move    a0, s0
@@name:
    sll     t0, s7, 2
    lw      v0, SET_OPTIONS(s6)
    addu    v0, v0, t0
    lw      s5, 0(v0)
    li      a1, OPT_NAME_X
    move    a2, s4
    lw      a3, SET_NAME(s6)
    jal     OptText
    li      t4, C_WHITE
    li      a1, OPT_CENTRE*2        ; centred: 7 pixels a letter
    move    v1, s5
@@length:
    lbu     v0, 0(v1)
    beqz    v0, @@measured
    addiu   v1, v1, 1
    b       @@length
    addiu   a1, a1, -7
@@measured:
    srl     a1, a1, 1
    li      v0, TOff
    bne     s5, v0, @@option
    li      t4, C_YELLOW
    li      t4, C_GREY
@@option:
    move    a2, s4
    jal     OptText
    move    a3, s5

    ; One small bar for each option, the chosen one is lit
    lbu     s5, SET_COUNT(s6)
    sll     v0, s5, 2
    addu    v0, v0, s5
    li      v1, OPT_CENTRE + 1
    subu    v1, v1, v0
    sw      v1, 0x10(sp)
@@bar:
    lw      a1, 0x10(sp)
    addiu   v0, a1, 10
    sw      v0, 0x10(sp)
    addiu   a2, s4, 15
    li      a3, 7
    li      t0, 2
    li      t1, 0x50
    li      t2, 0x50
    bnez    s7, @@dark
    li      t3, 0x50
    li      t1, 0xF0
    li      t2, 0xE0
    li      t3, 0x40
@@dark:
    jal     OptFill
    move    a0, s0
    addiu   s5, s5, -1
    bnez    s5, @@bar
    addiu   s7, s7, -1

    li      v0, OptionRow
    lbu     v0, 0(v0)
    bne     v0, s3, @@row_done
    li      a1, OPT_CENTRE - 45     ; so that the longest name has room
    addiu   a2, s4, -2
    li      a3, 78
    li      t0, 0xF0
    li      t1, 0xE0
    li      t2, 0x40
    li      t3, 0xF0
    jal     OptArrows
    move    a0, s0
    li      a1, ROWS_X              ; its help, under the table
    li      a2, ROWS_Y + MENU_ROWS*ROWS_STEP + 2
    lw      a3, SET_HELP(s6)
    jal     OptText
    li      t4, C_WHITE
@@row_done:
    lhu     v0, GROUP_COUNT(s2)
    addiu   s3, s3, 1
    beq     s3, v0, @@rows_done
    addiu   s4, s4, ROWS_STEP
    li      v0, ROWS_Y + MENU_ROWS*ROWS_STEP
    bne     s4, v0, @@row
    nop
@@rows_done:
    lw      a0, 0x14(sp)
    lhu     a1, GROUP_COUNT(s2)
    li      a2, MENU_ROWS
    sltu    v0, a2, a1
    beqz    v0, @@all_shown
    nop
    jal     DrawScroll
    li      a3, OPT_ROWS_X + OPT_ROWS_W + 2
@@all_shown:

    li      a1, WIN_X + 8
    li      a2, ROWS_Y + MENU_ROWS*ROWS_STEP - 2
    li      a3, WIN_W - 16
    jal     OptLine
    li      t0, 1
    li      a1, WIN_X + 8
    li      a2, KEYS_Y - 4
    li      a3, WIN_W - 16
    jal     OptLine
    li      t0, 1
    li      a1, ROWS_X
    li      a2, KEYS_Y
    li      a3, KeysOptions
    jal     OptText
    li      t4, C_WHITE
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

; (a0 = chosen, a1 = how many, a2 = how many fit): v0 = the first one shown, so that the chosen one is in the middle
FirstShown:
    srl     v0, a2, 1
    subu    v0, a0, v0
    bltzl   v0, @@low
    li      v0, 0
@@low:
    subu    v1, a1, a2
    bltzl   v1, @@high
    li      v1, 0
@@high:
    sltu    t0, v1, v0
    bnezl   t0, @@return
    move    v0, v1
@@return:
    jr      ra
    nop

; (a0 = first one shown, a1 = how many, a2 = how many fit, a3 = x): a scroll bar as high as the lists. s0 = hud
SCROLL_Y        equ (ROWS_Y - 3)
SCROLL_H        equ (MENU_ROWS*ROWS_STEP)
DrawScroll:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a3, 0x10(sp)
    li      t0, SCROLL_H
    mult    a0, t0
    mflo    v0
    divu    v0, a1
    mflo    v0
    sw      v0, 0x14(sp)            ; what is before it
    mult    a2, t0
    mflo    v0
    divu    v0, a1
    mflo    v0
    sw      v0, 0x18(sp)            ; and its height
    move    a0, s0
    move    a1, a3
    li      a2, SCROLL_Y
    li      a3, 3
    li      t1, 0x48
    li      t2, 0x58
    jal     OptFill
    li      t3, 0x50
    move    a0, s0
    lw      a1, 0x10(sp)
    lw      a2, 0x14(sp)
    addiu   a2, a2, SCROLL_Y
    li      a3, 3
    lw      t0, 0x18(sp)
    li      t1, 0xF0
    li      t2, 0xE0
    jal     OptFill
    li      t3, 0x40
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The same as without Opt, but so much to the side as OptionsShift says: on the title the window is in the middle
OptFill:
    li      v0, OptionsShift
    lw      v0, 0(v0)
    j       FillRect
    addu    a1, a1, v0
OptText:
    li      v0, OptionsShift
    lw      v0, 0(v0)
    j       DrawColoured
    addu    a1, a1, v0
OptLine:
    li      v0, OptionsShift
    lw      v0, 0(v0)
    j       DrawLine
    addu    a1, a1, v0
OptArrows:
    li      v0, OptionsShift
    lw      v0, 0(v0)
    j       DrawArrows
    addu    a1, a1, v0

; In the game's window format: its place, text size, colour and style; rows; the chosen row's
; colour and place; the title's place. It is told of one row, so that it draws no lines.
.align 4
OptionsWindow:
    .halfword WIN_X, WIN_Y, WIN_W, WIN_H
    .byte 14, 14, C_WHITE, 3
    .halfword ROWS_X, ROWS_Y, ROWS_STEP, 1
    .word 0, 0x8000C040
    .halfword OPT_ROWS_X, ROWS_Y - 3, OPT_ROWS_W, ROWS_STEP - 2, ROWS_X, WIN_Y + 10
TitleWindow:
    .halfword WIN_X + TITLE_SHIFT, WIN_Y, WIN_W, WIN_H
    .byte 14, 14, C_WHITE, 3
    .halfword ROWS_X + TITLE_SHIFT, ROWS_Y, ROWS_STEP, 1
    .word 0, 0x8000C040
    .halfword OPT_ROWS_X + TITLE_SHIFT, ROWS_Y - 3, OPT_ROWS_W, ROWS_STEP - 2, ROWS_X + TITLE_SHIFT, WIN_Y + 10
OptionsShift:   .word 0

.align 4
Groups:                                 ; name, what it is about, first place in SettingOrder, how many
    .word GroupMonster, AboutMonster
    .halfword 0, 6
    .word GroupDisplay, AboutDisplay
    .halfword 6, 7
    .word GroupCamera, AboutCamera
    .halfword 13, 6
    .word GroupControls, AboutControls
    .halfword 19, 3
    .word GroupItems, AboutItems
    .halfword 22, 5
    .word GroupOnline, AboutOnline
    .halfword 27, 4
    .word GroupTown, AboutTown
    .halfword 31, 6
GroupLast:
    .word GroupSystem, AboutSystem
    .halfword 37, 4 + DEBUG_BUILD
CurrentGroup:   .word Groups
OptionRow:      .word 0

; Names: 8 letters at most, what they are about: 34
GroupMonster:   .asciiz "Monster"
AboutMonster:   .asciiz "What you see of monsters"
GroupDisplay:   .asciiz "Display"
AboutDisplay:   .asciiz "The rest of the screen in quests"
GroupCamera:    .asciiz "Camera"
AboutCamera:    .asciiz "How you see the hunt"
GroupControls:  .asciiz "Controls"
AboutControls:  .asciiz "How your hunter answers"
GroupItems:     .asciiz "Items"
AboutItems:     .asciiz "Combining, gathering and carving"
GroupOnline:    .asciiz "Online"
AboutOnline:    .asciiz "Halls, quests and other hunters"
GroupTown:      .asciiz "Town"
AboutTown:      .asciiz "Village, hall, kitchen and farm"
GroupSystem:    .asciiz "System"
AboutSystem:    .asciiz "The game as a whole"
KeysOptions:    .asciiz "~B04~B05 Group  ~B01 Change  ~B03 Default  ~B00 Back"

; The newer settings; names have 20 letters at most
SetBuffer:      .asciiz "Input Buffer"
SetBufferHelp:  .ascii "An attack or roll pressed too early comes as", 10, "soon as it can: within 0.2, 0.33 or 0.5 s.", 0
SetDistance:    .asciiz "Camera Distance"
SetDistanceHelp: .ascii "How far the camera stays behind you. Walls", 10, "still bring it closer.", 0
SetTurn:        .asciiz "Turn Speed"
SetTurnHelp:    .asciiz "How fast the camera turns left and right."
SetCombine:     .asciiz "Quick Combine"
SetCombineHelp: .ascii "Hold L, press R, let go of L: makes one, or", 10, "all until the items are used up.", 0
SetRing:        .asciiz "Action Ring"
SetRingHelp:    .ascii "Shows what you can do where you stand, and", 10, "a ring that fills until you get the item.", 0
SetNodes:       .asciiz "Map Spots"
SetNodesHelp:   .ascii "Gathering, mining, bugs and fishing on the", 10, "map. Gray: nothing is left there.", 0
SetConfirm:     .asciiz "Confirm Button"
SetConfirmHelp: .ascii "Yes, OK, talking and doors, as in the", 10, "Japanese game. Attacks and rolls stay.", 0
TCross:         .asciiz "X"
TCircle:        .asciiz "O (Japan)"
TOne:           .asciiz "One"
TAll:           .asciiz "All"
TShort:         .asciiz "Short"
TClose:         .asciiz "Close"
TFar:           .asciiz "Far"
TFarther:       .asciiz "Farther"
TSlow:          .asciiz "Slow"
TFast:          .asciiz "Fast"
TFaster:        .asciiz "Faster"
.align 4
Makes:          .word TOne, TAll
Confirms:       .word TCross, TCircle
Buffers:        .word TOff, TShort, TNormal, TLong
Distances:      .word TClose, TNormal, TFar, TFarther
Speeds:         .word TSlow, TNormal, TFast, TFaster
