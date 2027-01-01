; The ways to quick combine (combine.asm), which is only there once ExtraState is -1.

.org GAPS + 66*512
.area GAP_SIZE
; In place of the call that gives the player's hunter the buttons, once a step: (a0 = hunter)
ButtonsGate:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     GiveBuffered
    sw      a0, 0x08(sp)
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@none
    nop
    jal     CombineButtons
    lw      a0, 0x08(sp)
@@none:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In place of a step of the item bar: (a0 = hunter)
BarStepGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       CombineStep
    nop
@@game:
    j       BarStep
    nop

; In place of the calls that start the bar's slide when another place was chosen: (a0 = hunter), and (a0 = hud, a1 = hunter,
; a2 = place) for whether that can be used
BarPlaceGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       CombinePlace
    nop
@@game:
    jr      ra
    lhu     v0, HUNTER_ITEM_PLACE(a0)
BarUsableGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       CombineUsable
    nop
@@game:
    j       BarUsable
    nop

; In place of the drawing of the bar: (a0 = hud)
BarDrawGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       CombineDraw
    nop
@@game:
    j       BarDraw
    nop

; (a0 = hunter, v0 = 1 if the map is off): v0 = 1 if it is off or the results stand there
BarMapGate:
    li      t0, ExtraState
    lw      t0, 0(t0)
    bgez    t0, @@return
    nop
    li      t0, Combine
    lw      v1, 0(t0)               ; CB_ON
    lw      t1, HUNTER_BARS(a0)
    and     v1, v1, t1
    or      v0, v0, v1
@@return:
    jr      ra
    nop

; In place of the two calls for the name in the bar: (a0 = texts, a1 = item)
BarNameGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       CombineName
    nop
@@game:
    j       GetItemName
    nop
.endarea
