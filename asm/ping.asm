; The ping between hunters who have the mod. The game does not measure any, so the mod opens a data channel of its own beside the
; game's: a thread asks everybody around twice a second and answers whoever asks. It works wherever the game's own data goes,
; directly or through a relay, and hunters without the mod notice nothing.
; Here: the thread, in the memory behind the game's. The gate (ping_gate.asm) tells when the network is there.

PING_PORT       equ 0x4D58              ; "MX"
PING_MARK       equ 0x5058484D          ; "MHXP"
PING_ROOM       equ 512                 ; the longest message, late.asm
PING_SIZE       equ 12                  ; mark, 0 = question or 1 = answer, the asker's clock
PING_EVERY      equ 500000              ; microseconds
PING_LOST       equ 4000000             ; nothing heard for so long: the connection is bad
PING_GONE       equ 20000000            ; for so long: the hunter is forgotten
WOULD_BLOCK     equ 0x80410709

; Per hunter heard of
PEER_MAC        equ 0                   ; 6 bytes
PEER_HEARD      equ 8                   ; clock
PEER_NEXT       equ 12                  ; which of the times is the oldest
PEER_TIMES      equ 16                  ; the last 4 answers took so long, in microseconds. -1 = none yet
PEER_SIZE       equ 32
PEERS_MOST           equ 8

.if DEBUG_BUILD                         ; bugs.asm keeps the last messages
SendPing        equ BugSendPing
TakePing        equ BugTakePing
.else
SendPing        equ PdpSend          ; (channel, address, port, data, length, 0, 1)
TakePing        equ FromPdp
.endif

.align 4
PingName:       .asciiz "mhf1x_ping"
.align 4
PingAll:        .word 0xFFFFFFFF, 0x0000FFFF
PingOwn:        .word 0, 0              ; the own network address
PingFrom:       .word 0, 0
PingFromPort:   .word 0
PingLength:     .word 0
PingAsked:      .word 0                 ; clock
PingIn:         .fill PING_ROOM
PingOut:        .word PING_MARK, 0, 0
Peers:          .fill PEERS_MOST*PEER_SIZE

; Once, as soon as this is in the memory
PingStart:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, PingName
    li      a1, PingThread
    li      a2, 0x18                ; before the game's own, which wait for the picture
    li      a3, 0x1000
    li      t0, 0
    jal     CreateThread
    li      t1, 0
    blez    v0, @@return            ; then there is no ping, and the rest works
    move    a0, v0
    li      a1, 0
    jal     StartThread
    li      a2, 0
    li      v1, PingGate
    li      v0, 1
    sw      v0, PG_READY(v1)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

PingThread:
    addiu   sp, sp, -0x20
    li      s0, PingGate
@@loop:
    lw      v0, PG_NETWORK(s0)
    beqz    v0, @@rest
    lw      s1, PG_SOCKET(s0)
    bgtz    s1, @@receive
    nop
    ; The channel is opened in a hall: before that the system refuses it
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lui     v1, 0x0880
    sltu    v1, v0, v1
    bnez    v1, @@rest
    lui     v1, 0x0A00
    sltu    v1, v0, v1
    beqz    v1, @@rest
    andi    v1, v0, 3
    bnez    v1, @@rest
    nop
    lb      v0, MEMBER_COUNT(v0)
    blez    v0, @@rest
    nop
    li      a0, PingOwn
    jal     GetLocalAddress
    nop
    li      a0, PingOwn
    bltz    v0, @@wait
    nop
    li      a1, PING_PORT
    li      a2, 0x2000
    jal     PdpCreate
    li      a3, 0
    blez    v0, @@wait
    move    s1, v0
    sw      s1, PG_SOCKET(s0)
@@receive:
    li      s2, 32                  ; so many at once at most
@@next:
    li      v0, PING_ROOM
    li      t0, PingLength
    sw      v0, 0(t0)
    move    a0, s1
    li      a1, PingFrom
    li      a2, PingFromPort
    li      a3, PingIn
    li      t1, 0
    jal     TakePing
    li      t2, 1
    li      v1, WOULD_BLOCK
    bltz    v0, @@nothing
    nop
    jal     PingTake
    move    a0, s1
    addiu   s2, s2, -1
    bgtz    s2, @@next
    nop
    b       @@ask
    nop
@@nothing:
    beq     v0, v1, @@ask
    nop
    ; The channel is gone or broken: another one, a little later
    lw      v0, PG_SOCKET(s0)
    bne     v0, s1, @@wait          ; the gate has closed it
    nop
    sw      zero, PG_SOCKET(s0)
    move    a0, s1
    jal     PdpDelete
    li      a1, 0
@@wait:
    li      a0, 1000000
    jal     DelayThread
    nop
    b       @@loop
    nop
@@rest:
    li      a0, 200000
    jal     DelayThread
    nop
    b       @@loop
    nop
@@ask:
    jal     SystemTimeLow
    nop
    li      t0, PingAsked
    lw      v1, 0(t0)
    subu    v1, v0, v1
    li      t1, PING_EVERY
    sltu    v1, v1, t1
    bnez    v1, @@asked
    move    s3, v0
    sw      v0, 0(t0)
    jal     PingForget
    move    a0, s3
    li      a3, PingOut
    sw      s3, 8(a3)
    move    a0, s1
    li      a1, PingAll
    li      a2, PING_PORT
    li      t0, PING_SIZE
    li      t1, 0
    jal     SendPing
    li      t2, 1
@@asked:
.if DEBUG_BUILD
    jal     BugWatch
    nop
.endif
    li      a0, 4000
    jal     DelayThread
    nop
    b       @@loop
    nop

; (a0 = socket): what came is in PingIn, from PingFrom
PingTake:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    move    s1, a0
    li      t0, PingLength
    lw      v0, 0(t0)
    li      v1, PING_SIZE
    li      s0, PingIn
    bne     v0, v1, @@small
    nop
    lw      v0, 0(s0)
    li      v1, PING_MARK
    bne     v0, v1, @@return
    lw      v0, 4(s0)
    beqz    v0, @@asks
    li      v1, 1
    bne     v0, v1, @@small
    li      v0, PING_SIZE
    jal     PingPeer
    li      a0, 1
    beqz    v0, @@return
    move    s1, v0
    jal     SystemTimeLow
    nop
    sw      v0, PEER_HEARD(s1)
    lw      v1, 8(s0)
    subu    v0, v0, v1
    li      v1, PING_LOST
    sltu    v1, v0, v1
    beqz    v1, @@return            ; too old, or not our own clock
    lw      v1, PEER_NEXT(s1)
    sll     t0, v1, 2
    addu    t0, s1, t0
    sw      v0, PEER_TIMES(t0)
    addiu   v1, v1, 1
    andi    v1, v1, 3
    b       @@return
    sw      v1, PEER_NEXT(s1)
@@asks:
    li      v0, 1
    sw      v0, 4(s0)
    move    a0, s1
    li      a1, PingFrom
    li      a2, PING_PORT
    move    a3, s0
    li      t0, PING_SIZE
    li      t1, 0
    jal     SendPing
    li      t2, 1
    b       @@return
    nop
@@small:
.if DEBUG_BUILD
    jal     BugTake                 ; bugs.asm
    nop
    li      t0, PingLength
    lw      v0, 0(t0)
.endif
    jal     SmallTake               ; small.asm
    nop
    jal     LateTake                ; late.asm
    nop
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = 1: make a new one if there is none): v0 = the hunter PingFrom, or 0
PingPeer:
    li      t0, PingFrom
    lw      t1, 0(t0)
    lhu     t2, 4(t0)
; (t1, t2 = network address, a0 as above)
PingFind:
    li      v0, Peers
    li      t3, PEERS_MOST
    li      t4, 0
@@peer:
    lw      t5, PEER_MAC(v0)
    lhu     t6, PEER_MAC+4(v0)
    or      t7, t5, t6
    bnez    t7, @@used
    nop
    bnez    t4, @@used
    nop
    move    t4, v0                  ; the first free one
@@used:
    bne     t5, t1, @@other
    addiu   t3, t3, -1
    beq     t6, t2, @@return
    nop
@@other:
    bnez    t3, @@peer
    addiu   v0, v0, PEER_SIZE
    li      v0, 0
    beqz    a0, @@return
    nop
    beqz    t4, @@return
    li      t3, -1
    sw      t3, PEER_TIMES(t4)
    sw      t3, PEER_TIMES+4(t4)
    sw      t3, PEER_TIMES+8(t4)
    sw      t3, PEER_TIMES+12(t4)
    sw      zero, PEER_NEXT(t4)
    sh      t2, PEER_MAC+4(t4)
    sw      t1, PEER_MAC(t4)
    move    v0, t4
@@return:
    jr      ra
    nop

; (a0 = clock): forgets who has not been heard for long
PingForget:
    li      t0, Peers
    li      t1, PEERS_MOST
    li      t2, PING_GONE
@@peer:
    lw      v0, PEER_HEARD(t0)
    subu    v0, a0, v0
    sltu    v0, t2, v0
    beqz    v0, @@next
    addiu   t1, t1, -1
    sw      zero, PEER_MAC(t0)
    sw      zero, PEER_MAC+4(t0)
@@next:
    bnez    t1, @@peer
    addiu   t0, t0, PEER_SIZE
    jr      ra
    nop

; (a0 = hunter from PingFind, a1 = clock): v0 = milliseconds, -2 = nothing heard for some seconds.
; The best of the last four: the game runs in steps of a picture, which makes the others too long.
PingBest:
    lw      v0, PEER_HEARD(a0)
    subu    v0, a1, v0
    li      v1, PING_LOST
    sltu    v0, v0, v1
    beqz    v0, @@return
    li      v0, -2
    li      v0, -1
    li      t0, 4
@@time:
    lw      v1, PEER_TIMES(a0)
    sltu    t1, v1, v0
    bnezl   t1, @@next
    move    v0, v1
@@next:
    addiu   t0, t0, -1
    bnez    t0, @@time
    addiu   a0, a0, 4
    li      v1, 1000
    divu    v0, v1
    mflo    v0
    sltiu   v1, v0, 1000
    beqz    v1, @@most
    nop
    bnez    v0, @@return
    nop
    li      v0, 1
@@return:
    jr      ra
    nop
@@most:
    jr      ra
    li      v0, 999

; (a0 = network address of a hunter): v0 = milliseconds, -1 = never heard, -2 = lost. For our own: the average of the others
PingOf:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    sw      s3, 0x0C(sp)
    lw      s0, 0(a0)
    lhu     s1, 4(a0)
    jal     SystemTimeLow
    nop
    move    s2, v0
    li      t0, PingOwn
    lw      v0, 0(t0)
    lhu     v1, 4(t0)
    bne     v0, s0, @@other
    move    t1, s0
    beq     v1, s1, @@own
    nop
@@other:
    move    t2, s1
    jal     PingFind
    li      a0, 0
    beqz    v0, @@return
    li      v1, -1
    move    a0, v0
    jal     PingBest
    move    a1, s2
    b       @@return
    move    v1, v0
@@own:
    li      s0, Peers
    li      s1, 0                   ; sum
    li      s3, 0                   ; how many
@@peer:
    lw      v0, PEER_MAC(s0)
    lw      v1, PEER_MAC+4(s0)
    or      v0, v0, v1
    beqz    v0, @@next
    move    a0, s0
    jal     PingBest
    move    a1, s2
    bltz    v0, @@next
    nop
    addu    s1, s1, v0
    addiu   s3, s3, 1
@@next:
    addiu   s0, s0, PEER_SIZE
    li      v0, Peers + PEERS_MOST*PEER_SIZE
    bne     s0, v0, @@peer
    nop
    beqz    s3, @@return
    li      v1, -1
    divu    s1, s3
    mflo    v1
@@return:
    move    v0, v1
    lw      s3, 0x0C(sp)
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
