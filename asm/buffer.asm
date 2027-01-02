; The input buffer. The game takes the next attack or roll only in a short time near the end of a movement, and forgets
; what was pressed before it. Here the last press is kept and given again each step until the hunter does something with it
; or its time (BufferSteps) is over. Only with the weapon drawn. In a roll it is not known, so circle is not kept there:
; without a weapon that is for items and people. Steps are 30 a second, also with 60 FPS.
BUFFER_BOTH     equ (BUTTON_TRIANGLE | BUTTON_CIRCLE)
BUFFER_KEYS     equ (BUFFER_BOTH | BUTTON_X)
BUFFER_FROM     equ 2                   ; until then the press itself may still be answered: PressDecide takes one step
BUFFER_PAIR     equ 3                   ; so many steps triangle and circle are still one press
MOVES_ARMED     equ 1000                ; movements from here on are those with a drawn weapon
ACTION_ROLL     equ 28                  ; of class 0
ACTIONS_FREE    equ 4                   ; of class 0 below this: stands or walks

; In place of the call that gives the player's hunter the buttons, once a step: (a0 = hunter)
GiveBuffered:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     GiveActions
    sw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
    li      t0, BufferKept
    sw      zero, 12(t0)
    li      v0, SettingValues
    lbu     v0, OPT_BUFFER(v0)
    beqz    v0, @@forget
    nop
    li      v1, BufferSteps
    addu    v1, v1, v0
    lbu     t4, 0(v1)
    lbu     t5, UNIT_CLASS(a0)
    lbu     t6, UNIT_ACTION(a0)
    sll     v0, t6, 8
    or      v0, v0, t5
    lw      v1, 8(t0)
    beq     v0, v1, @@same
    sw      v0, 8(t0)
    bnez    t5, @@answered
    sltiu   v0, t6, ACTIONS_FREE
    bnez    v0, @@same              ; the movement is over: now it can come
    nop
@@answered:
    sw      zero, 0(t0)
@@same:
    lw      t1, HUNTER_HELD+4(a0)
    andi    t1, t1, BUFFER_KEYS
    lw      t2, 0(t0)
    beqz    t1, @@again
    lw      t3, 4(t0)

    ; A new press takes the place of the one before, but triangle and circle right after each other are one
    lhu     v0, UNIT_MOVEMENT(a0)
    sltiu   v0, v0, MOVES_ARMED
    beqz    v0, @@armed
    nop
    bnez    t5, @@forget
    li      v0, ACTION_ROLL
    bne     t6, v0, @@forget
    andi    t1, t1, BUTTON_TRIANGLE | BUTTON_X
@@armed:
    andi    v0, t1, BUFFER_BOTH
    beqz    v0, @@keep
    andi    v0, t2, BUFFER_BOTH
    sltiu   v1, t3, BUFFER_PAIR
    bnezl   v1, @@keep
    or      t1, t1, v0
@@keep:
    sw      t1, 0(t0)
    jr      ra
    sw      zero, 4(t0)

@@again:
    beqz    t2, @@return
    addiu   t3, t3, 1
    sw      t3, 4(t0)
    sltu    v0, t4, t3
    bnez    v0, @@forget
    sltiu   v0, t3, BUFFER_FROM
    bnez    v0, @@return
    lw      t1, HUNTER_HELD(a0)
    lui     v0, hi(PAD_HELD)
    lhu     v0, lo(PAD_HELD)(v0)
    beqz    v0, @@give
    nop
    beqz    t1, @@forget            ; the game holds the buttons back: a menu, or a scene
    nop
@@give:
    sw      a0, 12(t0)
    lw      v0, HUNTER_HELD+4(a0)
    or      v0, v0, t2
    sw      v0, HUNTER_HELD+4(a0)
    andi    v0, t2, BUFFER_BOTH     ; both at once is a move of its own, which asks for both held
    li      v1, BUFFER_BOTH
    bne     v0, v1, @@return
    or      t1, t1, v0
    jr      ra
    sw      t1, HUNTER_HELD(a0)
@@forget:
    sw      zero, 0(t0)
@@return:
    jr      ra
    nop

.align 4
BufferKept:     .word 0, 0, 0, 0        ; the buttons, how many steps ago, what the hunter did in the last step, who got them in this one
BufferSteps:    .byte 0, 6, 10, 15
.align 4

; The camera stands at an entry of a table, one for each height: +4 how high, +8 how far, +0x10 how high it looks.
; In place of two instructions behind the choice: s3 = hunter, s4 = camera
CameraPlace:
    lw      t0, CAMERA_ENTRY(s4)
    lw      t1, CAMERA_TABLE(s4)
    subu    v0, t0, t1
    sltiu   v0, v0, CAMERA_ENTRIES
    beqz    v0, @@return            ; one for narrow places and the like
    nop
    li      v0, SettingValues
    lbu     v0, OPT_DISTANCE(v0)
    li      v1, DISTANCE_GAME
    beq     v0, v1, @@return
    sll     v0, v0, 2
    li      v1, CameraScales
    addu    v1, v1, v0
    lwc1    f0, 0(v1)
    li      t2, CameraNow
    sw      t2, CAMERA_ENTRY(s4)
    li      t1, 8
@@copy:
    lw      v0, 0(t0)
    sw      v0, 0(t2)
    addiu   t0, t0, 4
    addiu   t1, t1, -1
    bnez    t1, @@copy
    addiu   t2, t2, 4
    lwc1    f1, 8 - 32(t2)
    mul.s   f1, f1, f0
    swc1    f1, 8 - 32(t2)
    lwc1    f1, 4 - 32(t2)
    lwc1    f2, 0x10 - 32(t2)
    sub.s   f1, f1, f2
    mtc1    zero, f3
    c.le.s  f1, f3
    nop
    bc1t    @@return                ; it looks up from near the ground: not into it
    nop
    mul.s   f1, f1, f0
    add.s   f1, f1, f2
    swc1    f1, 4 - 32(t2)
@@return:
    lbu     v1, 0x2CB(s3)
    jr      ra
    li      v0, 3

; In place of the call that asks for the direction of the camera controls: t9 = how far it turns in a step
CameraTurn:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     CameraWay
    nop
    li      v1, SettingValues
    lbu     v1, OPT_TURN(v1)
    sll     v1, v1, 1
    li      t9, CameraSpeeds
    addu    t9, t9, v1
    lhu     t9, 0(t9)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
CameraScales:   .float 0.8, 1.0, 1.25, 1.5
CameraNow:      .fill 32
CameraSpeeds:   .halfword 704, 0x47E, 1664, 2304    ; 0x10000 = all around
