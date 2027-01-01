; The hunters in a hall. Once the game has loaded somebody's figure it hides it (+4 bit 2), sets FIGURE_WAITS to -1 and asks that hunter
; a single time where he stands (message 14). Only the answer (15) shows it. If he was still loading himself, neither comes and he stays
; invisible although his name is in the list. So we ask again each second, and after FIGURE_TRIES show him without an answer: where
; he is comes with other messages too.
FIGURE_WAITS    equ 0x10F0
FIGURE_TRIES    equ 4
FIGURE_EVERY    equ 1000000
ASK_PLACE       equ 14
SendGeneral     equ 0x08880864          ; (network, to whom or 0 for all, kind, data)

; Once a frame while we are online. s1 = network, s2 = save
HallFigures:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s3, 0x14(sp)
    sw      s4, 0x10(sp)
    sw      s5, 0x0C(sp)
    lbu     v0, SAVE_ROOM(s2)
    li      v1, ROOM_HALL
    bne     v0, v1, @@return
    lbu     v0, NETWORK_STATE_(s1)
    addiu   v0, v0, -2
    sltiu   v0, v0, 3
    beqz    v0, @@return
    lui     v0, hi(UNITS_PTR)
    lw      s0, lo(UNITS_PTR)(v0)
    lui     v0, hi(SCENE_PTR)
    lw      s4, lo(SCENE_PTR)(v0)
    lui     v1, 0x0880
    sltu    v0, s0, v1
    bnez    v0, @@return
    sltu    v0, s4, v1
    bnez    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    move    s5, v0
    addiu   s0, s0, 0x10            ; the second place
    addiu   s4, s4, SCENE_HUNTERS + 8
    li      s3, FigureWaits
@@place:
    lw      t0, 0(s0)
    lui     v1, 0x0880
    sltu    v0, t0, v1
    bnez    v0, @@shown
    lui     v1, 0x0A00
    sltu    v0, t0, v1
    beqz    v0, @@shown
    lw      v0, 0(s4)
    lhu     v1, 4(s4)
    or      v0, v0, v1
    beqz    v0, @@shown             ; nobody
    lw      v0, 4(t0)
    andi    v0, v0, 4
    beqz    v0, @@shown
    lw      v0, FIGURE_WAITS(t0)
    li      v1, -1
    bne     v0, v1, @@shown
    lw      v1, 4(s3)
    beqz    v1, @@begins
    lw      v0, 0(s3)
    subu    v0, s5, v0
    li      t1, FIGURE_EVERY
    sltu    v0, v0, t1
    bnez    v0, @@next
    sltiu   v0, v1, FIGURE_TRIES
    beqz    v0, @@show
    li      v0, 1
    move    a0, s1
    li      a1, 0
    li      a2, ASK_PLACE
    jal     SendGeneral
    li      a3, 0
    lw      v1, 4(s3)
@@begins:
    addiu   v1, v1, 1
    sw      v1, 4(s3)
    b       @@next
    sw      s5, 0(s3)
@@show:
    sw      v0, FIGURE_WAITS(t0)    ; the game counts it down and lets him appear
@@shown:
    sw      zero, 4(s3)
@@next:
    addiu   s0, s0, 4
    addiu   s4, s4, 8
    li      v0, FigureWaits + 16
    bne     s3, v0, @@place
    addiu   s3, s3, 8
@@return:
    lw      s5, 0x0C(sp)
    lw      s4, 0x10(sp)
    lw      s3, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
.align 4
FigureWaits:    .word 0, 0, 0, 0, 0, 0  ; for three places: asked last, and how often
