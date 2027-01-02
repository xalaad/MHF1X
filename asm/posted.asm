; A quest that was posted before a hunter came into the hall: the game asks for those once, on the way in, and may get none, so
; that hunter sees a poster but no quest. The poster's game therefore tells its quest again and again over the channel of the
; ping, and who lacks it adds it with the game's own code. The game takes it away as always.
; A hunter with the original game tells it only when it is posted or when somebody asks, as the game's own quest board does when it
; opens. So whoever sees a hunter with a waiting quest that is not known asks the hall the same way.

POSTED_SIZE     equ (4 + PQ_SIZE)       ; mark, record
POSTED_EVERY    equ 1500000
ASK_EVERY       equ 4000000
POSTED_MOST     equ 10                  ; the game's room for quests
AddPosted       equ 0x08880198          ; (network, record)

; Once a frame with a network: s1 = network. On the way into a hall the game still has the quests of the last one, and keeps them
PostedEnter:
    li      t0, Posted
    lbu     v0, NETWORK_STATE_(s1)
    lw      v1, 8(t0)
    bnez    v1, @@return
    sw      v0, 8(t0)
    addiu   v0, v0, -1
    bnez    v0, @@return
    nop
    sb      zero, NW_QUESTS(s1)
    sw      zero, 4(t0)
    sw      zero, 12(t0)
@@return:
    jr      ra
    nop

; Once a frame in a hall: s1 = network
PostedFrame:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lbu     v0, NETWORK_STATE_(s1)
    li      v1, 2
    beq     v0, v1, @@take
    addiu   v0, v0, -3
    sltiu   v0, v0, 2
    beqz    v0, @@return
    lbu     v0, NW_POSTED(s1)
    beqz    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    li      t0, Posted
    lw      v1, 0(t0)
    subu    v1, v0, v1
    li      t1, POSTED_EVERY
    sltu    v1, v1, t1
    bnez    v1, @@return
    nop
    sw      v0, 0(t0)
    li      a0, PingOwn
    jal     PostedFind
    nop
    beqz    v0, @@return
    move    a1, v0
    li      a0, PostedOut + 4
    jal     CopyBytes
    li      a2, PQ_SIZE
    li      v0, PingGate
    lw      a0, PG_SOCKET(v0)
    li      a1, PingAll
    li      a2, PING_PORT
    li      a3, PostedOut
    li      t0, POSTED_SIZE
    li      t1, 0
    jal     SendPing
    li      t2, 1
    b       @@return
    nop
@@take:
    jal     PostedMissing
    nop
    li      t0, Posted
    lw      v0, 4(t0)
    beqz    v0, @@return
    lb      v0, NW_QUESTS(s1)
    slti    v0, v0, POSTED_MOST
    beqz    v0, @@taken
    nop
    li      a0, PostedIn
    jal     PostedFind
    nop
    bnez    v0, @@taken             ; known
    nop
    ; Its poster is in this hall and still waits: the message may be older than that
    li      a0, PostedIn
    lb      t0, MEMBER_COUNT(s1)
    addiu   t1, s1, HALL_MEMBERS
@@member:
    blez    t0, @@taken
    lbu     v0, MEMBER_STATE(t1)
    addiu   v0, v0, -3
    sltiu   v0, v0, 2
    beqz    v0, @@next
    lhu     v0, 0(t1)
    lhu     v1, 0(a0)
    bne     v0, v1, @@next
    lhu     v0, 2(t1)
    lhu     v1, 2(a0)
    bne     v0, v1, @@next
    lhu     v0, 4(t1)
    lhu     v1, 4(a0)
    bne     v0, v1, @@next
    lhu     v0, MEMBER_PARTY(t1)
    lhu     v1, 0(a0)
    bne     v0, v1, @@next
    lhu     v0, MEMBER_PARTY+4(t1)
    lhu     v1, 4(a0)
    beq     v0, v1, @@add
    nop
@@next:
    addiu   t0, t0, -1
    b       @@member
    addiu   t1, t1, MEMBER_SIZE
@@add:
    move    a1, a0
    jal     AddPosted
    move    a0, s1
@@taken:
    li      t0, Posted
    sw      zero, 4(t0)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Asks the hall if somebody in it has a waiting quest that is not known. s1 = network
PostedMissing:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lb      a2, MEMBER_COUNT(s1)
    addiu   a0, s1, HALL_MEMBERS
@@member:
    blez    a2, @@return
    lbu     v0, MEMBER_STATE(a0)
    addiu   v0, v0, -3
    sltiu   v0, v0, 2
    beqz    v0, @@next
    lhu     v0, MEMBER_PARTY(a0)
    lhu     v1, 0(a0)
    bne     v0, v1, @@next          ; the quest of somebody else
    lhu     v0, MEMBER_PARTY+2(a0)
    lhu     v1, 2(a0)
    bne     v0, v1, @@next
    lhu     v0, MEMBER_PARTY+4(a0)
    lhu     v1, 4(a0)
    bne     v0, v1, @@next
    nop
    jal     PostedFind
    nop
    beqz    v0, @@missing
    nop
@@next:
    addiu   a2, a2, -1
    b       @@member
    addiu   a0, a0, MEMBER_SIZE
@@missing:
    jal     SystemTimeLow
    nop
    li      t0, Posted
    lw      v1, 12(t0)
    beqz    v1, @@ask               ; the first time at once
    subu    v1, v0, v1
    li      t1, ASK_EVERY
    sltu    v1, v1, t1
    bnez    v1, @@return
    nop
@@ask:
    ori     v0, v0, 1
    sw      v0, 12(t0)
    li      v0, ASK_RUNS
    lbu     v0, 0(v0)
    bnez    v0, @@return
    nop
    li      a0, PostedAnswer
    jal     GameAskHall
    move    a1, s1
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The answers are there: (what the game gives, with the network it was asked for)
PostedAnswer:
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lw      v1, 8(a0)
    bne     v0, v1, @@return        ; the hunter is no longer online
    nop
    j       GamePosted
    nop
@@return:
    jr      ra
    nop

; The game's own board asks: (network). If we have asked just now, it waits for that answer, as there is room for one question
PostedAsk:
    li      v0, ASK_RUNS
    lbu     v0, 0(v0)
    bnez    v0, @@runs
    nop
    j       GameAskPosted
    nop
@@runs:
    lw      v0, 0xC4C(a0)
    ori     v0, v0, 0x40            ; GamePosted takes it away
    jr      ra
    sw      v0, 0xC4C(a0)

; (a0 = an address), s1 = network: v0 = the record of its quest in this hall, or 0
PostedFind:
    lb      t0, NW_QUESTS(s1)
    addiu   v0, s1, NW_QUEST
@@record:
    blez    t0, @@none
    lhu     t1, 0(v0)
    lhu     t2, 0(a0)
    bne     t1, t2, @@next
    lhu     t1, 2(v0)
    lhu     t2, 2(a0)
    bne     t1, t2, @@next
    lhu     t1, 4(v0)
    lhu     t2, 4(a0)
    beq     t1, t2, @@return
    nop
@@next:
    addiu   t0, t0, -1
    b       @@record
    addiu   v0, v0, PQ_SIZE
@@none:
    li      v0, 0
@@return:
    jr      ra
    nop

; In the thread of the ping: PingIn starts with POSTED_MARK
PostedTake:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, PingLength
    lw      t0, 0(t0)
    li      v0, POSTED_SIZE
    bne     t0, v0, @@return
    nop
    li      t1, Posted
    lw      v0, 4(t1)
    bnez    v0, @@return            ; the game has not looked at the last one yet
    nop
    li      a0, PostedIn
    li      a1, PingIn + 4
    jal     CopyBytes
    li      a2, PQ_SIZE
    li      t1, Posted
    li      v0, 1
    sw      v0, 4(t1)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
Posted:         .word 0, 0, 0, 0        ; when it was told last; 1: PostedIn is filled; the network's last state; when we asked last
PostedOut:      .word POSTED_MARK
                .fill PQ_SIZE
PostedIn:       .fill PQ_SIZE
