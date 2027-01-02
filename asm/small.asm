; Small monsters, the same for every hunter with the mod. The game shares only large monsters: of small ones each player has their
; own, which walk where they like. All that is needed is in the game: who leads a monster, building and applying the messages.
; Here it is used for small ones as well, with three differences:
; - The messages go through the mod's own channel (ping.asm), so games without the mod get nothing they do not know.
; - A small monster is only there while its hunter is in the area, and its number means another one elsewhere. So area and
;   species must match, and the hunter who was in the area first leads. When that one goes, the next takes over.
; - A few times a second the one who leads tells where each stands, for who comes later and for messages that got lost.

SMALL_SIZE      equ 56                  ; mark, kind, place, species, 0, number; then the game's own message
SM_KIND         equ 4                   ; word. After 0 and 1, the ping's
SM_PLACE        equ 8                   ; u8
SM_SPECIES      equ 9                   ; u8
SM_NUMBER       equ 10                  ; u16
SM_BODY         equ 12
SMALL_ACTION    equ 2                   ; a message of the game: an action starts
SMALL_STATE     equ 3                   ; what the monster does now, in the same form
SMALL_HERE      equ 4                   ; PING_SIZE long: I am there and can do this

; In the game's message
GM_KIND         equ 2                   ; u8: 1 = action, 2 = the same unless it does so already, 3 = hurt or dying
GM_SLOT         equ 4
GM_TARGET       equ 5                   ; 3 bytes
GM_PLACE        equ 8                   ; 3 floats
GM_HEALTH       equ 0x14                ; s16
GM_TURN         equ 0x16                ; 3 x u16
GM_ACTION       equ 0x1E                ; u8, and its part
GM_AREA         equ 0x20                ; u8
GM_MOOD         equ 0x21
GM_430          equ 0x22
GM_SEED         equ 0x24
GM_PARTS        equ 0x26

; Per number of a monster
SS_OWNER        equ 0                   ; u8: who leads, 0xFF = not known yet
SS_SYNCED       equ 1                   ; u8: it was set to what the leader told
SS_WAIT         equ 2                   ; u8: steps without a leader
SS_OTHER        equ 3                   ; u8: so many states in a row with another action
SS_HEARD        equ 4                   ; step at which the leader was heard
SS_TOLD         equ 8                   ; step at which we told
SS_GOT          equ 12                  ; u16: number of the last action that came
SS_SENT         equ 14                  ; u16: number of the last action that went
SS_AGAIN        equ 16                  ; u8: so many times it is still to be repeated
SS_DIED         equ 17                  ; u8: its death was put right
SS_DOES         equ 20                  ; action and seed that were told last
SS_SIZE         equ 32

; Steps, 30 a second
SMALL_TELL      equ 10                  ; the leader tells the state so often
SMALL_LISTEN    equ 75                  ; a newcomer waits so long for somebody who leads: with a slow ping the first word takes a second
SMALL_QUIET     equ 60                  ; nothing heard for so long: the leader is gone
SMALL_KNOWN     equ 300                 ; heard within this: that hunter has the mod
SMALL_REPEATS   equ 2
SMALL_FAR       equ 200                 ; farther away than this: it is put in place
SMALL_NEAR      equ 24                  ; farther than this: it goes there bit by bit

; In builds with --debug messages can be made to come later, as from far away: SmallDelay, microseconds
.if DEBUG_BUILD
SMALL_IN        equ 256
.else
SMALL_IN        equ 32                  ; messages waiting
.endif
SMALL_IN_SIZE   equ 64                  ; network address, then the message

.align 4
SmallHead:      .word 0                 ; messages that came, all in all
SmallDone:      .word 0                 ; and that were looked at
SmallHereAt:    .word 0                 ; step
.if DEBUG_BUILD
SmallDelay:     .word 0
SmallWhen:      .fill 4*SMALL_IN
.endif
SmallHeard:     .word 0, 0, 0, 0        ; per place the step at which that hunter was heard
SmallStates:    .fill MONSTER_SLOTS*SS_SIZE
SmallHereOut:   .word PING_MARK, SMALL_HERE, 0
SmallNow:       .fill SMALL_SIZE
SmallOut:       .fill MONSTER_SLOTS*SMALL_SIZE      ; the last action of each

; From the thread: (what came is in PingIn, from PingFrom, v0 = its length)
SmallTake:
    li      t0, PingIn
    lw      t1, 0(t0)
    li      v1, PING_MARK
    bne     t1, v1, @@return
    lw      t1, SM_KIND(t0)
    li      v1, SMALL_SIZE
    beq     v0, v1, @@long
    addiu   t2, t1, -SMALL_ACTION
    li      v1, PING_SIZE
    bne     v0, v1, @@return
    li      v1, SMALL_HERE
    bne     t1, v1, @@return
    nop
    b       @@keep
    nop
@@long:
    sltiu   v1, t2, 2
    beqz    v1, @@return
    nop
@@keep:
.if DEBUG_BUILD
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SystemTimeLow
    nop
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
    li      t0, PingIn
    li      t9, SmallHead
    lw      t1, 0(t9)
    andi    t2, t1, SMALL_IN - 1
    sll     t2, t2, 2
    li      t3, SmallWhen
    addu    t3, t3, t2
    sw      v0, 0(t3)
.endif
    li      t9, SmallHead
    lw      t1, 0(t9)
    andi    t2, t1, SMALL_IN - 1
    sll     t2, t2, 6
    li      t3, SmallIn
    addu    t3, t3, t2
    li      t4, PingFrom
    lw      v1, 0(t4)
    sw      v1, 0(t3)
    lhu     v1, 4(t4)
    sw      v1, 4(t3)
    li      t5, SMALL_SIZE
@@word:
    lw      v1, 0(t0)
    sw      v1, 8(t3)
    addiu   t0, t0, 4
    addiu   t5, t5, -4
    bnez    t5, @@word
    addiu   t3, t3, 4
    addiu   t1, t1, 1
    sw      t1, 0(t9)
@@return:
    jr      ra
    nop

; In place of the game's look at who leads, each step for each monster: (unit)
SmallTick:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      s4, 0x28(sp)
    sw      s5, 0x24(sp)
    move    s0, a0
    jal     SmallIs
    nop
    beqz    v0, @@large
    nop
    lui     v0, hi(ONLINE_PTR)
    jal     InOnlinePlay
    lw      a0, lo(ONLINE_PTR)(v0)
    andi    v0, v0, 0xFF
    beqz    v0, @@return            ; alone: as ever
    nop
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    beqz    v0, @@return
    nop
    lw      s2, QUEST_STEPS(v0)     ; counts down
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     s3, SAVE_OWN_PLACE(v0)
    sltiu   v0, s3, 4
    beqz    v0, @@return
    nop

    ; We say that we are there
    li      s4, SmallHereAt
    lw      v0, 0(s4)
    subu    v0, v0, s2
    sltiu   v0, v0, 15
    bnez    v0, @@said
    nop
    sw      s2, 0(s4)
    li      a0, SmallHereOut
    sb      s3, SM_PLACE(a0)
    jal     SmallSend
    li      a1, PING_SIZE
@@said:
    move    a0, s2
    jal     SmallRead
    move    a1, s3

    lhu     s4, UNIT_PLACE(s0)
    sltiu   v0, s4, MONSTER_SLOTS
    beqz    v0, @@return
    sll     s1, s4, 5
    li      v0, SmallStates
    addu    s1, s1, v0

    move    a0, s0
    jal     SmallOthers             ; s5 = others in this area, before us in the order of places
    move    a1, s3
    move    s5, v0

    lw      t0, UNIT_FLAGS(s0)
    lui     t1, hi(SMALL_SEEN)
    and     v0, t0, t1
    bnez    v0, @@seen
    or      t0, t0, t1
    ; A new one
    sw      t0, UNIT_FLAGS(s0)
    lhu     t2, SS_SENT(s1)         ; goes on, or the others take the first for an old one
    sw      zero, 0(s1)
    sw      zero, 4(s1)
    sw      s2, SS_TOLD(s1)
    sw      zero, 12(s1)
    sh      t2, SS_SENT(s1)
    sw      zero, SS_AGAIN(s1)
    sw      zero, SS_DOES(s1)
    beqz    v1, @@take              ; nobody else in the area
    li      v0, 0xFF
    sb      v0, SS_OWNER(s1)
    sb      zero, UNIT_MINE(s0)
@@seen:
    ; Shared as large ones, if anybody can hear it
    move    a0, s2
    jal     SmallAnybody
    move    a1, s3
    lw      t0, UNIT_FLAGS(s0)
    bnez    v0, @@share
    ori     t1, t0, UNIT_SHARED
    lh      v0, UNIT_PENDING(s0)    ; an action that is still to start needs it
    lh      v1, UNIT_PENDING + 0x2C(s0)
    or      v0, v0, v1
    bnez    v0, @@shared
    li      v0, ~UNIT_SHARED
    and     t1, t0, v0
@@share:
    sw      t1, UNIT_FLAGS(s0)
@@shared:
    lbu     v0, UNIT_MINE(s0)
    bnez    v0, @@mine
    nop

    ; Another one leads: is that hunter still here, and heard?
    lbu     a0, SS_OWNER(s1)
    sltiu   v0, a0, 4
    beqz    v0, @@nobody
    nop
    jal     SmallIsHere
    lbu     a1, UNIT_AREA(s0)
    beqz    v0, @@nobody
    nop
    lw      v0, SS_HEARD(s1)
    subu    v0, v0, s2
    sltiu   v0, v0, SMALL_QUIET
    beqz    v0, @@nobody
    nop
    b       @@return
    sb      zero, SS_WAIT(s1)
@@nobody:
    li      v0, 0xFF
    sb      v0, SS_OWNER(s1)
    lbu     v0, SS_SYNCED(s1)
    bnez    v0, @@turn
    li      s4, 1
    li      s4, SMALL_LISTEN
@@turn:
    sll     v0, s5, 3               ; who comes first in the order of places takes it, the next only if that one does not
    addu    s4, s4, v0
    lbu     v0, SS_WAIT(s1)
    addiu   v0, v0, 1
    sb      v0, SS_WAIT(s1)
    sltu    v0, v0, s4
    bnez    v0, @@return
    nop
@@take:
    li      v0, 1
    sb      v0, UNIT_MINE(s0)
    sb      s3, UNIT_LEADER(s0)
    sb      s3, SS_OWNER(s1)
    sb      zero, SS_WAIT(s1)
    b       @@tell
    sb      v0, SS_SYNCED(s1)
@@mine:
    ; Told is what it really does: the game starts many actions of small ones without a message
    lhu     t0, UNIT_CLASS(s0)
    lhu     t1, UNIT_SEED(s0)       ; another one with each start
    sll     t1, t1, 16
    or      t0, t0, t1
    lw      t1, SS_DOES(s1)
    beq     t0, t1, @@again
    lhu     v0, SS_SENT(s1)
    sw      t0, SS_DOES(s1)
    addiu   v0, v0, 1
    sh      v0, SS_SENT(s1)
    li      v0, SMALL_REPEATS*2 + 1
    sb      v0, SS_AGAIN(s1)
    sw      s2, SS_TOLD(s1)
    jal     SmallSlot
    lhu     a2, UNIT_PLACE(s0)
    move    a0, s0
    move    a1, s3
    jal     SmallTell
    li      a3, SMALL_ACTION
    b       @@return
    nop
@@again:
    lbu     v0, SS_AGAIN(s1)
    beqz    v0, @@time
    addiu   v1, v0, -1
    andi    v0, v1, 1               ; every other step
    bnez    v0, @@time
    sb      v1, SS_AGAIN(s1)
    jal     SmallSlot
    lhu     a2, UNIT_PLACE(s0)
    move    a0, a2
    jal     SmallSend
    li      a1, SMALL_SIZE
@@time:
    lw      v0, SS_TOLD(s1)
    subu    v0, v0, s2
    sltiu   v0, v0, SMALL_TELL
    bnez    v0, @@return
    nop
@@tell:
    sw      s2, SS_TOLD(s1)
    move    a0, s0
    move    a1, s3
    li      a2, SmallNow
    jal     SmallTell
    li      a3, SMALL_STATE
    b       @@return
    nop
@@large:
    move    a0, s0
    lw      s5, 0x24(sp)
    lw      s4, 0x28(sp)
    lw      s3, 0x2C(sp)
    lw      s2, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    j       MonsterLeader
    addiu   sp, sp, 0x40
@@return:
    lw      s5, 0x24(sp)
    lw      s4, 0x28(sp)
    lw      s3, 0x2C(sp)
    lw      s2, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; (unit): v0 = 1 if it is one the game does not share and that does something. Keeps a0
SmallIs:
    lbu     v1, UNIT_ID(a0)
    li      v0, 400
    mult    v1, v0
    mflo    v0
    li      t0, MONSTER_SHARED
    addu    t0, t0, v0
    lbu     v0, 0(t0)
    andi    v0, v0, 1
    bnez    v0, @@no
    li      v0, ID_ROCK
    beq     v1, v0, @@no
    li      v0, ID_ELDER
    beq     v1, v0, @@no
    li      v0, ID_CART             ; each game drives its own: led by this, it never lets the hunter out
    beq     v1, v0, @@no
    nop
    jr      ra
    li      v0, 1
@@no:
    jr      ra
    li      v0, 0

; (place, area): v0 = 1 if a hunter of that place is in the quest and in the area. Uses only v0, v1 and t8
SmallIsHere:
    li      v0, 44
    mult    a0, v0
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    mflo    v1
    addu    v0, v0, v1
    lbu     v0, SAVE_PLACE_USED(v0)
    beqz    v0, @@return
    lui     v0, hi(HUNTERS_PTR)
    lw      v0, lo(HUNTERS_PTR)(v0)
    sll     v1, a0, 2
    addu    v0, v0, v1
    lw      v0, 0x0C(v0)
    beqz    v0, @@return
    nop
    lbu     v0, UNIT_AREA(v0)
    xor     v0, v0, a1
    sltiu   v0, v0, 1
@@return:
    jr      ra
    nop

; (unit, own place): v1 = other hunters in its area, v0 = those of them with a lower place
SmallOthers:
    move    t9, ra
    move    t0, a1
    lbu     a1, UNIT_AREA(a0)
    li      a0, 0
    li      t1, 0
    li      t2, 0
@@place:
    beq     a0, t0, @@next
    nop
    jal     SmallIsHere
    nop
    addu    t1, t1, v0
    sltu    v1, a0, t0
    and     v0, v0, v1
    addu    t2, t2, v0
@@next:
    addiu   a0, a0, 1
    sltiu   v0, a0, 4
    bnez    v0, @@place
    nop
    move    v1, t1
    jr      t9
    move    v0, t2

; (step, own place): v0 = 1 if another hunter with the mod was heard lately
SmallAnybody:
    li      t0, SmallHeard
    li      t1, 0
@@place:
    beq     t1, a1, @@next
    lw      v0, 0(t0)
    subu    v0, v0, a0
    sltiu   v0, v0, SMALL_KNOWN
    bnez    v0, @@return
    nop
@@next:
    addiu   t1, t1, 1
    sltiu   v0, t1, 4
    bnez    v0, @@place
    addiu   t0, t0, 4
    li      v0, 0
@@return:
    jr      ra
    nop

; (data, length): to everybody around
SmallSend:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    move    a3, a0
    move    t0, a1
    li      v0, PingGate
    lw      a0, PG_SOCKET(v0)
    blez    a0, @@return
    li      a2, PING_PORT
    li      a1, PingAll
    li      t1, 0
    jal     SendPing
    li      t2, 1
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a2 = number of a monster): a2 = its last action in SmallOut
SmallSlot:
    li      v0, SMALL_SIZE
    mult    a2, v0
    mflo    v0
    li      a2, SmallOut
    jr      ra
    addu    a2, a2, v0

; (unit, own place, where to write it, kind), s1 = its state: what it does now, to everybody
SmallTell:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s0, 0x08(sp)
    sw      s4, 0x04(sp)
    move    s0, a0
    move    s4, a2
    li      v0, PING_MARK
    sw      v0, 0(s4)
    sw      a3, SM_KIND(s4)
    sb      a1, SM_PLACE(s4)
    lbu     v0, UNIT_ID(s0)
    sb      v0, SM_SPECIES(s4)
    lhu     v0, SS_SENT(s1)
    sh      v0, SM_NUMBER(s4)
    lbu     v0, UNIT_CLASS(s0)
    sltiu   v0, v0, 4
    li      v1, 1 << 16             ; GM_KIND: 1, or 3 for hurt and dying
    bnez    v0, @@kind
    nop
    li      v1, 3 << 16
@@kind:
    move    v0, v1
    sw      v0, SM_BODY(s4)
    lhu     v0, UNIT_PLACE(s0)
    sb      v0, SM_BODY + GM_SLOT(s4)
    lbu     v0, UNIT_TARGET(s0)
    sb      v0, SM_BODY + GM_TARGET(s4)
    lbu     v0, UNIT_TARGET + 1(s0)
    sb      v0, SM_BODY + GM_TARGET + 1(s4)
    lbu     v0, UNIT_TARGET + 2(s0)
    sb      v0, SM_BODY + GM_TARGET + 2(s4)
    lw      v0, UNIT_SPOT(s0)
    sw      v0, SM_BODY + GM_PLACE(s4)
    lw      v0, UNIT_SPOT + 4(s0)
    sw      v0, SM_BODY + GM_PLACE + 4(s4)
    lw      v0, UNIT_SPOT + 8(s0)
    sw      v0, SM_BODY + GM_PLACE + 8(s4)
    lhu     v0, UNIT_HP(s0)
    sh      v0, SM_BODY + GM_HEALTH(s4)
    lw      v0, UNIT_TURN(s0)
    sh      v0, SM_BODY + GM_TURN(s4)
    lw      v0, UNIT_TURN + 4(s0)
    sh      v0, SM_BODY + GM_TURN + 2(s4)
    lw      v0, UNIT_TURN + 8(s0)
    sh      v0, SM_BODY + GM_TURN + 4(s4)
    sh      zero, SM_BODY + GM_TURN + 6(s4)
    lbu     v0, UNIT_CLASS(s0)
    sb      v0, SM_BODY + GM_ACTION(s4)
    lbu     v0, UNIT_ACTION(s0)
    sb      v0, SM_BODY + GM_ACTION + 1(s4)
    lbu     v0, UNIT_AREA(s0)
    sb      v0, SM_BODY + GM_AREA(s4)
    lbu     v0, UNIT_MOOD(s0)
    sb      v0, SM_BODY + GM_MOOD(s4)
    lw      v0, UNIT_430(s0)
    sh      v0, SM_BODY + GM_430(s4)
    lhu     v0, UNIT_SEED(s0)
    sh      v0, SM_BODY + GM_SEED(s4)
    sw      zero, SM_BODY + 0x28(s4)
    jal     MonsterParts
    move    a0, s0
    andi    v0, v0, 0xFF
    sh      v0, SM_BODY + GM_PARTS(s4)
    lbu     v0, UNIT_4D6(s0)
    sltu    v0, zero, v0
    sb      v0, SM_BODY + 0x29(s4)
    move    a0, s4
    jal     SmallSend
    li      a1, SMALL_SIZE
    lw      s4, 0x04(sp)
    lw      s0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (step, own place): all that came
SmallRead:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    move    s2, a0
    move    s3, a1
@@next:
    li      s0, SmallDone
    lw      t0, -4(s0)              ; SmallHead
    lw      t1, 0(s0)
    beq     t0, t1, @@return
.if DEBUG_BUILD
    nop
    jal     SystemTimeLow
    nop
    li      s0, SmallDone
    lw      t0, -4(s0)
    lw      t1, 0(s0)
    andi    v1, t1, SMALL_IN - 1
    sll     v1, v1, 2
    li      t2, SmallWhen
    addu    t2, t2, v1
    lw      t2, 0(t2)
    subu    v0, v0, t2
    li      v1, SmallDelay
    lw      v1, 0(v1)
    sltu    v0, v0, v1
    bnez    v0, @@return
.endif
    subu    t2, t0, t1
    sltiu   v0, t2, SMALL_IN - 8
    bnez    v0, @@there
    nop
    addiu   t1, t0, -(SMALL_IN - 8) ; too many: the oldest are written over already
@@there:
    addiu   v0, t1, 1
    sw      v0, 0(s0)
    andi    t1, t1, SMALL_IN - 1
    sll     t1, t1, 6
    li      s1, SmallIn
    addu    s1, s1, t1
    ; From a hunter of this quest?
    lbu     a0, 8 + SM_PLACE(s1)
    sltiu   v0, a0, 4
    beqz    v0, @@next
    nop
    beq     a0, s3, @@next
    li      v0, MEMBER_SIZE
    mult    a0, v0
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    beqz    v0, @@next
    mflo    v1
    addu    v0, v0, v1
    lbu     t1, QUEST_MEMBERS(v0)
    lbu     t2, 0(s1)
    bne     t1, t2, @@next
    lhu     t1, QUEST_MEMBERS + 2(v0)
    lhu     t2, 2(s1)
    bne     t1, t2, @@next
    lhu     t1, QUEST_MEMBERS + 4(v0)
    lhu     t2, 4(s1)
    bne     t1, t2, @@next
    sll     v0, a0, 2
    li      v1, SmallHeard
    addu    v0, v0, v1
    sw      s2, 0(v0)
    lw      v0, 8 + SM_KIND(s1)
    li      v1, SMALL_HERE
    beq     v0, v1, @@next
    addiu   a0, s1, 8
    move    a1, s2
    jal     SmallApply
    move    a2, s3
    b       @@next
    nop
@@return:
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (message, step, own place)
SmallApply:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    move    s1, a0
    lbu     t0, SM_BODY + GM_SLOT(s1)
    sltiu   v0, t0, MONSTER_SLOTS
    beqz    v0, @@return
    sll     s2, t0, 5
    li      v0, SmallStates
    addu    s2, s2, v0
    lui     v0, hi(MONSTERS_PTR)
    lw      v0, lo(MONSTERS_PTR)(v0)
    beqz    v0, @@return
    sll     t0, t0, 2
    addu    v0, v0, t0
    lw      s0, MONSTERS_FIRST(v0)
    beqz    s0, @@return
    lui     v1, hi(SMALL_SEEN)
    ; The same animal in the same area, and known to SmallTick
    lw      v0, UNIT_FLAGS(s0)
    and     v0, v0, v1
    beqz    v0, @@return
    lbu     v0, UNIT_ID(s0)
    lbu     v1, SM_SPECIES(s1)
    bne     v0, v1, @@return
    lbu     v0, UNIT_AREA(s0)
    lbu     v1, SM_BODY + GM_AREA(s1)
    bne     v0, v1, @@return
    lbu     t1, SM_PLACE(s1)
    lbu     v0, UNIT_MINE(s0)
    beqz    v0, @@led
    sltu    v0, t1, a2
    beqz    v0, @@return            ; both lead: the lower place stays
    nop
    sb      zero, UNIT_MINE(s0)
    sb      zero, SS_AGAIN(s2)
    sb      zero, SS_OTHER(s2)
@@led:
    lbu     v0, SS_OWNER(s2)
    beq     v0, t1, @@same
    sltu    v0, v0, t1              ; not known yet is 0xFF
    bnez    v0, @@return            ; two say they lead: we follow the lower one, as they will
    nop
    sb      t1, SS_OWNER(s2)
    sb      t1, UNIT_LEADER(s0)
    sb      zero, SS_SYNCED(s2)
    sb      zero, SS_OTHER(s2)
    sb      zero, SS_WAIT(s2)
@@same:
    sw      a1, SS_HEARD(s2)
    lbu     t2, UNIT_CLASS(s0)
    li      v0, ACTION_DEAD
    beq     t2, v0, @@dead
    lw      v0, SM_KIND(s1)
    li      v1, SMALL_STATE
    beq     v0, v1, @@state
    nop

    ; An action
    lbu     v0, SS_SYNCED(s2)
    lhu     t0, SM_NUMBER(s1)
    beqz    v0, @@fresh
    lhu     t1, SS_GOT(s2)
    subu    t1, t0, t1
    seh     t1, t1
    blez    t1, @@return            ; had it already
    nop
@@fresh:
    sh      t0, SS_GOT(s2)
    li      v0, 1
    sb      v0, SS_SYNCED(s2)
    sb      zero, SS_OTHER(s2)
@@apply:
    move    a0, s0
    li      a1, 0
    jal     MonsterApply
    addiu   a2, s1, SM_BODY
    lhu     v0, SM_BODY + GM_SEED(s1)
    b       @@return
    sh      v0, UNIT_SEED(s0)       ; starting it drew one of our own
@@dead:
    ; The game told us first, but only that it died, not from where and in which direction: it has to fall the same way.
    ; The seed tells if that is done. Never back to life
    lbu     t0, SM_BODY + GM_ACTION(s1)
    bne     t0, t2, @@return
    lhu     t1, SM_BODY + GM_SEED(s1)
    lhu     v0, UNIT_SEED(s0)
    beq     v0, t1, @@body
    lbu     v0, SS_DIED(s2)
    bnez    v0, @@return
    li      v0, 1
    b       @@apply
    sb      v0, SS_DIED(s2)
@@body:
    lw      v0, SM_KIND(s1)         ; it falls the same way: in the end it has to lie in the same place as well
    li      v1, SMALL_STATE
    beq     v0, v1, @@spot
    nop
    b       @@return
    nop

@@state:
    li      v0, ACTION_DEAD
    lbu     t0, SM_BODY + GM_ACTION(s1)
    bne     t0, v0, @@lives
    li      v0, 3
    b       @@apply                 ; it died there
    sb      v0, SM_BODY + GM_KIND(s1)
@@lives:
    lbu     v0, SS_SYNCED(s2)
    bnez    v0, @@known
    lbu     t1, SM_BODY + GM_ACTION + 1(s1)
    lhu     v0, SM_NUMBER(s1)       ; each leader has numbers of its own
    b       @@whole
    sh      v0, SS_GOT(s2)
@@known:
    lbu     t3, UNIT_ACTION(s0)
    bne     t0, t2, @@differs
    nop
    bne     t1, t3, @@differs
    nop
    sb      zero, SS_OTHER(s2)
    ; The same action: only if it is off
@@spot:
    lwc1    f0, UNIT_SPOT(s0)
    lwc1    f1, SM_BODY + GM_PLACE(s1)
    sub.s   f0, f0, f1
    mul.s   f0, f0, f0
    lwc1    f2, UNIT_SPOT + 8(s0)
    lwc1    f1, SM_BODY + GM_PLACE + 8(s1)
    sub.s   f2, f2, f1
    mul.s   f2, f2, f2
    add.s   f0, f0, f2
    li      v0, SMALL_FAR*SMALL_FAR
    mtc1    v0, f1
    cvt.s.w f1, f1
    c.lt.s  f1, f0
    nop
    bc1t    @@place
    li      v0, SMALL_NEAR*SMALL_NEAR
    mtc1    v0, f1
    cvt.s.w f1, f1
    c.lt.s  f1, f0
    nop
    bc1f    @@health
    lui     v0, 0x3E80              ; a quarter of the way
    mtc1    v0, f3
    lwc1    f0, UNIT_SPOT(s0)
    lwc1    f1, SM_BODY + GM_PLACE(s1)
    sub.s   f1, f1, f0
    mul.s   f1, f1, f3
    add.s   f0, f0, f1
    swc1    f0, UNIT_SPOT(s0)
    lwc1    f0, UNIT_SPOT + 8(s0)
    lwc1    f1, SM_BODY + GM_PLACE + 8(s1)
    sub.s   f1, f1, f0
    mul.s   f1, f1, f3
    add.s   f0, f0, f1
    b       @@health
    swc1    f0, UNIT_SPOT + 8(s0)
@@place:
    lw      v0, SM_BODY + GM_PLACE(s1)
    sw      v0, UNIT_SPOT(s0)
    lw      v0, SM_BODY + GM_PLACE + 4(s1)
    sw      v0, UNIT_SPOT + 4(s0)
    lw      v0, SM_BODY + GM_PLACE + 8(s1)
    sw      v0, UNIT_SPOT + 8(s0)
    lhu     v0, SM_BODY + GM_TURN + 2(s1)
    b       @@health
    sw      v0, UNIT_TURN + 4(s0)
@@differs:
    lbu     v0, SS_OTHER(s2)
    addiu   v0, v0, 1
    sb      v0, SS_OTHER(s2)
    sltiu   v0, v0, 4
    bnez    v0, @@health            ; it may be about to change
    nop
@@whole:
    li      v0, 1
    sb      v0, SS_SYNCED(s2)
    b       @@apply
    sb      zero, SS_OTHER(s2)
@@health:
    lh      v0, SM_BODY + GM_HEALTH(s1)
    blez    v0, @@return
    nop
    sh      v0, UNIT_HP(s0)
@@return:
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30
