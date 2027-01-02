; The code and data in the memory behind the game's, up to EXTRA_SIZE. Read in the first frame (extra_gate.asm).
; Call it from elsewhere only if ExtraState is -1.

.include "smooth_blend.asm"
.include "ping.asm"
.include "small.asm"
.include "late.asm"
.include "figures.asm"
.include "options.asm"
.include "title.asm"
.include "report.asm"
.include "posted.asm"
.include "board.asm"
.include "private.asm"
.include "menu.asm"
.include "toast.asm"
.include "rejoin.asm"
.include "hall_log.asm"
.include "village.asm"
.include "files.asm"
.include "combine.asm"
.include "box_combine.asm"
.include "rewards.asm"
.include "gather.asm"
.include "confirm.asm"
.if DEBUG_BUILD
.include "debug.asm"
.include "inputs.asm"
.include "bugs.asm"
.endif

.if TEST_MEMORY

; Test build: the rest of the place is filled with a pattern, each word its own address, and looked through
; again and again. Whoever else writes there is found.
CHECK_BYTES     equ 0x1000              ; per frame: all of it in about 26 seconds

ExtraBegin:
    li      t0, ExtraFree
    li      t1, EXTRA_START + EXTRA_SIZE
@@fill:
    sw      t0, 0(t0)
    addiu   t0, t0, 4
    bne     t0, t1, @@fill
    nop
    j       PingStart
    nop

ExtraFrame:
    li      t9, Check
    lw      t0, 0x08(t9)
    li      t2, EXTRA_START + EXTRA_SIZE
    addiu   t1, t0, CHECK_BYTES
    sltu    v0, t2, t1
    beqz    v0, @@word
    nop
    move    t1, t2
@@word:
    lw      v0, 0(t0)
    beq     v0, t0, @@next
    nop
    lw      v1, 0x10(t9)
    addiu   t3, v1, 1
    bnez    v1, @@counted
    sw      t3, 0x10(t9)
    sw      t0, 0x14(t9)
    sw      v0, 0x18(t9)
@@counted:
    sw      t0, 0x1C(t9)
    sw      t0, 0(t0)
@@next:
    addiu   t0, t0, 4
    bne     t0, t1, @@word
    nop
    bne     t0, t2, @@return
    nop
    lw      v0, 0x0C(t9)
    addiu   v0, v0, 1
    sw      v0, 0x0C(t9)
    li      t0, ExtraFree
@@return:
    sw      t0, 0x08(t9)
    lw      v0, 0x04(t9)
    addiu   v0, v0, 1
    jr      ra
    sw      v0, 0x04(t9)

.align 16
Check:          .ascii "XMEM"           ; found by this in the memory
                .word 0                 ; +4 frames
                .word ExtraFree         ; +8 the next to look at
                .word 0                 ; +0xC how often all of it was seen
                .word 0                 ; +0x10 words somebody else wrote
                .word 0, 0, 0           ; +0x14 the first: where, what; the last: where
.else

ExtraBegin:
    j       PingStart
    nop

ExtraFrame:
    j       BoardFrame
    nop

.endif

.align 64
ExtraEnd:

; Behind it: room for what is only made while the game runs, not on the disc
.definelabel Matrices, ExtraEnd                             ; of both lists
.definelabel Flat, Matrices + 2*MATRICES_MOST*M_SIZE
.definelabel Changes, Flat + 2*FLAT_MOST*PIECE_SIZE
.definelabel WorldNow, Changes + CHANGES_MOST*16
.definelabel WorldLast, WorldNow + WORLD_MOST*W_SIZE
.definelabel WorldWay, WorldLast + WORLD_MOST*W_SIZE        ; 9 floats turn, 3 way, 3 sizes
.definelabel BoneFirst, WorldWay + 64                       ; per bucket the first bone of the last frame
.definelabel BoneNext, BoneFirst + BONE_BUCKETS*4            ; per matrix the next one of its bucket
.definelabel SmallIn, BoneNext + MATRICES_MOST*4             ; small.asm
.definelabel RpIn, SmallIn + SMALL_IN*SMALL_IN_SIZE          ; report.asm
.definelabel BoardKept, RpIn + RP_IN_ROOM                    ; board.asm
.definelabel BoxList, BoardKept + BOARD_KEPT                 ; box_combine.asm
.definelabel BoxCounts, BoxList + RECIPES*BE_SIZE
.definelabel ExtraFree, BoxCounts + (ITEMS*2 + 15)/16*16
.if ExtraFree > EXTRA_START + EXTRA_SIZE
    .error "the extra memory is full"
.endif
