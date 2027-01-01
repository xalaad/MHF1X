; How long nothing can hit the player at the start of a dodge. The game counts it down in UNIT_SAFE, once a
; frame of its logic, so it is the same with 60 FPS on or off. The three dodges start it at 6; right after that
; each comes by here. Getting up after a fall has times of its own, which stay.

; In place of calls with a0 = hunter. Keeps the values of the call.
DodgeRoll:
    li      t9, DODGE_1_NEXT
    b       DodgeSafe
    li      t8, 1
DodgeSecond:
    li      t9, DODGE_2_NEXT
    b       DodgeSafe
    li      t8, 2
DodgeThird:
    li      t9, DODGE_3_NEXT
    li      t8, 3
DodgeSafe:
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lhu     v1, UNIT_PLACE(a0)
    lbu     v0, SAVE_OWN_PLACE(v0)
    bne     v0, v1, @@go            ; another hunter: their own game decides
    nop
.if DEBUG_BUILD
    li      v0, DebugKind
    sw      t8, 0(v0)
    addiu   sp, sp, -0x30
    sw      ra, 0x1C(sp)
    sw      t9, 0x18(sp)
    sw      a0, 0x14(sp)
    sw      a1, 0x10(sp)
    sw      a2, 0x0C(sp)
    sw      a3, 0x08(sp)
    sw      t0, 0x20(sp)
    sw      t1, 0x24(sp)
    sw      t2, 0x28(sp)
    sw      t3, 0x2C(sp)
    jal     DebugLag
    li      a0, LAG_DODGE
    lw      t3, 0x2C(sp)
    lw      t2, 0x28(sp)
    lw      t1, 0x24(sp)
    lw      t0, 0x20(sp)
    lw      a3, 0x08(sp)
    lw      a2, 0x0C(sp)
    lw      a1, 0x10(sp)
    lw      a0, 0x14(sp)
    lw      t9, 0x18(sp)
    lw      ra, 0x1C(sp)
    addiu   sp, sp, 0x30
.endif
    move    t8, ra
    jal     DodgeSteps
    nop
    move    ra, t8
    sh      v0, UNIT_SAFE(a0)
@@go:
    jr      t9
    nop

; v0 = how many steps of the game's logic, 30 a second. Changes v1 only.
DodgeSteps:
    li      v1, SettingValues
    lbu     v0, OPT_DODGE(v1)
    sltiu   v0, v0, DODGE_AUTO
    bnez    v0, @@chosen
    lbu     v0, OPT_DODGE(v1)
    lbu     v0, OPT_SMOOTH(v1)      ; the game's own at 30 FPS, the longest at 60
    sll     v0, v0, 1
@@chosen:
    li      v1, DodgeFrames
    addu    v1, v1, v0
    jr      ra
    lbu     v0, 0(v1)

DodgeFrames:    .byte 6, 8, 10      ; in the order of Safes: 0.2, 0.27 and 0.33 seconds. The roll lasts 32
.align 4

.if DEBUG_BUILD

; The ways to debug.asm, which is in the extra memory
DebugTick:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@none
    nop
    j       DebugFrame
    nop
@@none:
    jr      ra
    nop

DebugShow:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@none
    nop
    j       DebugDraw
    nop
@@none:
    jr      ra
    nop

; How long a button takes: (a0 = LAG_..., what just happened)
DebugLag:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@none
    nop
    j       DebugEvent
    nop
@@none:
    jr      ra
    nop

SetDebug:       .asciiz "Movement Table"
SetDebugHelp:   .ascii "Test build only: what you and the monster do,", 10, "in frames. The log is MHF1XLOG.CSV.", 0
TTable:         .asciiz "Table"
TTableLog:      .asciiz "Table, log"
.align 4
DebugModes:     .word TOff, TTable, TTableLog

.endif
