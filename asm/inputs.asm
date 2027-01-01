; Only in builds made with --debug: every press, what the game made of it, and what the hunter did. It is read over
; PPSSPP's debugger while the game runs (InputCount, InputLog).
IL_SIZE         equ 32
IL_MOST         equ 2048                ; power of two
IL_RAW          equ 1                   ; a sample of the buttons that differs from the one before: +8 now, +12 before, +16 its own time
IL_FRAME        equ 2                   ; a frame with a new press: +8 what is new, +12 how many samples it had
IL_STEP         equ 3                   ; a step of the hunter with a press or another action: +8 pressed, +12 held, +16 class, action
                                        ; and movement, +20 the movement's clock, +24 UNIT_PENDING, +28 what the game had as pressed
PAD_NEW         equ 0x0897A6B8          ; u32: pressed since the last frame

; (a0 = samples, a1 = how many, a2 = pressed in any)
InputPad:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      a1, 0x10(sp)
    sw      a2, 0x0C(sp)
    move    s0, a0
    move    s1, a1
@@sample:
    lw      v0, 4(s0)
    andi    v0, v0, 0xFFFF
    li      t0, InputRaw
    lw      v1, 0(t0)
    beq     v0, v1, @@next
    nop
    sw      v0, 0(t0)
    sw      v1, 0x08(sp)
    jal     InputEntry
    li      a0, IL_RAW
    lw      v1, 0x08(sp)
    sw      v1, 12(v0)
    lw      v1, 4(s0)
    andi    v1, v1, 0xFFFF
    sw      v1, 8(v0)
    lw      v1, 0(s0)
    sw      v1, 16(v0)
@@next:
    addiu   s1, s1, -1
    bnez    s1, @@sample
    addiu   s0, s0, 16
    lw      v0, 0x0C(sp)
    beqz    v0, @@return
    nop
    jal     InputEntry
    li      a0, IL_FRAME
    lw      v1, 0x0C(sp)
    sw      v1, 8(v0)
    lw      v1, 0x10(sp)
    sw      v1, 12(v0)
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = kind): v0 = a new entry
InputEntry:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SystemTimeLow
    sw      a0, 0x08(sp)
    li      t0, InputCount
    lw      t1, 0(t0)
    addiu   v1, t1, 1
    sw      v1, 0(t0)
    andi    t1, t1, IL_MOST - 1
    sll     t1, t1, 5
    li      t0, InputLog
    addu    t0, t0, t1
    sw      v0, 0(t0)
    lw      v1, 0x08(sp)
    sw      v1, 4(t0)
    move    v0, t0
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Once a step in quests: s7 = hunter
InputStep:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lbu     v0, UNIT_CLASS(s7)
    lbu     v1, UNIT_ACTION(s7)
    sll     v1, v1, 8
    or      v0, v0, v1
    lhu     v1, UNIT_MOVEMENT(s7)
    sll     v1, v1, 16
    or      v0, v0, v1
    li      t0, InputWas
    lw      v1, 0(t0)
    sw      v0, 0(t0)
    bne     v0, v1, @@log
    lw      v1, HUNTER_HELD+4(s7)
    lui     t1, hi(PAD_NEW)
    lw      t1, lo(PAD_NEW)(t1)
    or      v1, v1, t1
    andi    v1, v1, 0xFFFF
    beqz    v1, @@return
    nop
@@log:
    jal     InputEntry
    li      a0, IL_STEP
    lw      v1, HUNTER_HELD+4(s7)
    sw      v1, 8(v0)
    lw      v1, HUNTER_HELD(s7)
    sw      v1, 12(v0)
    li      t0, InputWas
    lw      v1, 0(t0)
    sw      v1, 16(v0)
    lw      v1, UNIT_CLOCK(s7)
    sw      v1, 20(v0)
    lh      v1, UNIT_PENDING(s7)
    sw      v1, 24(v0)
    lui     t1, hi(PAD_NEW)
    lw      v1, lo(PAD_NEW)(t1)
    sw      v1, 28(v0)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
.align 4
InputRaw:       .word 0
InputWas:       .word 0
InputCount:     .word 0
InputLog:       .fill IL_SIZE * IL_MOST
