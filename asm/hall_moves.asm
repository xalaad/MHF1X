; How hunters move in an online Gathering Hall. The game sends our place to the hall every 20 ticks
; (30 a second at any frame rate), and the others let our hunter glide there within 20 ticks. So the
; others see a circle as a few straight lines, two thirds of a second late. Here a hunter who moves
; sends it every HALL_SEND ticks, and a place from such a hunter is reached within HALL_GLIDE ticks.
; Both also work with games that have only one side of it, or none.

; In place of the game's function, called each tick for each hunter: a0 = hunter
HallSend:
    lhu     v0, UNIT_PLACE(a0)
    bnez    v0, @@others
    lui     v1, hi(HallTick)
    lw      v0, lo(HallTick)(v1)
    addiu   v0, v0, 1
    sw      v0, lo(HallTick)(v1)
    lui     v1, hi(HallSent)
    addiu   v1, v1, lo(HallSent)
    lw      t0, PLAYER_X(a0)
    lw      t1, PLAYER_X + 8(a0)
    lw      t2, 0(v1)
    lw      t3, 4(v1)
    xor     t2, t2, t0
    xor     t3, t3, t1
    or      t2, t2, t3
    beqz    t2, @@game              ; stands where the others know
    lui     v0, hi(MENU_PTR)
    lw      v0, lo(MENU_PTR)(v0)
    lh      t2, HALL_SEND_TIMER(v0)
    slti    t2, t2, HALL_GAME_TICKS - HALL_SEND + 2
    beqz    t2, @@game
    li      t2, 1
    sh      t2, HALL_SEND_TIMER(v0) ; the game counts it to 0 and sends
    sw      t0, 0(v1)
    sw      t1, 4(v1)
@@game:
    j       HallSendPlace
    nop
@@others:
    jr      ra
    nop

; A place has come: a0 = hunter, a1 = the game's ticks to get there. In place of the game's call
HallGlide:
    lhu     v0, UNIT_PLACE(a0)
    andi    v0, v0, 3
    sll     v0, v0, 3
    lui     v1, hi(HallTimes)
    addiu   v1, v1, lo(HallTimes)
    addu    v1, v1, v0
    lui     t0, hi(HallTick)
    lw      t0, lo(HallTick)(t0)
    lw      t1, 0(v1)
    sw      t0, 0(v1)
    subu    t1, t0, t1
    sltiu   t1, t1, HALL_GAME_TICKS / 2 + 1
    beqz    t1, @@set
    nop
    li      a1, HALL_GLIDE
@@set:
    j       GlideHunter
    sw      a1, 4(v1)

; How far a hunter is from the place: a0 = +0x230 of the hunter, a1 = +0x640. The game chooses between
; standing, walking and running by it, for a way of 20 ticks: a shorter way counts for more.
HallDistance:
    addiu   sp, sp, -0x10
    sw      ra, 0xC(sp)
    jal     Distance
    sw      a0, 8(sp)
    lw      a0, 8(sp)
    lhu     v0, UNIT_PLACE - PLAYER_X(a0)
    andi    v0, v0, 3
    sll     v0, v0, 3
    lui     v1, hi(HallTimes)
    addu    v1, v1, v0
    lw      v0, lo(HallTimes) + 4(v1)
    li      v1, HALL_GLIDE
    bne     v0, v1, @@return
    lui     v0, 0x4030              ; 2.75: a runner is seen 7 ticks away at most, and 19 in the game
    mtc1    v0, f1
    nop
    mul.s   f0, f0, f1
@@return:
    lw      ra, 0xC(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
HallTick:   .word 0
HallSent:   .word 0, 0              ; the place we sent last, x and z
HallTimes:  .fill 32, 0             ; by place in the hall: tick of the last place that came, ticks to get there
