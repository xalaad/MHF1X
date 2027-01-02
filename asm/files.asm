; Loading: the game's queue of files makes one step per frame, so each piece of at most 128 KB waits two frames or more,
; mostly for the next frame and not for the disc. Here it goes on for as long as a frame has room for it. Not while hunters hunt
; together: a frame that takes longer there comes late for everybody, and a newcomer is loaded in the middle of it.

FILES_LONGEST   equ 12000               ; microseconds per frame
FILES_WAIT      equ 200                 ; before asking again whether a piece is there

; In place of the queue's turn in each frame: (a0 = queue)
FilesFrame:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    move    s0, a0
    li      t0, LINK
    lbu     v0, LK_STATE(t0)
    li      v1, 4
    bne     v0, v1, @@goes
    lbu     v0, LK_OWN(t0)
    addu    v0, v0, t0
    lbu     v0, LK_PEER(v0)
    li      v1, 3
    beq     v0, v1, @@done          ; we play. On the way in, or between two areas, the others do not wait for our frames
    nop
@@goes:
    jal     SystemTimeLow
    nop
    move    s1, v0
@@step:
    lw      v0, QUEUE_NEXT(s0)
    li      v1, QUEUE_ENTRY
    mult    v0, v1
    mflo    v0
    addu    v0, v0, s0
    lhu     v0, QUEUE_FIRST(v0)
    li      v1, 1                       ; a file to read. Everything else is left to the game
    bne     v0, v1, @@done
    nop
    jal     QueueStep
    move    a0, s0
    jal     SystemTimeLow
    nop
    subu    v0, v0, s1
    sltiu   v0, v0, FILES_LONGEST
    beqz    v0, @@done
    nop
    lw      v0, QUEUE_STEP(s0)
    beqz    v0, @@step                  ; a piece is there: the next one at once
    nop
    jal     DelayThread
    li      a0, FILES_WAIT
    b       @@step
    nop
@@done:
    move    a0, s0
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    j       QueueFrame
    addiu   sp, sp, 0x20
