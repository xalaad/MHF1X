; The ways from the game's hunt to small.asm, which is in the extra memory.

.org GAPS + 61*512
.area GAP_SIZE
; (a0 = unit)
LeaderGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       SmallTick
    nop
@@game:
    j       MonsterLeader
    nop

; (8, kind, size, 0, message), s4 = unit
SendGate:
    lw      v0, UNIT_FLAGS(s4)
    lui     v1, hi(SMALL_SEEN)
    and     v0, v0, v1
    bnez    v0, @@small
    nop
    j       SendInQuest
    nop
@@small:
    jr      ra                      ; SmallTick tells it when it starts
    nop

; (a0 = save), s1 = unit that has just lost its last health. v0 = the area we are in, or none if another one leads this
; small monster: that one decides if it dies, and tells
LastHitGate:
    lw      v0, UNIT_FLAGS(s1)
    lui     v1, hi(SMALL_SEEN)
    and     v0, v0, v1
    beqz    v0, @@game
    nop
    lbu     v0, UNIT_MINE(s1)
    bnez    v0, @@game
    nop
    jr      ra
    li      v0, 0xFF
@@game:
    j       OwnArea
    nop
.endarea
