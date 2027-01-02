; In place of the game's own choice between triangle, circle and both, once a step: (a0 = hunter). As both together are a move of
; their own, a press waits for the other button. The game waits two steps and forgets a button let go in the second one; here it
; is one step, and a press always counts. One from the buffer has waited already.

.org GAPS + 80*512
.area GAP_SIZE
PressDecide:
    lw      t1, HUNTER_HELD+4(a0)
    andi    t1, t1, BUFFER_BOTH
    li      t0, BufferKept
    lw      v0, 12(t0)
    bne     v0, a0, @@pressed
    lw      v1, 0(t0)
    andi    v1, v1, BUFFER_BOTH
    bnez    v1, @@decided
    or      v1, v1, t1
@@pressed:
    lw      v0, HUNTER_WAITS(a0)
    bnez    v0, @@waited
    lw      t2, HUNTER_HELD(a0)
    beqz    t1, @@set
    li      v0, 0
    andi    t2, t2, BUFFER_BOTH
    li      v1, BUFFER_BOTH
    beq     t2, v1, @@decided
    li      v0, 1
    sw      t1, HUNTER_WAITED(a0)
    sw      v0, HUNTER_WAITS(a0)
    jr      ra
    sw      zero, HUNTER_DECIDED(a0)
@@waited:
    lw      v1, HUNTER_WAITED(a0)
    or      v1, v1, t1
@@decided:
    srl     v0, v1, 13                  ; 1 = circle, 2 = triangle, 3 = both
    andi    v0, v0, 1
    srl     v1, v1, 11
    andi    v1, v1, 2
    or      v0, v0, v1
@@set:
    sw      zero, HUNTER_WAITS(a0)
    jr      ra
    sw      v0, HUNTER_DECIDED(a0)
.endarea
