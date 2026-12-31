; The Options screen: one for quests and towns, in place of the game's two. Its tabs hold the
; mod's settings and the game's own options. L and R change the tab.
;
; To add a setting: append an OPT_ number to records.asm and raise SETTING_COUNT, give it an
; entry in Settings and SettingValues below, and read its value from SettingValues where it
; matters. SettingOrder has them as the tabs show them, MENU_ROWS at most in each.
; To add a tab: give it an entry in Tabs, and move the others in the title bar.

.align 4
Settings:                           ; name, help, options, how many, offset in the save or 0
    .word SetHp, SetHpHelp, OffOn
    .halfword 2, 0
    .word SetStatus, SetStatusHelp, OffOn
    .halfword 2, 0
    .word SetParts, SetPartsHelp, OffOn
    .halfword 2, 0
    .word SetDamage, SetDamageHelp, OffOn
    .halfword 2, 0
    .word SetBuildup, SetBuildupHelp, OffOn
    .halfword 2, 0
    .word SetBacking, SetBackingHelp, Strengths
    .halfword 4, 0
    .word SetGameHud, SetGameHudHelp, OnOff
    .halfword 2, 0
    .word SetMap, SetMapHelp, OnOff
    .halfword 2, 0
    .word SetTargeting, SetTargetingHelp, Directions
    .halfword 3, SAVE_TARGETING
    .word SetCamera, SetCameraHelp, Types
    .halfword 2, SAVE_CAMERA_TYPE
    .word SetCameraDir, SetCameraDirHelp, Directions
    .halfword 3, SAVE_CAMERA
    .word SetHall, SetHallHelp, AutoManual
    .halfword 2, 0
    .word SetMeal, SetMealHelp, OffOn
    .halfword 2, 0
    .word SetCats, SetCatsHelp, OffOn
    .halfword 2, 0
    .word SetSpots, SetSpotsHelp, OffOn
    .halfword 2, 0
    .word SetParty, SetPartyHelp, OffOn
    .halfword 2, 0
    .word SetDrops, SetDropsHelp, OffOn
    .halfword 2, 0
    .word SetSharp, SetSharpHelp, OffOn
    .halfword 2, 0
    .word SetQuestTime, SetQuestTimeHelp, OffOn
    .halfword 2, 0
    .word SetSets, SetSetsHelp, OffOn
    .halfword 2, 0
    .word SetTreasure, SetTreasureHelp, OffOn
    .halfword 2, 0
    .word SetFarm, SetFarmHelp, OffOn
    .halfword 2, 0
    .word SetGather, SetGatherHelp, OffOn
    .halfword 2, 0
    .word SetSupply, SetSupplyHelp, OffOn
    .halfword 2, 0
    .word SetCarve, SetCarveHelp, OffOn
    .halfword 2, 0
    .word SetAngle, SetAngleHelp, Views
    .halfword 3, 0
    .word SetHeight, SetHeightHelp, Heights
    .halfword 3, 0
    .word SetMapSize, SetMapSizeHelp, Sizes
    .halfword 3, 0
    .word SetRaw, SetRawHelp, OffOn
    .halfword 2, 0
    .word SetLink, SetLinkHelp, OffOn
    .halfword 2, 0
    .word SetSmooth, SetSmoothHelp, OffOn
    .halfword 2, 0
    .word SetDodge, SetDodgeHelp, Safes
    .halfword 4, 0
.if DEBUG_BUILD
    .word SetDebug, SetDebugHelp, DebugModes
    .halfword 3, 0
.endif

Tabs:                               ; name, x, width, first setting, how many
    .word TabHud
    .halfword 194, 21
    .word 0, 6
    .word TabHunt
    .halfword 231, 28
    .word 18, 6
    .word TabPlay
    .halfword 272, 28
    .word 24, 4
    .word TabView
    .halfword 313, 28
    .word 28, 4 + DEBUG_BUILD
    .word TabGame
    .halfword 354, 28
    .word 6, 6
TabLast:
    .word TabTown
    .halfword 395, 28
    .word 12, 6
SettingOrder:   .byte OPT_HP, OPT_STATUS, OPT_PARTS, OPT_DAMAGE, OPT_BUILDUP, OPT_BACKING
                .byte OPT_GAME_HUD, OPT_MAP, OPT_TARGETING, OPT_CAMERA_TYPE, OPT_CAMERA, OPT_RAW
                .byte OPT_HALL, OPT_MEAL, OPT_CATS, OPT_SPOTS, OPT_FARM, OPT_LINK
                .byte OPT_PARTY, OPT_DROPS, OPT_SHARP, OPT_QUEST_TIME, OPT_SETS, OPT_TREASURE
                .byte OPT_GATHER, OPT_SUPPLY, OPT_CARVE, OPT_DODGE
                .byte OPT_SMOOTH, OPT_ANGLE, OPT_HEIGHT, OPT_MAP_SIZE
.if DEBUG_BUILD
                .byte OPT_DEBUG
.endif
.align 4
CurrentTab:     .word Tabs
OptionRow:      .word 0
OptionsShown:   .word 0             ; frames left without the mod's HUD, which would be in the way

; The file: this mark, then a byte per setting. Those with a place in the save stay 0 here.
SettingsFile:   .ascii "MH1X"
SettingValues:  .byte DEFAULT_HP, DEFAULT_STATUS, DEFAULT_PARTS
                .byte DEFAULT_DAMAGE, DEFAULT_BUILDUP, DEFAULT_BACKING
                .byte 0, 0, 0, 0, 0, DEFAULT_HALL, DEFAULT_MEAL, DEFAULT_CATS
                .byte DEFAULT_SPOTS, DEFAULT_PARTY, DEFAULT_DROPS, DEFAULT_SHARP
                .byte DEFAULT_QUEST_TIME, DEFAULT_SETS, DEFAULT_TREASURE, DEFAULT_FARM
                .byte DEFAULT_GATHER, DEFAULT_SUPPLY, DEFAULT_CARVE, DEFAULT_ANGLE
                .byte DEFAULT_HEIGHT, DEFAULT_MAP_SIZE, DEFAULT_RAW, DEFAULT_LINK, DEFAULT_SMOOTH
                .byte DEFAULT_DODGE
.if DEBUG_BUILD
                .byte 1
.endif
.align 4
SettingsIn:     .fill 4 + SETTING_COUNT
.align 4
SettingsLoaded: .word 0
OffOn:          .word TOff, TOn
OnOff:          .word TOn, TOff     ; the game keeps 0 for on
Strengths:      .word TOff, TLow, TMid, THigh
Directions:     .word TNormal, TReverse1, TReverse2
Types:          .word TType1, TType2
AutoManual:     .word TAuto, TManual
Views:          .word TNormal, TWide, TWider
Heights:        .word TLow, TNormal, THigh
Sizes:          .word TNormal, TMedium, TSmall
Safes:          .word TNormal, TLonger, TLong, TAuto

; In the game's window format: its place, text size, colour and style; rows; the chosen row's
; colour and place; the title's place. It is told of one row, so that it draws no lines.
OptionsWindow:
    .halfword WIN_X, WIN_Y, WIN_W, WIN_H
    .byte 14, 14, C_WHITE, 3
    .halfword ROWS_X, ROWS_Y, ROWS_STEP, 1
    .word 0, 0x8000C040
    .halfword WIN_X + 8, ROWS_Y - 3, WIN_W - 16, ROWS_STEP - 2, ROWS_X, WIN_Y + 10

SettingsPath:   .asciiz "ms0:/PSP/SAVEDATA/MHF1X.BIN"
.align 4

; Reads the file, the first time only. A missing or foreign one leaves the defaults.
LoadSettings:
    li      v1, SettingsLoaded
    lw      v0, 0(v1)
    bnez    v0, @@quick
    li      v0, 1
    sw      v0, 0(v1)
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    li      a0, SettingsPath
    li      a1, 1                   ; read
    jal     IoOpen
    li      a2, 0
    bltz    v0, @@return
    move    s0, v0
    move    a0, s0
    li      a1, SettingsIn
    jal     IoRead
    li      a2, 4 + SETTING_COUNT
    sw      v0, 0x10(sp)
    jal     IoClose
    move    a0, s0
    lw      t0, 0x10(sp)            ; an older version's file is shorter
    li      t1, SettingsIn
    li      t2, SettingsFile
    lw      v0, 0(t1)
    lw      v1, 0(t2)
    li      t3, Settings
    bne     v0, v1, @@return
    nop
@@next:
    addiu   t0, t0, -1
    slti    v0, t0, 4
    bnez    v0, @@return
    lbu     v0, 4(t1)
    lbu     v1, SET_COUNT(t3)
    sltu    v1, v0, v1
    beqz    v1, @@skip              ; not one of its options
    nop
    sb      v0, 4(t2)
@@skip:
    addiu   t1, t1, 1
    addiu   t2, t2, 1
    b       @@next
    addiu   t3, t3, SET_SIZE
@@return:
    jal     SetAngles
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    addiu   sp, sp, 0x20
@@quick:
    jr      ra
    nop

SaveSettings:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    li      a0, SettingsPath
    li      a1, 0x602               ; write, create, truncate
    jal     IoOpen
    li      a2, 0x1FF
    bltz    v0, @@return
    move    s0, v0
    move    a0, s0
    li      a1, SettingsFile
    jal     IoWrite
    li      a2, 4 + SETTING_COUNT
    jal     IoClose
    move    a0, s0
@@return:
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a2 = sound)
MenuSound:
    lui     v0, hi(SOUNDS_PTR)
    lw      a0, lo(SOUNDS_PTR)(v0)
    li      a1, 6
    li      a3, 0
    li      t0, 0
    li      t1, 0
    li      t2, 0
    j       PlaySound
    li      t3, 0

; (a0 = place in SettingOrder): v0 = where its value is, v1 = its entry in Settings.
FindSetting:
    li      v0, SettingOrder
    addu    v0, v0, a0
    lbu     a0, 0(v0)
    sll     v1, a0, 4
    li      v0, Settings
    addu    v1, v1, v0
    lhu     t0, SET_SAVE(v1)
    li      v0, SettingValues
    beqz    t0, @@return
    addu    v0, v0, a0
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    addu    v0, v0, t0
@@return:
    jr      ra
    nop

; (a0 = hud, a1 = buttons)
OptionsInput:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    move    s2, a0
    move    s0, a1
    li      t0, CurrentTab
    lw      s1, 0(t0)
    andi    v0, s0, BUTTON_R
    bnez    v0, @@next_tab
    andi    v0, s0, BUTTON_L
    beqz    v0, @@same_tab
    nop
    li      v0, Tabs
    bne     s1, v0, @@set_tab
    addiu   s1, s1, -TAB_SIZE
    li      s1, TabLast
    b       @@set_tab
    nop
@@next_tab:
    li      v0, TabLast
    bne     s1, v0, @@set_tab
    addiu   s1, s1, TAB_SIZE
    li      s1, Tabs
@@set_tab:
    li      t0, CurrentTab
    sw      s1, 0(t0)
    li      t0, OptionRow
    sw      zero, 0(t0)
    jal     MenuSound
    li      a2, 0x11
    b       @@return
    nop
@@same_tab:
    li      a1, OptionRow
    move    a0, s2
    move    a2, s0
    jal     MoveRow
    lw      a3, TAB_COUNT(s1)
    andi    v0, s0, BUTTON_X | BUTTON_SIDES
    beqz    v0, @@return
    nop

    ; X and right take the next option, left the one before
    li      t0, OptionRow
    lbu     t0, 0(t0)
    lw      a0, TAB_FIRST(s1)
    jal     FindSetting
    addu    a0, a0, t0
    move    t0, v0
    lbu     t1, SET_COUNT(v1)
    lhu     s1, SET_SAVE(v1)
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

; Quests. (a0 = hud, a1 = buttons): v0 = those left for the menu, circle and START.
QuestOptionsInput:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     OptionsInput
    sw      a1, 0x08(sp)
    lw      v0, 0x08(sp)
    lw      ra, 0x0C(sp)
    andi    v0, v0, 0x2008
    jr      ra
    addiu   sp, sp, 0x10

; Towns: jumped to in the middle of the menu's function, s0 = buttons, s2 = hud.
TownOptionsInput:
    move    a0, s2
    jal     OptionsInput
    move    a1, s0
    j       TOWN_INPUT_DONE
    nop

; (a0 = hud). In the function: s0 = hud, s1 = font, s2 = tab.
DrawOptions:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      s4, 0x28(sp)
    sw      s5, 0x24(sp)
    sw      s6, 0x20(sp)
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
    li      v0, CurrentTab
    lw      s2, 0(v0)
    li      v0, OptionRow
    lbu     a3, 0(v0)
    li      a1, OptionsWindow
    li      a2, ModTitle
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0

    ; Tabs, in the title bar
    li      a1, 172
    li      a2, WIN_Y + 10
    li      a3, TextL
    jal     DrawColoured
    li      t4, C_WHITE
    li      a1, 434
    li      a2, WIN_Y + 10
    li      a3, TextR
    jal     DrawColoured
    li      t4, C_WHITE
    li      s3, Tabs
@@tab:
    bne     s3, s2, @@tab_name
    li      t4, C_GREY
    lhu     a1, TAB_X(s3)
    addiu   a1, a1, -6
    lhu     a3, TAB_WIDTH(s3)
    addiu   a3, a3, 12
    li      a2, WIN_Y + 8
    li      t0, 16
    li      t1, 0
    li      t2, 128
    li      t3, 48
    jal     FillRect
    move    a0, s0
    li      t4, C_WHITE
@@tab_name:
    lhu     a1, TAB_X(s3)
    li      a2, WIN_Y + 10
    jal     DrawColoured
    lw      a3, TAB_NAME(s3)
    li      v0, TabLast
    bne     s3, v0, @@tab
    addiu   s3, s3, TAB_SIZE

    ; The table: a line under each row, and one between the names and the options
    li      s3, 0
    li      s4, ROWS_Y
@@row:
    li      a1, WIN_X + 8
    addiu   a2, s4, ROWS_STEP - 5
    li      a3, WIN_W - 16
    jal     DrawLine
    li      t0, 1
    lw      a0, TAB_FIRST(s2)
    jal     FindSetting
    addu    a0, a0, s3
    move    s6, v1
    lbu     t0, 0(v0)
    lbu     v0, SET_COUNT(v1)
    sltu    v0, t0, v0
    bnez    v0, @@known
    nop
    li      t0, 0
@@known:
    sll     t0, t0, 2
    lw      v0, SET_OPTIONS(s6)
    addu    v0, v0, t0
    lw      s5, 0(v0)
    li      a1, ROWS_X
    move    a2, s4
    lw      a3, SET_NAME(s6)
    jal     DrawColoured
    li      t4, C_WHITE
    li      a1, OPTION_CENTRE*2     ; centred: 7 pixels a letter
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
    jal     DrawColoured
    move    a3, s5
    li      v0, OptionRow
    lbu     v0, 0(v0)
    bne     v0, s3, @@row_done
    li      a1, OPTION_CENTRE - 72
    addiu   a2, s4, -2
    li      a3, 132
    li      t0, 0xF0
    li      t1, 0xE0
    li      t2, 0x40
    li      t3, 0xF0
    jal     DrawArrows
    move    a0, s0
    li      a1, ROWS_X              ; its help, under the table
    li      a2, ROWS_Y + MENU_ROWS*ROWS_STEP + 2
    lw      a3, SET_HELP(s6)
    jal     DrawColoured
    li      t4, C_WHITE
@@row_done:
    lw      v0, TAB_COUNT(s2)
    addiu   s3, s3, 1
    bne     s3, v0, @@row
    addiu   s4, s4, ROWS_STEP

    li      a1, OPTION_LINE
    li      a2, ROWS_Y - 3
    addiu   t0, s4, 1 - ROWS_Y      ; as long as the table
    jal     DrawLine
    li      a3, 1
    li      a1, WIN_X + 8
    li      a2, KEYS_Y - 4
    li      a3, WIN_W - 16
    jal     DrawLine
    li      t0, 1
    li      a1, ROWS_X
    li      a2, KEYS_Y
    li      a3, TextKeys
    jal     DrawColoured
    li      t4, C_WHITE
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

; (a1 = x, a2 = y, a3 = text, t4 = colour), s1 = font. Draws buttons too, 14 pixels wide.
DrawColoured:
    sb      t4, FONT_STYLE+2(s1)
    sh      a1, FONT_X(s1)
    sh      a2, FONT_Y(s1)
    move    a0, s1
    j       DrawTextCodes
    move    a1, a3

; (a1 = x, a2 = y, a3 = w, t0 = h), s0 = hud
DrawLine:
    li      t1, 0x80
    li      t2, 0x80
    li      t3, 0x80
    j       FillRect
    move    a0, s0

; (a0 = texts, a1 = id): v0 = a text of the START menu or its help box. The game has a name
; for the Options screen in quests and another in towns.
QuestTextHook:
    li      v1, TEXT_QUEST_OPTIONS
    beq     a1, v1, OurName
    li      v1, TEXT_QUEST_OPTIONS_HELP
    beq     a1, v1, OurHelp
    nop
    j       GetText
    nop
TownTextHook:
    li      v1, TEXT_TOWN_OPTIONS
    beq     a1, v1, OurName
    li      v1, TEXT_TOWN_OPTIONS_HELP
    beq     a1, v1, OurHelp
    nop
    j       GetLobbyText
    nop
OurName:
    li      v0, ModName
    jr      ra
    nop
OurHelp:
    li      v0, ModHelp
    jr      ra
    nop
