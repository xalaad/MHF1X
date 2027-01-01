; The ways to the action ring and the spots on the map (gather.asm), which are only there once ExtraState is -1.

.org GAPS + 67*512
.area GAP_SIZE
; (a0 = hunter)
RingGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@none
    nop
    j       RingDraw
    nop
@@none:
    jr      ra
    nop

; In DrawMap, once the map is there and before the hunters: (a0 = save): v0 = which map it is.
; There, s5 = hud, s4 = x, s3 = y, f26 = size
MapGate:
    move    a1, s4
    move    a2, s3
    li      v0, MAP_ICON                ; the icons shrink less than the map: they have to be readable
    mtc1    v0, f0
    cvt.s.w f0, f0
    mul.s   f0, f0, f26
    trunc.w.s f0, f0
    mfc1    a3, f0
    addiu   a3, a3, MAP_ICON_LEAST
    mov.s   f12, f26
    mtc1    zero, f13
    mtc1    zero, f14
    lui     v0, 0x447A                  ; float 1000: all of it
    mtc1    v0, f15
    b       MapBoth
    move    t0, s5

; The same in the map that was zoomed in: s3 = hud, f27 = x, s2 = y, f25, f24 = what is at the left and upper end, f20 = how much
ZoomGate:
    trunc.w.s f0, f27
    mfc1    a1, f0
    move    a2, s2
    li      a3, MAP_ICON_ZOOMED
    lui     v0, 0x40A0                  ; float 5, as in the game
    mtc1    v0, f12
    mov.s   f13, f25
    mov.s   f14, f24
    mov.s   f15, f20
    move    t0, s3
MapBoth:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lbu     v0, SAVE_MAP(a0)
    sw      v0, 0x08(sp)
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@return
    nop
    li      v0, SettingValues
    lbu     v0, OPT_NODES(v0)
    beqz    v0, @@return
    nop
    jal     MapSpots
    move    a0, t0
@@return:
    lw      v0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
.endarea

.org GAPS + 68*512
.area GAP_SIZE
; In place of the call that draws a town's room, before SpotsDraw: (a0 = the drawing lists)
FarmGate:
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    beqz    v0, @@spots
    nop
    lbu     v0, SAVE_ROOM(v0)
    li      v1, ROOM_FARM
    bne     v0, v1, @@spots
    nop
    li      v1, ExtraState
    lw      v1, 0(v1)
    bgez    v1, @@spots
    nop
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     FarmRing
    sw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
@@spots:
    j       SpotsDraw
    nop
.endarea
