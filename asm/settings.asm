; The mod's settings and the game's own options, their file, and the ways to the Options screen (options.asm), which is
; one for quests and towns, in place of the game's two.
;
; To add a setting: append an OPT_ number to records.asm and raise SETTING_COUNT, give it an
; entry in Settings and SettingValues below, and read its value from SettingValues where it
; matters. SettingOrder has them as the groups show them.
; To add a group: give it an entry in Groups (options.asm) and raise GROUPS_SHOWN. Both lists scroll when they are longer.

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
    .word SetShare, SetShareHelp, OffOn
    .halfword 2, 0
    .word SetNotice, SetNoticeHelp, OffOn
    .halfword 2, 0
    .word SetBuffer, SetBufferHelp, Buffers
    .halfword 4, 0
    .word SetDistance, SetDistanceHelp, Distances
    .halfword 4, 0
    .word SetTurn, SetTurnHelp, Speeds
    .halfword 4, 0
    .word SetCombine, SetCombineHelp, Makes
    .halfword 2, 0
    .word SetRing, SetRingHelp, OffOn
    .halfword 2, 0
    .word SetNodes, SetNodesHelp, OffOn
    .halfword 2, 0
    .word SetConfirm, SetConfirmHelp, Confirms
    .halfword 2, 0
.if DEBUG_BUILD
    .word SetDebug, SetDebugHelp, DebugModes
    .halfword 3, 0
.endif

SettingOrder:   .byte OPT_HP, OPT_STATUS, OPT_PARTS, OPT_DAMAGE, OPT_BUILDUP, OPT_BACKING
                .byte OPT_GAME_HUD, OPT_MAP, OPT_MAP_SIZE, OPT_NODES, OPT_SHARP, OPT_QUEST_TIME, OPT_RAW
                .byte OPT_DISTANCE, OPT_ANGLE, OPT_HEIGHT, OPT_TURN, OPT_CAMERA_TYPE, OPT_CAMERA
                .byte OPT_BUFFER, OPT_DODGE, OPT_TARGETING
                .byte OPT_COMBINE, OPT_RING, OPT_GATHER, OPT_SUPPLY, OPT_CARVE
                .byte OPT_HALL, OPT_SHARE, OPT_NOTICE, OPT_PARTY
                .byte OPT_SPOTS, OPT_SETS, OPT_FARM, OPT_MEAL, OPT_CATS, OPT_TREASURE
                .byte OPT_SMOOTH, OPT_DROPS, OPT_LINK
.if DEBUG_BUILD
                .byte OPT_DEBUG
.endif
                .byte OPT_CONFIRM
.align 4
OptionsShown:   .word 0             ; frames left without the mod's HUD, which would be in the way

; The file: this mark, then a byte per setting. Those with a place in the save stay 0 here.
; The patchers of the website and of MHX look for SETTINGS_SIGN on the disc and can write other values behind it, and a stamp. With a
; stamp that the file does not have yet, the file is from before that choice, and is not read. The next change in the game writes it anew.
SETTINGS_ROOM   equ 60                  ; how many there can ever be
SettingsSign:   .ascii "SETS"
SettingsFile:   .ascii "MH1X"
SettingValues:  .byte DEFAULT_HP, DEFAULT_STATUS, DEFAULT_PARTS
                .byte DEFAULT_DAMAGE, DEFAULT_BUILDUP, DEFAULT_BACKING
                .byte 0, 0, 0, 0, 0, DEFAULT_HALL, DEFAULT_MEAL, DEFAULT_CATS
                .byte DEFAULT_SPOTS, DEFAULT_PARTY, DEFAULT_DROPS, DEFAULT_SHARP
                .byte DEFAULT_QUEST_TIME, DEFAULT_SETS, DEFAULT_TREASURE, DEFAULT_FARM
                .byte DEFAULT_GATHER, DEFAULT_SUPPLY, DEFAULT_CARVE, DEFAULT_ANGLE
                .byte DEFAULT_HEIGHT, DEFAULT_MAP_SIZE, DEFAULT_RAW, DEFAULT_LINK, DEFAULT_SMOOTH
                .byte DEFAULT_DODGE, DEFAULT_SHARE, DEFAULT_NOTICE
                .byte DEFAULT_BUFFER, DISTANCE_GAME, DEFAULT_TURN, DEFAULT_COMBINE, DEFAULT_RING, DEFAULT_NODES, DEFAULT_CONFIRM
.if DEBUG_BUILD
                .byte 1
.endif
                .fill SETTINGS_ROOM - SETTING_COUNT, 0xFF
SettingsStamp:  .word 0
SETTINGS_BYTES  equ (4 + SETTINGS_ROOM + 4)
SettingDefaults: .fill SETTING_COUNT        ; as they were before the file was read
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

SettingsPath:   .asciiz "ms0:/PSP/SAVEDATA/MHF1X.BIN"
.align 4

; Reads the file, the first time only. A missing or foreign one leaves the defaults.
LoadSettings:
    li      v1, SettingsLoaded
    lw      v0, 0(v1)
    bnez    v0, @@quick
    li      v0, 1
    sw      v0, 0(v1)
    addiu   sp, sp, -0x70
    sw      ra, 0x6C(sp)
    sw      s0, 0x68(sp)
    sw      zero, 0x10 + 4 + SETTINGS_ROOM(sp)
    li      a0, SettingDefaults
    li      a1, SettingValues
    jal     CopyBytes
    li      a2, SETTING_COUNT
    li      a0, SettingsPath
    li      a1, 1                   ; read
    jal     IoOpen
    li      a2, 0
    bltz    v0, @@return
    move    s0, v0
    move    a0, s0
    addiu   a1, sp, 0x10
    jal     IoRead
    li      a2, SETTINGS_BYTES
    sw      v0, 0x60(sp)
    jal     IoClose
    move    a0, s0
    lw      t0, 0x60(sp)            ; an older version's file is shorter
    addiu   t1, sp, 0x10
    li      t2, SettingsFile
    lw      v0, 0(t1)
    lw      v1, 0(t2)
    li      t3, Settings
    bne     v0, v1, @@return
    nop
    li      v1, SettingsStamp
    lw      v1, 0(v1)
    beqz    v1, @@stamped
    lw      v0, 4 + SETTINGS_ROOM(t1)   ; 0 in a shorter file
    bne     v0, v1, @@return
@@stamped:
    slti    v0, t0, 4 + SETTING_COUNT + 1
    beqzl   v0, @@next
    li      t0, 4 + SETTING_COUNT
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
    lw      s0, 0x68(sp)
    lw      ra, 0x6C(sp)
    addiu   sp, sp, 0x70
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
    li      a2, SETTINGS_BYTES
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

; (a0 = place in SettingOrder): a0 = which, v0 = where its value is, v1 = its entry in Settings.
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

; Quests. (a0 = hud, a1 = buttons): v0 = those left for the menu, circle and START.
QuestOptionsInput:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     OptionsButtons
    sw      a1, 0x08(sp)
    lw      v0, 0x08(sp)
    lw      ra, 0x0C(sp)
    andi    v0, v0, 0x2008
    jr      ra
    addiu   sp, sp, 0x10

; Towns: jumped to in the middle of the menu's function, s0 = buttons, s2 = hud.
TownOptionsInput:
    move    a0, s2
    jal     OptionsButtons
    move    a1, s0
    j       TOWN_INPUT_DONE
    nop

; The ways to the screen in the extra memory. Without that there is none
OptionsButtons:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, OptionsNone
    nop
    j       OptionsInput
    nop
DrawOptions:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, OptionsNone
    nop
    j       OptionsDraw
    nop
OptionsNone:
    jr      ra
    nop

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
