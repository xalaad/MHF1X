; 60 FPS: the game's logic stays at 30 a second, and the mod draws a picture in between.
;
; The game keeps two drawing lists. Every second refresh it starts the graphics chip on the finished one and
; fills the other. Everything that moves is in the list as a world matrix (camera and place in one) or a bone
; matrix. So the finished list is drawn twice: at the first refresh with every matrix halfway between the last
; frame and this one, and at the second with its own. No value of the game changes: hits, timers, saves and
; online play stay as they are.
;
; The matrices of each list are kept as records at the end of its own buffer, which the game never fills.
; Everything is in gaps of the table of letters.

.org GAPS + 17*512
.area GAP_SIZE
.align 4
Smooth:                             ; the variables
SmoothFront:    .word 0             ; the picture buffer on the screen, or to come next
SmoothState:    .word 0             ; 1 the picture in between is drawn, 2 it is finished, 3 the frame itself is drawn
SmoothRest:     .word 0
SmoothCounts:   .word 0, 0          ; records per list, 0 = none
SmoothUsed:     .word 0             ; bytes of the finished list, with what is before it
S_STATE         equ 4
S_REST          equ 8
S_COUNTS        equ 12
S_USED          equ 20

; In place of ShowPicture: (a0 = object)
SmoothShow:
    li      a0, SmoothFront - GFX_LIST
    j       ShowPicture
    nop

; In place of the start of the list that clears the next picture buffer: (a0 = list, chosen by the game)
SmoothClear:
    lui     v0, hi(GFX_PTR)
    lw      v1, lo(GFX_PTR)(v0)
    beqz    v1, @@none              ; the game is starting
    nop
    li      v0, GFX_END
    addu    v0, v0, v1
    lw      v0, 0(v0)               ; the end of the finished list
    subu    v0, v0, v1
    ext     v0, v0, 0, 18
    li      v1, SmoothUsed
    sw      v0, 0(v1)
@@none:
    li      v0, SmoothFront
    lw      v0, 0(v0)
    xori    v0, v0, 1
SmoothClearThis:                    ; (v0 = picture buffer)
    sll     v1, v0, 5
    sll     v0, v0, 4
    addu    v0, v0, v1
    li      a0, CLEAR_LISTS
    addu    a0, a0, v0
    li      a1, 0
    li      a2, -1
    j       GeListEnQueue
    li      a3, 0

; When the graphics chip has finished a list
SmoothFinish:
    li      t0, Smooth
    lw      v0, S_STATE(t0)
    li      v1, 1
    bne     v0, v1, @@frame
    li      v1, 2
    sw      v1, S_STATE(t0)         ; the refresh handler starts the frame itself
    lw      v0, 0(t0)
    xori    v0, v0, 1
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      v0, 0x10+GFX_LIST(sp)
    jal     ShowPicture             ; from the next refresh on
    addiu   a0, sp, 0x10
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
@@frame:
    li      v1, 3
    bne     v0, v1, @@done
    lui     v0, hi(REFRESHES)
    sw      zero, S_STATE(t0)
    lw      v0, lo(REFRESHES)(v0)
    sltiu   v0, v0, 2
    bnez    v0, @@done
    li      v1, REST                ; not in time for the frame's own refresh
    sw      v1, S_REST(t0)
@@done:
    li      v1, 1
    lui     v0, hi(FRAME_DONE)
    jr      ra
    sb      v1, lo(FRAME_DONE)(v0)
.endarea

.org GAPS + 18*512
.area GAP_SIZE
; In place of StartList, once a frame: (a0 = object)
SmoothStart:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    move    s0, a0
    li      s1, Smooth
    lw      s2, GFX_LIST(s0)
    xori    s2, s2, 1               ; the finished list
    li      v0, SettingValues
    lbu     v0, OPT_SMOOTH(v0)
    bnez    v0, @@collect
    sll     v1, s2, 2
    addu    v1, v1, s1
    b       @@plain
    sw      zero, S_COUNTS(v1)
@@collect:
    lw      v1, S_USED(s1)
    li      v0, ROOM_AT
    sltu    v0, v1, v0
    beqz    v0, @@too_long
    nop
    jal     SmoothCollect
    move    a1, s2
    sll     v1, s2, 2
    addu    v1, v1, s1
    sw      v0, S_COUNTS(v1)
    lw      v0, S_REST(s1)
    beqz    v0, @@blend
    addiu   v0, v0, -1
    b       @@plain
    sw      v0, S_REST(s1)
@@blend:
    lw      v0, S_COUNTS(s1)
    lw      v1, S_COUNTS+4(s1)
    beqz    v0, @@plain
    nop
    beqz    v1, @@plain
    move    a0, s0
    jal     SmoothBlend
    move    a1, s2
    beqz    v0, @@plain             ; nothing moves
    nop
    jal     DcacheWritebackAll
    nop
    li      v0, 1
    b       @@start
    sw      v0, S_STATE(s1)
@@too_long:                         ; the list fills the room for the records
    sll     v1, s2, 2
    addu    v1, v1, s1
    sw      zero, S_COUNTS(v1)
@@plain:                            ; the other buffer is next, as the game does it
    sw      zero, S_STATE(s1)
    lw      v0, 0(s1)
    xori    v0, v0, 1
    sw      v0, 0(s1)
@@start:
    move    a0, s0
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    j       StartList
    addiu   sp, sp, 0x20
.endarea

.org GAPS + 19*512
.area GAP_SIZE
; At every refresh, in place of the first two instructions of the game's handler
SmoothRefresh:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, Smooth
    lw      v0, S_STATE(t0)
    li      v1, 2
    bne     v0, v1, @@done
    nop
    li      v0, 3
    sw      v0, S_STATE(t0)
    ; The picture in between is on the screen now. The list gets its own matrices back.
    lui     v0, hi(GFX_PTR)
    lw      a0, lo(GFX_PTR)(v0)
    lw      v0, GFX_LIST(a0)
    xori    v0, v0, 1
    sll     v1, v0, 2
    addu    v1, v1, t0
    lw      t1, S_COUNTS(v1)
    sll     v0, v0, 18
    addu    t2, a0, v0
    li      v0, ROOM_AT
    addu    t2, t2, v0
@@record:
    lw      t3, M_AT(t2)
    li      t4, 12
@@number:
    lw      v0, M_NUMBERS(t2)
    addiu   t4, t4, -1
    sw      v0, 0(t3)
    addiu   t2, t2, 4
    bnez    t4, @@number
    addiu   t3, t3, 4
    addiu   t1, t1, -1
    bnez    t1, @@record
    addiu   t2, t2, M_SIZE - 48
    jal     DcacheWritebackAll
    nop
    li      v0, SmoothFront
    jal     SmoothClearThis
    lw      v0, 0(v0)
    lui     v0, hi(GFX_PTR)
    jal     StartList
    lw      a0, lo(GFX_PTR)(v0)
@@done:
    j       SMOOTH_REFRESH_DONE
    nop
.endarea

.org GAPS + 20*512
.area GAP_SIZE
; (a0 = object, a1 = list): follows the list as the graphics chip does and keeps its matrices as records.
; v0 = how many, or 0. The parts outside of the graphics object are the models' own and have none.
; t0 = place, t1 = upper address bits, t2 = record, t3 = the first without a key, t4 = records, t5 = steps left
SmoothCollect:
    li      v0, GFX_END
    addu    t9, a0, v0
    sll     v0, a1, 18
    addu    t2, a0, v0
    li      v0, ROOM_AT
    addu    t2, t2, v0
    move    t3, t2
    sll     v0, a1, 2
    addu    v0, v0, a1
    sll     v0, v0, 5
    addu    v0, v0, a0
    addiu   t0, v0, 8               ; its head
    li      t1, 0
    li      t4, 0
    li      t5, 60000
CollectNext:
    lw      v0, 0(t0)
    addiu   t5, t5, -1
    beqz    t5, CollectFailed
    srl     v1, v0, 24
    addiu   t0, t0, 4
    andi    t6, v1, 0xEF
    li      t7, 0x2A                ; 2A bone, 3A world
    beq     t6, t7, CollectMatrix
    sltiu   t6, v1, 0x11
    beqz    t6, CollectNext
    li      t6, 0x10                ; upper address bits
    beql    v1, t6, CollectNext
    move    t1, v0
    li      t6, 0x08                ; jump
    beq     v1, t6, CollectBranch
    li      t6, 0x0A                ; call
    beq     v1, t6, CollectBranch
    li      t6, 0x01                ; vertices
    beq     v1, t6, CollectBranch
    li      t6, 0x0C                ; end
    beq     v1, t6, CollectDone
    li      t6, 0x0B                ; return: not in the game's lists
    bne     v1, t6, CollectNext
    nop
CollectFailed:
    li      t4, 0
CollectDone:
    jr      ra
    move    v0, t4
CollectBranch:
    ext     t6, t1, 16, 4
    sll     t6, t6, 24
    ins     t6, v0, 0, 24
    j       CollectAddress
    li      t8, 0x08
.endarea

.org GAPS + 21*512
.area GAP_SIZE
CollectAddress:
    sltu    t7, t6, a0
    bnez    t7, @@outside
    sltu    t7, t6, t9
    beqz    t7, @@outside
    nop
    beq     v1, t8, @@jump
    nop
    b       @@key
    li      t6, 1                   ; drawn from the list: the address is not the same in both
@@jump:
    j       CollectNext
    move    t0, t6
@@outside:
    beq     v1, t8, @@done          ; the end is a fixed piece
    nop
@@key:
    sltu    t7, t3, t2
    beqz    t7, @@return
    nop
    sw      t6, M_KEY(t3)
    b       @@key
    addiu   t3, t3, M_SIZE
@@return:
    j       CollectNext
    nop
@@done:
    j       CollectDone
    nop

CollectMatrix:
    sltiu   t6, t4, ROOM_MOST
    beqz    t6, @@failed
    addiu   v1, v1, 1
    lw      t6, 0(t0)
    srl     t6, t6, 24
    bne     t6, v1, @@failed
    addiu   t4, t4, 1
    sw      zero, M_KEY(t2)
    sw      t0, M_AT(t2)
    sw      v0, M_COMMAND(t2)
    li      t6, 12
@@number:
    lw      v0, 0(t0)
    addiu   t6, t6, -1
    sw      v0, M_NUMBERS(t2)
    addiu   t0, t0, 4
    bnez    t6, @@number
    addiu   t2, t2, 4
    j       CollectNext
    addiu   t2, t2, M_SIZE - 48
@@failed:
    j       CollectFailed
    nop
.endarea

.org GAPS + 22*512
.area GAP_SIZE
; (a0 = object, a1 = the finished list): puts matrices halfway between the last frame and this one into the
; list. v0 = how many. The two frames mostly draw the same things in the same order; some come and go.
; t0 = record of this frame, t1 = records left, t2 and t3 the same for the last frame, t4 = the one to compare,
; t5 = tries left, t8 = near misses left
SmoothBlend:
    li      v1, SmoothCounts
    sll     v0, a1, 2
    addu    v0, v0, v1
    lw      t1, 0(v0)
    xori    a2, a1, 1
    sll     v0, a2, 2
    addu    v0, v0, v1
    lw      t3, 0(v0)
    li      v1, ROOM_AT
    addu    a0, a0, v1
    sll     v0, a1, 18
    addu    t0, a0, v0
    sll     v0, a2, 18
    addu    t2, a0, v0
    li      t9, 0
    lui     v0, 0x3F00              ; 0.5
    mtc1    v0, f10
    lui     v0, 0x4040              ; 3
    mtc1    v0, f11
    lui     v0, 0x3E80              ; 0.25
    mtc1    v0, f12
BlendRecord:
    move    t4, t2
    move    t5, t3
    sltiu   v0, t5, MATCH_WINDOW
    beqzl   v0, @@limited
    li      t5, MATCH_WINDOW
@@limited:
    li      t8, 4
    lw      t6, M_KEY(t0)
    lw      t7, M_COMMAND(t0)
BlendTry:
    beqz    t5, BlendNext
    lw      v0, M_KEY(t4)
    bne     v0, t6, BlendOther
    lw      v1, M_COMMAND(t4)
    beq     v1, t7, BlendCheck
    nop
BlendOther:
    addiu   t5, t5, -1
    b       BlendTry
    addiu   t4, t4, M_SIZE
BlendCheck:
    j       BlendCompare
    nop
BlendNext:
    addiu   t1, t1, -1
    bnez    t1, BlendRecord
    addiu   t0, t0, M_SIZE
    jr      ra
    move    v0, t9
.endarea

.org GAPS + 23*512
.area GAP_SIZE
; Are the matrices of t0 and t4 of the same thing, a frame apart? Turned by no more than about 20 degrees, and
; not moved too far. If not, it is another one with the same model, or the camera has jumped.
BlendCompare:
    mtc1    zero, f0                ; the sum of the differences
    mtc1    zero, f1                ; the sum of this frame's numbers
    li      a3, 9
    move    a1, t0
    move    a2, t4
@@turn:
    lw      v0, M_NUMBERS(a1)
    lw      v1, M_NUMBERS(a2)
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    addiu   a1, a1, 4
    addiu   a2, a2, 4
    sub.s   f5, f5, f4
    abs.s   f4, f4
    abs.s   f5, f5
    add.s   f1, f1, f4
    addiu   a3, a3, -1
    bnez    a3, @@turn
    add.s   f0, f0, f5
    mul.s   f4, f0, f11
    c.le.s  f4, f1
    nop
    bc1f    @@miss
    li      a3, 3
    mtc1    zero, f2                ; the largest difference of the place
    mtc1    zero, f3                ; its largest number
@@place:
    lw      v0, M_NUMBERS(a1)
    lw      v1, M_NUMBERS(a2)
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    addiu   a1, a1, 4
    addiu   a2, a2, 4
    sub.s   f5, f5, f4
    abs.s   f4, f4
    abs.s   f5, f5
    c.lt.s  f2, f5
    nop
    bc1fl   @@not_farther
    nop
    mov.s   f2, f5
@@not_farther:
    c.lt.s  f3, f4
    nop
    bc1fl   @@not_larger
    nop
    mov.s   f3, f4
@@not_larger:
    addiu   a3, a3, -1
    bnez    a3, @@place
    nop
    j       BlendPlace
    nop
@@miss:
    j       BlendMiss
    nop
.endarea

.org GAPS + 24*512
.area GAP_SIZE
BlendPlace:
    srl     v1, t7, 24
    li      v0, 0x2A
    beq     v0, v1, @@limit         ; a bone's place is in the map: 150 at most
    lui     v0, 0x4316
    mul.s   f3, f3, f12             ; the others are seen from the camera: 5, and more if they are far away
    lui     v0, 0x40A0
    mtc1    v0, f4
    b       @@check
    add.s   f3, f3, f4
@@limit:
    mtc1    v0, f3
    nop
@@check:
    c.le.s  f2, f3
    nop
    bc1f    BlendMiss
    nop
    add.s   f0, f0, f2
    mtc1    zero, f4
    subu    v0, t4, t2              ; the last frame's records go on behind it
    srl     v0, v0, 6
    subu    t3, t3, v0
    addiu   t3, t3, -1
    addiu   t2, t4, M_SIZE
    c.eq.s  f0, f4
    lw      a1, M_AT(t0)
    bc1t    BlendStill                  ; it stands still
    li      a3, 12
    move    a2, t0
@@number:
    lw      v0, M_NUMBERS(a2)
    lw      v1, M_NUMBERS(t4)
    srl     a0, v0, 24
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    addiu   a2, a2, 4
    addiu   t4, t4, 4
    add.s   f4, f4, f5
    mul.s   f4, f4, f10
    addiu   a1, a1, 4
    addiu   a3, a3, -1
    mfc1    v0, f4
    nop
    srl     v0, v0, 8
    ins     v0, a0, 24, 8
    bnez    a3, @@number
    sw      v0, -4(a1)
    addiu   t9, t9, 1
BlendStill:
    j       BlendNext
    nop
BlendMiss:
    addiu   t8, t8, -1
    beqz    t8, BlendStill
    nop
    j       BlendOther
    nop
.endarea
