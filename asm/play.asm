; How it plays: holding the button to gather, supplies without a wait, time to carve, the camera, the size
; of the map, the attack of weapons, and what the original only unlocks by a link to Monster Hunter 2 on PS2.

; In place of the test for circle while the hunter kneels to gather. (a0 = hunter, a1 = pressed)
HoldGather:
    li      v0, SettingValues
    lbu     v0, OPT_GATHER(v0)
    beqz    v0, @@test
    andi    v0, a1, BUTTON_SQUARE   ; stands up: that comes first
    bnez    v0, @@test
    nop
    lw      a1, HUNTER_HELD(a0)
@@test:
    j       CirclePressed
    nop

; In place of the call that starts taking a supply. (a1 = hunter): how long it takes is already set
FastSupply:
    li      v0, SettingValues
    lbu     v0, OPT_SUPPLY(v0)
    beqz    v0, @@start
    li      v0, 1
    sb      v0, HUNTER_WAIT(a1)
@@start:
    j       StartSupply
    nop

; In place of the call that gets the text about the last minute, after the time was set.
; s2 = quest. Not with others: their games end the quest after a minute.
CarveTime:
    li      v0, SettingValues
    lbu     v0, OPT_CARVE(v0)
    beqz    v0, @@text
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    li      v1, 4
    li      t0, 0
@@hunter:
    lbu     t1, SAVE_PLACE_USED(v0)
    sltu    t1, zero, t1
    addu    t0, t0, t1
    addiu   v1, v1, -1
    bnez    v1, @@hunter
    addiu   v0, v0, 44
    sltiu   t0, t0, 2
    beqz    t0, @@text
    nop
    li      v0, QUEST_FILE          ; its first goal: u16 kind, s16 monster
    lw      v1, 0x10(v0)
    addu    v0, v0, v1
    lhu     v1, 8(v0)
    li      t0, GOAL_HUNT
    bne     v1, t0, @@text          ; for a delivery it is an item
    lh      v0, 0x0A(v0)
    li      v1, CarveLong
@@monster:
    lbu     t0, 0(v1)
    beqz    t0, @@text
    addiu   v1, v1, 1
    bne     t0, v0, @@monster
    nop
    li      v0, CARVE_FRAMES
    sw      v0, QUEST_TIMER(s2)
@@text:
    j       GetText
    nop

; In place of the camera's own first height. s0 = camera
CameraStart:
    li      v1, SettingValues
    lbu     v1, OPT_HEIGHT(v1)
    subu    v1, zero, v1
    addiu   v1, v1, 4               ; the game's: 0 from above to 4 near the ground, 3 at first
    jr      ra
    sb      v1, CAMERA_HEIGHT(s0)

; The camera's angles, which the game's code reads from here. After the settings are read or changed
SetAngles:
    li      v0, SettingValues
    lbu     v0, OPT_ANGLE(v0)
    sll     v0, v0, 3
    li      v1, Angles
    addu    v1, v1, v0
    li      v0, AngleNow
    lw      t0, 0(v1)
    sw      t0, 0(v0)
    lw      t0, 4(v1)
    jr      ra
    sw      t0, 4(v0)

; In place of the call that draws the map. (a1 = x, a2 = y, f12 = size): it stays in its corner
MapSize:
    li      v0, SettingValues
    lbu     v0, OPT_MAP_SIZE(v0)
    beqz    v0, @@draw
    sll     v0, v0, 3
    li      v1, MapSizes - 8
    addu    v1, v1, v0
    lwc1    f12, 0(v1)
    lw      v0, 4(v1)
    addu    a1, a1, v0
@@draw:
    j       DrawMap
    nop

; In place of the calls that write the attack of a weapon: (font, x, y, format, attack). The game
; multiplies it by a number for each kind of weapon; behind it comes the one it calculates with.
AttackDetail:
    lbu     v1, 0x4C(sp)            ; kind
    li      v0, ATTACK_FACTORS
    sll     v1, v1, 2
    addu    v1, v1, v0
    lw      v1, 0(v1)
    b       AttackText
    li      v0, RAW_SIZE
AttackStatus:
    lw      v1, 0(s2)
    b       AttackText
    li      v0, RAW_NARROW
AttackCard:
    lw      v1, 0(s4)
    li      v0, RAW_NARROW
AttackText:                         ; v0 = width of the true one's letters, v1 = the kind's number
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      a1, 0x10(sp)
    sw      a2, 0x14(sp)
    sw      t0, 0x18(sp)
    sw      v1, 0x1C(sp)
    sw      v0, 0x24(sp)
    jal     DrawText
    move    s0, a0
    li      v0, SettingValues
    lbu     v0, OPT_RAW(v0)
    beqz    v0, @@return
    lw      t0, 0x18(sp)
    beqz    t0, @@return
    lw      v1, 0x1C(sp)
    li      v0, 100
    mult    t0, v0
    mflo    t0
    addu    t0, t0, v1              ; rounded up, as the game rounded down
    addiu   t0, t0, -1
    divu    t0, v1
    mflo    t0
    lw      v0, FONT_STYLE(s0)
    sw      v0, 0x20(sp)
    andi    v0, v0, 0xFF
    sll     v0, v0, 1               ; 4 digits, half as wide as high
    lw      a1, 0x10(sp)
    addu    a1, a1, v0
    addiu   a1, a1, RAW_DX
    lw      a2, 0x14(sp)
    addiu   a2, a2, RAW_DY
    lw      v0, 0x24(sp)
    sb      v0, FONT_STYLE(s0)
    li      v0, RAW_SIZE
    sb      v0, FONT_STYLE+1(s0)
    li      v0, C_GREY
    sb      v0, FONT_STYLE+2(s0)
    li      a3, FormatRaw
    jal     DrawText
    move    a0, s0
    lw      v0, 0x20(sp)
    sw      v0, FONT_STYLE(s0)
@@return:
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; Jumped to at the end of what the game does when a quest is left: it has just taken back the gift, the
; bigger shop and the wandering cook, which came with each link.
LinkBonus:
    li      v0, SettingValues
    lbu     v0, OPT_LINK(v0)
    bnez    v0, @@ours
    nop
    jr      ra
    nop
@@ours:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    lui     v0, hi(SAVE_PTR)
    lw      s0, lo(SAVE_PTR)(v0)
    lw      s1, SAVE_LINK(s0)
    ori     s1, s1, LINK_FARM | LINK_GEAR_1
    move    a0, s0
    jal     QuestDone
    li      a1, QUEST_GEAR_2
    andi    v0, v0, 0xFF
    beqz    v0, @@gear_3
    move    a0, s0
    ori     s1, s1, LINK_GEAR_2
@@gear_3:
    jal     QuestDone
    li      a1, QUEST_GEAR_3
    andi    v0, v0, 0xFF
    beqz    v0, @@luck
    lui     v0, hi(RANDOM_PTR)
    ori     s1, s1, LINK_GEAR_3
@@luck:
    lui     v0, hi(RANDOM_PTR)
    lw      a0, lo(RANDOM_PTR)(v0)
    jal     Random
    li      a1, 1
    andi    v1, v0, 3               ; 1 in 4
    bnez    v1, @@cook
    andi    v1, v0, 7 << 2          ; 1 in 8
    ori     s1, s1, LINK_SHOP
@@cook:
    bnez    v1, @@gift
    lw      v1, SAVE_KITCHEN(s0)
    beqz    v1, @@gift
    nop
    ori     s1, s1, LINK_COOK
@@gift:
    andi    v1, v0, 7 << 5
    bnez    v1, @@done
    lw      v0, SAVE_LINKS(s0)      ; how many there were: the gift depends on it
    ori     s1, s1, LINK_GIFT
    addiu   v0, v0, 1
    slti    v1, v0, 28
    bnez    v1, @@count
    nop
    li      v0, 13
@@count:
    sw      v0, SAVE_LINKS(s0)
@@done:
    sw      s1, SAVE_LINK(s0)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

Angles:         .word 0x3F5F66F3, 0x3F75BE0B    ; 50 degrees and, from above, 55: the game's
                .word 0x3F80ADFD, 0x3F860A92    ; 57.6 and 60
                .word 0x3F91361E, 0x3F95ADF0    ; 65 and 67
AngleNow:       .word 0x3F5F66F3, 0x3F75BE0B
MapSizes:       .float 0.8                      ; and to the right, of 152 pixels
                .word 30
                .float 0.65
                .word 53
CarveLong:      .byte 2, 7, 0x24, 0x32, 0       ; Fatalis, Lao-Shan Lung, Crimson Fatalis, Ashen Lao-Shan Lung
FormatRaw:      .asciiz "(%d)"
.align 4
