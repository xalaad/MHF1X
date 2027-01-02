; The way to the memory behind the game's (EXTRA_START). The game's program asks for EXTRA_SIZE more, so the
; system gives that place to nobody else. What goes there is read from the disc in the first frame.

.org GAPS + 32*512
.area GAP_SIZE
; In place of the call that reads the buttons, once a frame everywhere: (a0 = room for one sample)
ExtraPad:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    li      t0, ExtraState
    lw      v0, 0(t0)
    bltz    v0, @@ready
    sltiu   v1, v0, EXTRA_TRIES
    beqz    v1, @@done              ; it could not be read: the mod works without it
    addiu   v0, v0, 1
    sw      v0, 0(t0)
    li      a0, ExtraPath
    li      a1, 0
    li      a2, ExtraEnd - EXTRA_START
    li      a3, EXTRA_START
    jal     ReadDisc
    nop
    beqz    v0, @@done
    nop
    jal     DcacheWritebackAll
    nop
    jal     IcacheInvalidateAll
    nop
    jal     ExtraBegin
    nop
    li      t0, ExtraState
    li      v0, -1
    sw      v0, 0(t0)
@@ready:
    jal     ExtraFrame
    nop
.if DEBUG_BUILD
    jal     DebugFlush
    nop
    jal     BugFrame
    nop
.endif
    lw      a0, 0x08(sp)
    lw      ra, 0x0C(sp)
    j       ConfirmPad
    addiu   sp, sp, 0x10
@@done:
    lw      a0, 0x08(sp)
    lw      ra, 0x0C(sp)
    j       PadSamples
    addiu   sp, sp, 0x10

ExtraState:     .word 0                 ; -1 = it is there, else how often it was tried
ExtraPath:      .asciiz EXTRA_PATH
.endarea
