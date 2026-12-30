; The time a quest took, under the money on the screen that ends it.

; Every frame of a quest: the clock runs on after the end, so the time is only taken before it.
; s0 = hud
KeepQuestTime:
    addiu   sp, sp, -0x10
    sw      ra, 0xC(sp)
    lui     v0, hi(QUEST_PTR)
    lw      a0, lo(QUEST_PTR)(v0)
    beqz    a0, @@return
    nop
    jal     QuestEnded
    li      a1, 1
    bnez    v0, @@return
    lw      v1, HUD_TIME_ALL(s0)
    blez    v1, @@return
    lw      v0, HUD_TIME_LEFT(s0)
    subu    v0, v1, v0
    li      v1, QuestTime
    sw      v0, 0(v1)
@@return:
    lw      ra, 0xC(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In place of the call that writes the total reward: (a0 = screen, a1 = y, a2 = text)
ResultHook:
    li      v0, SettingValues
    lbu     v0, OPT_QUEST_TIME(v0)
    bnez    v0, @@ours
    nop
    j       ResultLine
    nop
@@ours:
    addiu   sp, sp, -0x60
    sw      ra, 0x5C(sp)
    sw      s0, 0x58(sp)
    move    s0, a0
    jal     ResultLine
    li      a1, RESULT_MONEY_Y      ; a little higher, for the line under it
    li      v0, QuestTime
    lw      v0, 0(v0)
    bgtz    v0, @@time
    li      v1, 30
    li      v0, 0
@@time:
    divu    v0, v1
    mflo    v0
    li      v1, 60
    divu    v0, v1
    mflo    a2
    mfhi    a3
    li      a1, FormatQuestTime
    jal     Sprintf
    addiu   a0, sp, 0x10
    lui     v0, hi(FONT_PTR)
    lw      a0, lo(FONT_PTR)(v0)
    jal     SetTextColour
    li      a1, C_YELLOW
    move    a0, s0
    li      a1, RESULT_TIME_Y
    jal     ResultLine
    addiu   a2, sp, 0x10
    lui     v0, hi(FONT_PTR)
    lw      a0, lo(FONT_PTR)(v0)
    jal     SetTextColour
    li      a1, C_WHITE
    lw      s0, 0x58(sp)
    lw      ra, 0x5C(sp)
    jr      ra
    addiu   sp, sp, 0x60

FormatQuestTime: .ascii "Quest Time  :%5d'%02d", 0x22, 0
.align 4
QuestTime:      .word 0
