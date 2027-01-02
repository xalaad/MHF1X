; Only in builds made with --debug: every call from the game to a function of ours goes through here (stubs made by build_patch.py put
; the function in at). It has to bring back s0 to s7, fp, gp and sp as they were. The game never uses k1; k0 is the thread's own pointer: the game writes through it.

.org GAPS + 69*512
.area GAP_SIZE
HookEnter:
    lui     k1, hi(HookMain)
    lw      k1, lo(HookMain)(k1)
    subu    k1, k1, sp              ; only in the main thread, once BugFrame has been there
    sltiu   k1, k1, 0x4000
    beqz    k1, @@only
    lui     k1, hi(HookTop)
    lw      k1, lo(HookTop)(k1)
@@outer:
    sw      at, HF_TARGET(k1)
    lw      at, HF_SP-HF_SIZE(k1)   ; calls that never came back: they left by another way
    sltu    at, sp, at
    bnez    at, @@in
    lw      at, HF_TARGET(k1)
    b       @@outer
    addiu   k1, k1, -HF_SIZE
@@in:
    sw      sp, HF_SP(k1)
    sw      ra, HF_RA(k1)
    sw      s0, HF_SAVED(k1)
    sw      s1, HF_SAVED+4(k1)
    sw      s2, HF_SAVED+8(k1)
    sw      s3, HF_SAVED+12(k1)
    sw      s4, HF_SAVED+16(k1)
    sw      s5, HF_SAVED+20(k1)
    sw      s6, HF_SAVED+24(k1)
    sw      s7, HF_SAVED+28(k1)
    sw      fp, HF_SAVED+32(k1)
    sw      gp, HF_SAVED+36(k1)
    addiu   k1, k1, HF_SIZE
    lui     ra, hi(HookTop)
    sw      k1, lo(HookTop)(ra)
    la      ra, HookLeave
@@only:
    jr      at
    nop

HookTop:        .word 0
HookMain:       .word 0
HookBad:        .word 0, 0, 0           ; the first that did not: which function, which register, what that was
HookRegisters:  .fill 48                ; and all of them as they came back
.endarea

.org GAPS + 70*512
.area GAP_SIZE
HookLeave:
    lui     k1, hi(HookTop)
    lw      k1, lo(HookTop)(k1)
    addiu   k1, k1, -HF_SIZE
    lui     ra, hi(HookTop)
    sw      k1, lo(HookTop)(ra)
    lw      at, HF_SAVED(k1)
    bne     at, s0, @@bad
    li      ra, 0
    lw      at, HF_SAVED+4(k1)
    bne     at, s1, @@bad
    li      ra, 1
    lw      at, HF_SAVED+8(k1)
    bne     at, s2, @@bad
    li      ra, 2
    lw      at, HF_SAVED+12(k1)
    bne     at, s3, @@bad
    li      ra, 3
    lw      at, HF_SAVED+16(k1)
    bne     at, s4, @@bad
    li      ra, 4
    lw      at, HF_SAVED+20(k1)
    bne     at, s5, @@bad
    li      ra, 5
    lw      at, HF_SAVED+24(k1)
    bne     at, s6, @@bad
    li      ra, 6
    lw      at, HF_SAVED+28(k1)
    bne     at, s7, @@bad
    li      ra, 7
    lw      at, HF_SAVED+32(k1)
    bne     at, fp, @@bad
    li      ra, 8
    lw      at, HF_SAVED+36(k1)
    bne     at, gp, @@bad
    li      ra, 9
    lw      at, HF_SP(k1)
    bne     at, sp, @@bad
    li      ra, 10
@@back:
    lw      ra, HF_RA(k1)
    jr      ra
    nop
@@bad:
    j       HookWrong
    nop
.definelabel HookBack, @@back
.endarea

.org GAPS + 71*512
.area GAP_SIZE
; at = what it was, k1 = the call, ra = which register
HookWrong:
    addiu   sp, sp, -0x10
    sw      t0, 0(sp)
    sw      t1, 4(sp)
    li      t0, HookBad
    lw      t1, 0(t0)
    bnez    t1, @@known
    lw      t1, HF_TARGET(k1)
    sw      t1, 0(t0)
    sw      at, 8(t0)
    sw      ra, 4(t0)
    li      t0, HookRegisters
    sw      s0, 0(t0)
    sw      s1, 4(t0)
    sw      s2, 8(t0)
    sw      s3, 12(t0)
    sw      s4, 16(t0)
    sw      s5, 20(t0)
    sw      s6, 24(t0)
    sw      s7, 28(t0)
    sw      fp, 32(t0)
    sw      gp, 36(t0)
    addiu   t1, sp, 0x10
    sw      t1, 40(t0)
    lw      t1, HF_RA(k1)
    sw      t1, 44(t0)
@@known:
    lw      t0, 0(sp)
    lw      t1, 4(sp)
    j       HookBack
    addiu   sp, sp, 0x10
.endarea
