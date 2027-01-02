; Tells the SOS service (sos/README.md) which quest this hunter leads, from its posting to its end, and asks it for the quests and
; flares of the server. Nothing waits here: each frame does a little. The service tells the code of a private world to nobody, and its
; quests and those with a password only to games. On a server that is not public nothing is told.

RP_LOOK_EVERY   equ 500000              ; microseconds between two looks at the quest
RP_EVERY        equ 10000000            ; a sign of life. Without one the service forgets the quest after RpQuestText's keep
RP_AGAIN        equ 10000000            ; after it failed
RP_NEWS         equ 1000000             ; between two changes
RP_WAIT         equ 8000000             ; for each step of a message
RP_DNS_WAIT     equ 1500000
RP_DNS_TRIES    equ 4
RP_IN_ROOM      equ 8192
RP_HOST_MOST    equ 32
RP_LINE_MOST    equ 80
RP_KEY_SIZE     equ 17
RP_FILE_ROOM    equ 512
RP_QUESTION_SIZE equ 39
HALL_GROUP      equ 0x0986BA40          ; the name of the hall we are in, as MHPSP003
NW_POSTED       equ 0xC62               ; u8: 1 = we posted the quest
NW_QUESTS       equ 0xC64               ; u8 how many are posted in this hall, then the records
NW_QUEST        equ 0xC68
PQ_SIZE         equ 0x64                ; a record: whose address,
PQ_ID           equ 0x50                ; u16
PQ_SECRET       equ 0x54                ; u8: it has a password
PQ_MOST         equ 0x55                ; u8: so many hunters

; RpNow and RpLast: what there is to tell
RN_QUEST        equ 0                   ; u16
RN_MARK         equ 2                   ; u16
RN_HUNTERS      equ 4                   ; u8
RN_SIZE         equ 5                   ; u8
RN_STAGE        equ 6                   ; u8: 0 posted, 1 it runs, 2 over
RN_NAMES        equ 7                   ; u8: differs if RpNames does
MEMBER_NAME     equ 8                   ; in the records of the hall: two bytes a letter

RP_SOS_AGAIN    equ 3000000             ; after a flare was refused
RP_POLL         equ 1500000             ; in towns the service is asked all the time: it answers once something is new
RP_POLL_FAILED  equ 10000000
RP_WORLD_AT     equ 7                   ; in RpWorld
RP_NEWS_WAIT    equ 35000000            ; it answers after 25 seconds without news too

; Once a frame, everywhere
ReportFrame:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    jal     LateFrame
    nop
    li      s0, Report
    lw      v0, RP_STEP(s0)
    beqz    v0, @@idle
    sll     v0, v0, 2
    li      v1, RpSteps
    addu    v1, v1, v0
    lw      v1, 0(v1)
    jalr    v1
    nop
    jal     RpListens               ; while the service has no news there is time for what we have to tell
    nop
    beqz    v0, @@return
    nop
@@idle:
    jal     SystemTimeLow
    nop
    lw      v1, RP_LOOKED(s0)
    subu    v1, v0, v1
    li      t0, RP_LOOK_EVERY
    sltu    t0, v1, t0
    bnez    t0, @@return
    sw      v0, 0x08(sp)
    sw      v0, RP_LOOKED(s0)
    jal     SecretChanged
    nop
    jal     ReportLook
    nop
    li      v1, 1
    beq     v0, v1, @@quest
    li      v1, 2
    beq     v0, v1, @@loads
    lw      v0, RP_TOLD(s0)
    beqz    v0, @@board
    nop
    li      v0, 2
    li      a1, RpLast              ; it is over
    sb      v0, RN_STAGE(a1)
    sw      zero, RP_TOLD(s0)
    b       @@tell
    nop
@@loads:                                ; nothing new, but the service has to hear that we are still there
    lw      v0, RP_TOLD(s0)
    beqz    v0, @@board
    lw      v0, 0x08(sp)
    lw      v1, RP_SENT(s0)
    subu    v0, v0, v1
    li      v1, RP_EVERY
    sltu    v0, v0, v1
    bnez    v0, @@board
    nop
    b       @@tell
    nop
@@quest:
    lw      v0, 0x08(sp)
    lw      v1, RP_SENT(s0)
    subu    v0, v0, v1
    li      t0, RpNow
    li      t1, RpLast
    lw      t2, RP_TOLD(s0)
    beqz    t2, @@news
    lw      t2, 0(t0)
    lw      t3, 0(t1)
    bne     t2, t3, @@news
    lw      t2, 4(t0)
    lw      t3, 4(t1)
    beq     t2, t3, @@same
    lw      v1, RP_PAUSE(s0)
@@news:
    li      v1, RP_NEWS
@@same:
    sltu    v0, v0, v1
    bnez    v0, @@board
    lw      t2, 0(t0)
    sw      t2, 0(t1)
    lw      t2, 4(t0)
    sw      t2, 4(t1)
    li      v0, 1
    sw      v0, RP_TOLD(s0)
    li      a0, RpHall              ; when it is over we may be in another one already
    li      a1, HALL_GROUP
    jal     CopyBytes
    li      a2, 8
@@tell:
    lw      v0, 0x08(sp)
    sw      v0, RP_SENT(s0)
    li      v0, RP_EVERY
    sw      v0, RP_PAUSE(s0)
    jal     RpBegin
    li      a0, 1
    b       @@return
    nop
@@board:
    ; The flare
    lw      v0, RP_SOS(s0)
    lw      v1, RP_SOS_TOLD(s0)
    beq     v0, v1, @@asks
    lw      v1, RP_SOS_AT(s0)
    beqz    v1, @@flare
    lw      v0, 0x08(sp)
    subu    v0, v0, v1
    li      v1, RP_SOS_AGAIN
    sltu    v0, v0, v1
    bnez    v0, @@asks
    lw      v0, 0x08(sp)
@@flare:
    lw      v0, 0x08(sp)
    ori     v0, v0, 1
    sw      v0, RP_SOS_AT(s0)
    lw      v0, RP_SOS(s0)
    sw      v0, RP_SOS_SENT(s0)
    jal     RpBegin
    li      a0, 3
    b       @@return
    nop
@@asks:
    lw      v0, RP_STEP(s0)
    beqz    v0, @@free
    lw      v0, RP_SERVER(s0)
    lw      v1, RP_ASK(s0)
    bnez    v0, @@listens
    sw      zero, RP_ASK(s0)
    jal     RpClose                 ; the network or the server has changed: ask anew
    nop
    b       @@return
    sw      zero, RP_STEP(s0)
@@listens:                              ; for news: the connection can be dead, and would be for RP_NEWS_WAIT
    li      v0, 2
    bne     v0, v1, @@return
    nop
    b       @@ask
    sw      zero, RP_FOR(s0)
@@free:
    lw      v0, RP_ASK(s0)
    addiu   v1, v0, -2
    bnez    v1, @@wanted
    nop
    sw      zero, RP_FOR(s0)
@@wanted:
    bnez    v0, @@ask
    sw      zero, RP_ASK(s0)
    jal     ReportPolls
    lw      a0, 0x08(sp)
    beqz    v0, @@return
    nop
@@ask:
    lw      v0, 0x08(sp)
    ori     v0, v0, 1
    sw      v0, RP_POLLED(s0)
    jal     RpBegin
    li      a0, 2
@@return:
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = now): v0 = 1 if it is time to look for new flares: a hunter in a town who wants to be told
ReportPolls:
    li      v0, SettingValues
    lbu     v0, OPT_NOTICE(v0)
    beqz    v0, @@return
    lw      v1, RP_POLLED(s0)
    beqz    v1, @@where
    subu    v1, a0, v1
    lw      t0, RP_FAILED(s0)
    li      v0, RP_POLL
    beqz    t0, @@pause
    nop
    li      v0, RP_POLL_FAILED
@@pause:
    sltu    v0, v1, v0
    bnez    v0, @@no
@@where:
    lui     v0, hi(SAVE_PTR)
    lw      t0, lo(SAVE_PTR)(v0)
    beqz    t0, @@no
    nop
    lw      v1, SAVE_ROOM(t0)
    andi    v1, v1, 0xFF
    li      v0, 0xFF                ; the title
    beq     v0, v1, @@no
    li      v0, SAVE_TOWN
    addu    v0, v0, t0
    lw      v0, 0(v0)
    jr      ra
    andi    v0, v0, 1
@@no:
    li      v0, 0
@@return:
    jr      ra
    nop

; v0 = 1: the board was asked for and nothing has come yet
RpListens:
    lw      v0, RP_STEP(s0)
    xori    v0, v0, 5
    lw      v1, RP_JOB(s0)
    xori    v1, v1, 2
    or      v0, v0, v1
    lw      v1, RP_LENGTH(s0)
    or      v0, v0, v1
    jr      ra
    sltiu   v0, v0, 1

; Our quest, into RpNow. v0 = 1 there is one and we lead it, 0 none, 2 not to be seen now
ReportLook:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      v1, PingGate
    lw      v0, PG_NETWORK(v1)
    beqz    v0, @@offline
    lw      v0, PG_SOCKET(v1)
    blez    v0, @@offline
    lui     v0, hi(NETWORK_PTR)
    lw      s1, lo(NETWORK_PTR)(v0)
    lui     v1, 0x0880
    sltu    v1, s1, v1
    bnez    v1, @@offline
    lui     v1, 0x0A00
    sltu    v1, s1, v1
    beqz    v1, @@offline
    lw      v0, RP_WAS_OFF(s0)      ; it may be another server than the last time
    beqz    v0, @@online
    sw      zero, RP_WAS_OFF(s0)
    sw      zero, RP_SERVER(s0)
@@online:
    lui     v0, hi(SAVE_PTR)
    lw      s2, lo(SAVE_PTR)(v0)
    lui     v0, hi(HALL_GROUP)
    lbu     v0, lo(HALL_GROUP)(v0)
    li      v1, 0x4D                ; the names of the open worlds start with M, of private ones with Z
    beq     v0, v1, @@world
    li      v1, 0x5A
    bne     v0, v1, @@none
@@world:
    lbu     v0, NETWORK_STATE_(s1)
    li      v1, 5
    beq     v0, v1, @@inside
    addiu   v0, v0, -3
    sltiu   v0, v0, 2
    beqz    v0, @@hall
    nop
    ; Before the quest: its record among those of the hall
    jal     LateOwn
    nop
    beqz    v0, @@wait
    lbu     t0, NW_QUESTS(s1)
    lhu     t2, MEMBER_PARTY(v0)
    lhu     t3, MEMBER_PARTY+2(v0)
    lhu     t4, MEMBER_PARTY+4(v0)
    addiu   t1, s1, NW_QUEST
@@record:
    beqz    t0, @@wait
    lhu     v0, 0(t1)
    bne     v0, t2, @@next
    lhu     v0, 2(t1)
    bne     v0, t3, @@next
    lhu     v0, 4(t1)
    beq     v0, t4, @@found
@@next:
    addiu   t0, t0, -1
    b       @@record
    addiu   t1, t1, PQ_SIZE
@@found:
    lbu     v0, PQ_MOST(t1)
    sw      v0, RP_PLACES(s0)
    lbu     v1, PQ_SECRET(t1)
    sltu    v1, zero, v1
    beqz    v1, @@no_secret
    sw      v1, RP_SECRET(s0)
    ; Its password, as we have set or given it: it is asked from who comes later
    sw      t1, 0x10(sp)
    lbu     v0, NW_POSTED(s1)
    addiu   a1, s1, NW_OWN_SECRET
    beqzl   v0, @@secret
    addiu   a1, s1, NW_GIVEN_SECRET
@@secret:
    li      a0, RpSecret
    jal     CopyBytes
    li      a2, 18
    lw      t1, 0x10(sp)
    lbu     v0, PQ_MOST(t1)
    lhu     t2, 0(t1)
    lhu     t3, 2(t1)
    lhu     t4, 4(t1)
@@no_secret:
    li      t0, RpNow
    sb      v0, RN_SIZE(t0)
    lhu     v0, PQ_ID(t1)
    sh      v0, RN_QUEST(t0)
    sb      zero, RN_STAGE(t0)
    ; who belongs to it: t2, t3, t4 is the address of its poster
    jal     PosterWaits
    move    a0, t1
    move    t8, v0                  ; then nobody who still is in the hunt that its poster has left
    lb      t5, MEMBER_COUNT(s1)
    addiu   t6, s1, HALL_MEMBERS
    li      t7, 0
@@member:
    blez    t5, @@counted
    lhu     v0, MEMBER_PARTY(t6)
    bne     v0, t2, @@other
    lhu     v0, MEMBER_PARTY+2(t6)
    bne     v0, t3, @@other
    lhu     v0, MEMBER_PARTY+4(t6)
    bne     v0, t4, @@other
    lbu     v0, MEMBER_STATE(t6)
    sltiu   v0, v0, MEMBER_LEAVING
    sltu    v0, v0, t8
    xori    v0, v0, 1
    addu    t7, t7, v0
@@other:
    addiu   t5, t5, -1
    b       @@member
    addiu   t6, t6, MEMBER_SIZE
@@counted:
    sb      t7, RN_HUNTERS(t0)
    lbu     v0, NW_POSTED(s1)
    beqz    v0, @@none              ; its poster tells it
    nop
    b       @@mark
    nop
@@inside:
    li      v0, LINK
    lbu     v0, LK_STATE(v0)
    li      v1, 4
    bne     v0, v1, @@closed
    lui     v0, hi(QUEST_PTR)
    lw      t1, lo(QUEST_PTR)(v0)
    beqz    t1, @@wait
    lbu     v0, SAVE_PLACE(s2)
    lbu     v1, SAVE_LEADER(s2)
    bne     v0, v1, @@none          ; the first of us tells it
    nop
    li      t0, RpNow
    li      v0, 1
    sb      v0, RN_STAGE(t0)
    lhu     v0, SAVE_QUEST(s2)
    sh      v0, RN_QUEST(t0)
    jal     ReportPresent
    nop
    li      t0, RpNow
    sb      v0, RN_HUNTERS(t0)
    lw      v0, RP_PLACES(s0)
    beqzl   v0, @@places
    li      v0, 4
@@places:
    sb      v0, RN_SIZE(t0)
    lw      v0, QUEST_TIMER(t1)
    blez    v0, @@closed            ; over: only the rewards are left
    li      v1, 30
    div     v0, v1
    mflo    v0
    li      t2, RpLeft
    sw      v0, 0(t2)
@@mark:
    li      v0, SettingValues
    lbu     v0, OPT_SHARE(v0)
    lw      v1, RP_SOS(s0)          ; who calls for help shows the quest
    or      v0, v0, v1
    beqz    v0, @@none
    nop
    jal     LateOwn
    nop
    beqz    v0, @@wait
    addiu   a0, v0, MEMBER_PARTY
    jal     ReportMark
    nop
    li      t0, RpNow
    sh      v0, RN_MARK(t0)
    lbu     v0, RN_HUNTERS(t0)
    beqz    v0, @@wait
    nop
    jal     RpNaming
    nop
    li      t0, RpNow
    sb      v0, RN_NAMES(t0)
    b       @@return
    li      v0, 1
@@offline:
    lw      v0, RP_WAS_OFF(s0)
    beqzl   v0, @@went
    sw      zero, RP_SERVER(s0)
@@went:
    li      v0, 1
    sw      v0, RP_WAS_OFF(s0)
@@hall:
    sw      zero, RP_SOS(s0)        ; the service ends the flare with the quest
    sw      zero, RP_SOS_TOLD(s0)
    sw      zero, RP_SOS_FAILED(s0)
    sw      zero, RP_PLACES(s0)
    sw      zero, RP_SECRET(s0)
@@none:
    b       @@return
    li      v0, 0
@@closed:                               ; not yet open, or the quest has ended: the way back takes long
    li      v1, RpLast
    lbu     v1, RN_STAGE(v1)
    bnez    v1, @@none
    nop
@@wait:
    li      v0, 2
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The hunters of our quest into RpNames as the service wants them, the host first. s1 = network, s2 = save; v0 = 0 to 255, which
; differs if they do
RpNaming:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    sw      s5, 0x10(sp)
    li      s5, RpNames
    li      s4, 0
    li      v0, RpNow
    lbu     v0, RN_STAGE(v0)
    bnez    v0, @@inside
    nop
    jal     LateOwn
    nop
    beqz    v0, @@end
    addiu   s3, v0, MEMBER_PARTY
    jal     PosterWaits
    move    a0, s3
    sw      v0, 0x0C(sp)
@@pass:                                 ; first who posted it, then the others
    lb      t8, MEMBER_COUNT(s1)
    addiu   t9, s1, HALL_MEMBERS
@@member:
    blez    t8, @@passed
    nop
    jal     RpSame
    addiu   a0, t9, MEMBER_PARTY
    beqz    v0, @@other
    lbu     v0, MEMBER_STATE(t9)
    sltiu   v0, v0, MEMBER_LEAVING
    lw      v1, 0x0C(sp)
    sltu    v0, v0, v1
    bnez    v0, @@other             ; still in the hunt that its poster has left
    nop
    jal     RpSame
    move    a0, t9
    beq     v0, s4, @@other
    nop
    jal     RpNameOf
    addiu   a0, t9, MEMBER_NAME
@@other:
    addiu   t8, t8, -1
    b       @@member
    addiu   t9, t9, MEMBER_SIZE
@@passed:
    addiu   s4, s4, 1
    sltiu   v0, s4, 2
    bnez    v0, @@pass
    nop
    b       @@end
    nop
@@inside:                               ; first the leader's place, then the others
    lbu     s3, SAVE_LEADER(s2)
@@place:
    addiu   t9, s4, -1
    beqzl   s4, @@which
    move    t9, s3
    beq     t9, s3, @@empty
    nop
@@which:
    li      v0, SAVE_HUNTER_SIZE
    mult    t9, v0
    mflo    v0
    addu    v0, v0, s2
    lbu     v0, SAVE_HUNTER(v0)
    beqz    v0, @@empty
    lbu     v0, SAVE_PLACE(s2)
    beq     v0, t9, @@name
    addiu   a0, s2, SAVE_SLOT + SLOT_NAME
    li      v0, MEMBER_SIZE
    mult    t9, v0
    mflo    v0
    addu    a0, v0, s1
    addiu   a0, a0, QUEST_MEMBERS + MEMBER_NAME
@@name:
    jal     RpNameOf
    nop
@@empty:
    addiu   s4, s4, 1
    sltiu   v0, s4, 5
    bnez    v0, @@place
    nop
@@end:
    sb      zero, 0(s5)
    li      v0, 0
    li      a0, RpNames
@@sum:
    lbu     v1, 0(a0)
    beqz    v1, @@summed
    sll     t0, v0, 5
    subu    v0, t0, v0
    addu    v0, v0, v1
    b       @@sum
    addiu   a0, a0, 1
@@summed:
    andi    v0, v0, 0xFF
    lw      s5, 0x10(sp)
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0, s3 = two addresses): v0 = 1 if they are the same. Keeps t8, t9
RpSame:
    lhu     v0, 0(a0)
    lhu     v1, 0(s3)
    bne     v0, v1, @@no
    lhu     v0, 2(a0)
    lhu     v1, 2(s3)
    bne     v0, v1, @@no
    lhu     v0, 4(a0)
    lhu     v1, 4(s3)
    bne     v0, v1, @@no
    nop
    jr      ra
    li      v0, 1
@@no:
    jr      ra
    li      v0, 0

; (a0 = a name in the game's letters): at the end of RpNames, which is s5. Keeps t8, t9
RpNameOf:
    lhu     v0, 0(a0)
    beqz    v0, @@return            ; not known yet
    nop
    li      v0, RpNames + 48
    sltu    v0, s5, v0
    beqz    v0, @@return            ; four have room
    nop
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, RpNames
    beq     s5, v0, @@first
    li      v1, 0x2C
    sb      v1, 0(s5)
    addiu   s5, s5, 1
@@first:
    li      v0, 0x22
    sb      v0, 0(s5)
    addiu   v0, s5, 1
    jal     RpLetters
    move    v1, a0
    li      v1, 0x22
    sb      v1, 0(v0)
    addiu   s5, v0, 1
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
@@return:
    jr      ra
    nop

; (v1 = from, v0 = to): a name, only what needs no care in a message; v0 = its end. Changes t0 to t2
RpLetters:
    li      t0, 12
@@letter:
    lhu     t1, 0(v1)               ; the game's letters have two bytes
    beqz    t1, @@named
    sltiu   t2, t1, 0x80
    beqzl   t2, @@good
    li      t1, 0x2D
    addiu   t2, t1, -0x30
    sltiu   t2, t2, 10
    bnez    t2, @@good
    ori     t2, t1, 0x20
    addiu   t2, t2, -0x61
    sltiu   t2, t2, 26
    beqzl   t2, @@good
    li      t1, 0x2D
@@good:
    sb      t1, 0(v0)
    addiu   v0, v0, 1
    addiu   t0, t0, -1
    bnez    t0, @@letter
    addiu   v1, v1, 2
@@named:
    jr      ra
    nop

; (s2 = save): v0 = how many hunters are in the quest. Keeps t1
ReportPresent:
    move    a0, s2
    li      a1, 4
    li      v0, 0
@@place:
    lbu     t0, SAVE_HUNTER(a0)
    addu    v0, v0, t0
    addiu   a1, a1, -1
    bgtz    a1, @@place
    addiu   a0, a0, SAVE_HUNTER_SIZE
    jr      ra
    nop

; (a0 = an address, 6 bytes): v0 = its mark. Quests of a hall are told apart by it, and nobody learns the address
ReportMark:
    lhu     v0, 0(a0)
    lhu     v1, 2(a0)
    li      t0, 31
    mult    v1, t0
    mflo    v1
    addu    v0, v0, v1
    lhu     v1, 4(a0)
    li      t0, 1021
    mult    v1, t0
    mflo    v1
    addu    v0, v0, v1
    srl     v1, v0, 16
    xor     v0, v0, v1
    jr      ra
    andi    v0, v0, 0xFFFF

; (a0 = what for)
RpBegin:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, RP_STEP(s0)
    beqz    v0, @@free
    sw      a0, 0x08(sp)
    jal     RpClose                 ; it still listens for news
    nop
@@free:
    lw      a0, 0x08(sp)
    li      v1, PingGate            ; offline the server can be changed at any time
    lw      v0, PG_NETWORK(v1)
    beqzl   v0, @@server
    sw      zero, RP_SERVER(s0)
@@server:
    sw      a0, RP_JOB(s0)
    li      v0, -1
    sw      v0, RP_SOCKET(s0)
    li      v0, 1
    sw      v0, RP_STEP(s0)
    sw      zero, RP_LENGTH(s0)
    sw      zero, RP_TRY(s0)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; ---- The steps. s0 = Report

; 1: which server are we on?
RpServer:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, RP_SERVER(s0)
    bnez    v0, @@known
    nop
.if TEST_SOS
    li      v0, RpTestServer
.else
    jal     RpSettings
    nop
    jal     RpFind
    nop
.endif
    sw      v0, RP_SERVER(s0)
@@known:
.if TEST_SOS == 0
    li      v1, PingGate            ; nothing is asked if PPSSPP's networking is off
    lw      t0, PG_NETWORK(v1)
    li      v1, RpWlan
    lbu     v1, 0(v1)
    or      t0, t0, v1
    beqz    t0, RpFail
    nop
.endif
    bgez    v0, @@go
    lw      v0, RP_JOB(s0)
    li      v1, 2                   ; not a public one: only the flares of the others
    bne     v0, v1, RpFail
    nop
@@go:
    lw      v0, RP_IP(s0)
    b       RpNextTo
    li      v1, 2

; 2: the address of the service
RpName:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, RP_IP(s0)
    bnez    v0, RpNextTo
    li      v1, 3
.if TEST_SOS
    li      v0, 0x0100007F
    b       RpNextTo
    sw      v0, RP_IP(s0)
.else
    lw      a0, RP_SOCKET(s0)
    bgez    a0, @@receive
    lw      v0, RP_TRY(s0)
    sltiu   v1, v0, RP_DNS_TRIES
    beqz    v1, RpFail
    addiu   v1, v0, 1
    sw      v1, RP_TRY(s0)
    andi    v0, v0, 1
    sll     v0, v0, 2
    li      v1, RpNameServers
    addu    v1, v1, v0
    lw      a1, 0(v1)
    li      a2, 0x35000210          ; port 53
    jal     RpOpen
    li      a0, 2
    bltz    v0, RpFail
    nop
    lw      a0, RP_SOCKET(s0)
    li      a1, RpAddress
    jal     NetConnect
    li      a2, 16
    lw      a0, RP_SOCKET(s0)
    li      a1, RpQuestion
    li      a2, RP_QUESTION_SIZE
    jal     NetSend
    li      a3, 0
    b       RpStay
    nop
@@receive:
    li      a1, RpIn
    li      a2, 512
    jal     NetRecv
    li      a3, 0
    slti    v1, v0, 30
    bnez    v1, @@nothing
    nop
    jal     RpAnswer
    move    a0, v0
    beqz    v0, @@nothing
    sw      v0, RP_IP(s0)
    jal     RpClose
    nop
    b       RpNextTo
    li      v1, 3
@@nothing:
    li      a0, RP_DNS_WAIT
    jal     RpLate
    nop
    beqz    v0, RpStay
    nop
    jal     RpClose                 ; the next name server
    nop
    b       RpStay
    nop
.endif

; 3: what to say, and to whom
RpWrite:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, RP_JOB(s0)
    li      v1, 1
    beq     v0, v1, @@report
    li      v1, 3
    beq     v0, v1, @@flare
    nop
    li      a0, RpOut
    li      a1, RpGetText
    lw      a2, RP_SERVER(s0)
    bgez    a2, @@get
    nop
    li      a2, RpNoServer
@@get:
    li      a3, RpSince             ; of another server we know nothing yet
    li      v0, BoardKept           ; and a list that was too old is gone: without this the service would wait for news first
    lbu     v0, 0(v0)
    beqz    v0, @@anew
    lw      v0, RP_FOR(s0)
    beq     v0, a2, @@since
    nop
@@anew:
    li      v1, 0x30
    sb      v1, 0(a3)
    sb      zero, 1(a3)
    sw      a2, RP_FOR(s0)
@@since:
    li      t0, RpWorld
    li      v1, SecretAsked
    lbu     v0, 0(v1)
    bnez    v0, @@world
    nop
    li      t0, RpNoWorld
    b       @@sprintf
    nop
@@world:
    lw      v0, 0(v1)
    lhu     v1, 4(v1)
    swr     v0, RP_WORLD_AT(t0)
    swl     v0, RP_WORLD_AT+3(t0)
    sb      v1, RP_WORLD_AT+4(t0)
    srl     v1, v1, 8
    sb      v1, RP_WORLD_AT+5(t0)
@@sprintf:
    jal     Sprintf
    nop
    b       @@written
    nop
@@flare:
    lui     v0, hi(NETWORK_PTR)
    lw      s1, lo(NETWORK_PTR)(v0)
    jal     LateOwn
    nop
    beqz    v0, RpFail
    addiu   a0, v0, MEMBER_PARTY
    jal     ReportMark
    nop
    sw      v0, 0x08(sp)
    li      a0, PingOwn
    jal     ReportMark
    nop
    move    t2, v0
    lw      t0, 0x08(sp)
    li      a0, RpBody
    li      a1, RpFlareText
    lw      a2, RP_SERVER(s0)
    li      a3, HALL_GROUP
    lw      v0, RP_SOS_SENT(s0)
    li      t1, RpTrue
    bnez    v0, @@says
    nop
    li      t1, RpFalse
@@says:
    jal     Sprintf
    nop
    li      a0, RpBody
    jal     RpEnd
    nop
    ; the hunter's name
    lui     v1, hi(SAVE_PTR)
    lw      v1, lo(SAVE_PTR)(v1)
    jal     RpLetters
    addiu   v1, v1, SAVE_SLOT + SLOT_NAME
    li      t1, 0x22                ; "}
    sb      t1, 0(v0)
    li      t1, 0x7D
    sb      t1, 1(v0)
    sb      zero, 2(v0)
    addiu   v0, v0, 2
    li      a1, RpPutFlareText
    b       @@body
    nop
@@report:
    li      a0, PingOwn
    jal     ReportMark
    nop
    move    t1, v0
    li      v0, RpLast
    lhu     t0, RN_MARK(v0)
    lbu     v0, RN_STAGE(v0)
    sll     v0, v0, 2
    li      v1, RpStages
    addu    v1, v1, v0
    lw      t2, 0(v1)
    li      a0, RpBody
    li      a1, RpPlaceText
    lw      a2, RP_SERVER(s0)
    li      a3, RpHall
    jal     Sprintf
    nop
    li      a0, RpBody
    jal     RpEnd
    nop
    move    a0, v0
    li      v0, RpLast
    li      a1, RpQuestText
    lhu     a2, RN_QUEST(v0)
    lbu     a3, RN_HUNTERS(v0)
    lbu     t0, RN_SIZE(v0)
    li      t2, RpNames
    li      t3, RpFalse
    lw      t1, RP_SECRET(s0)
    beqz    t1, @@locked
    nop
    li      t3, RpTrue
@@locked:
    li      t1, RpLeft
    jal     Sprintf
    lw      t1, 0(t1)
    li      a0, RpBody
    jal     RpEnd
    nop
    li      a1, RpPutText
@@body:
    li      a0, RpOut
    li      a2, RpBody
    subu    a2, v0, a2
    li      a3, RpBody
    jal     Sprintf
    nop
@@written:
    li      a0, RpOut
    jal     RpEnd
    nop
    li      v1, RpOut
    subu    v0, v0, v1
    sw      v0, RP_LENGTH(s0)
    lw      a1, RP_IP(s0)
.if TEST_SOS
    li      a2, 0x586B0210          ; port 27480
.else
    li      a2, 0x50000210          ; port 80
.endif
    jal     RpOpen
    li      a0, 1
    bltz    v0, RpFail
    li      v1, 4
    b       RpNextTo
    nop

; 4: connect and send
RpSend:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, RP_WAIT
    jal     RpLate
    nop
    bnez    v0, RpFail
    lw      a0, RP_SOCKET(s0)
    li      a1, RpAddress
    jal     NetConnect
    li      a2, 16
    bgez    v0, @@send
    nop
    jal     NetError
    nop
    andi    v0, v0, 0xFFFF
    li      v1, 127                 ; connected already, or so it says: sending tells
    beq     v0, v1, @@send
    addiu   v0, v0, -111            ; refused, no way there, host down...
    sltiu   v0, v0, 8
    bnez    v0, RpFail
    nop
    b       RpStay
    nop
@@send:
    lw      a0, RP_SOCKET(s0)
    li      a1, RpOut
    lw      a2, RP_LENGTH(s0)
    jal     NetSend
    li      a3, 0
    blez    v0, RpStay
    lw      v1, RP_LENGTH(s0)
    bne     v0, v1, RpFail          ; so short a message goes at once or not at all
    sw      zero, RP_LENGTH(s0)
    b       RpNextTo
    li      v1, 5

; 5: the answer, until the service closes the connection
RpReceive:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v1, RP_LENGTH(s0)
    li      a2, RP_IN_ROOM - 1
    subu    a2, a2, v1
    blez    a2, RpFail
    lw      a0, RP_SOCKET(s0)
    li      a1, RpIn
    addu    a1, a1, v1
    jal     NetRecv
    li      a3, 0
    beqz    v0, @@all
    nop
    bltz    v0, @@nothing
    lw      v1, RP_LENGTH(s0)
    addu    v1, v1, v0
    b       RpStay
    sw      v1, RP_LENGTH(s0)
@@nothing:
    li      a0, RP_WAIT
    lw      v0, RP_JOB(s0)
    li      v1, 2
    bne     v0, v1, @@late
    nop
    li      v1, RpSince
    lbu     v0, 0(v1)
    li      v1, 0x30
    beq     v0, v1, @@late
    nop
    li      a0, RP_NEWS_WAIT
@@late:
    jal     RpLate
    nop
    bnez    v0, RpFail
    nop
    b       RpStay
    nop
@@all:
    li      a0, RpIn
    lw      v1, RP_LENGTH(s0)
    sltiu   v0, v1, 13              ; closed without an answer: the last one is still there
    bnez    v0, RpFail
    addu    v1, v1, a0
    sb      zero, 0(v1)
    lbu     v0, 9(a0)               ; HTTP/1.1 200
    li      v1, 0x32
    bne     v0, v1, RpFail
    lw      v0, RP_JOB(s0)
    li      v1, 3
    beq     v0, v1, @@told
    li      v1, 2
    bne     v0, v1, @@done
    nop
    ; the board: behind the empty line, and whole only if it ends with a dot
@@head:
    lbu     v0, 0(a0)
    beqz    v0, RpFail
    lbu     v1, 1(a0)
    xori    v0, v0, 0x0A
    xori    v1, v1, 0x0D
    or      v0, v0, v1
    bnez    v0, @@head
    addiu   a0, a0, 1
    addiu   a0, a0, 2
    sw      a0, RP_TEXT(s0)
    jal     RpEnd
    nop
    lbu     v1, -2(v0)
    li      t0, 0x2E
    bne     t0, v1, RpFail
    nop
    ; "V number", the line before: what to ask for next
    addiu   v0, v0, -3
    li      t0, 20
@@back:
    lbu     v1, -1(v0)
    addiu   v0, v0, -1
    addiu   t0, t0, -1
    beqz    t0, RpFail
    xori    v1, v1, 0x20
    bnez    v1, @@back
    nop
    addiu   v0, v0, 1               ; the first digit
    li      a0, RpSince
    li      t0, 18
@@digit:
    lbu     v1, 0(v0)
    sltiu   t1, v1, 0x30
    bnez    t1, @@numbered
    addiu   v0, v0, 1
    sb      v1, 0(a0)
    addiu   t0, t0, -1
    bnez    t0, @@digit
    addiu   a0, a0, 1
@@numbered:
    sb      zero, 0(a0)
    lw      v0, RP_BOARD(s0)
    addiu   v0, v0, 1
    sw      v0, RP_BOARD(s0)
    b       @@done
    sw      zero, RP_FAILED(s0)
@@told:
    lw      v0, RP_SOS_SENT(s0)
    lw      v1, RP_SOS_MODE(s0)     ; the quest may be over by now
    beqz    v1, @@done
    sw      zero, RP_SOS_FAILED(s0)
    sw      v0, RP_SOS_TOLD(s0)
    sw      zero, RP_SOS_AT(s0)
@@done:
    jal     RpClose
    nop
    b       RpStay
    sw      zero, RP_STEP(s0)

; (v1 = the next step)
RpNextTo:
    sw      v1, RP_STEP(s0)
    jal     SystemTimeLow
    nop
    sw      v0, RP_START(s0)
RpStay:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

RpFail:
    jal     RpClose
    nop
    sw      zero, RP_STEP(s0)
    sw      zero, RP_IP(s0)         ; asked for again: it may be wrong, or have moved
    lw      v0, RP_JOB(s0)
    li      v1, 2
    beq     v0, v1, @@board
    li      v1, 3
    beq     v0, v1, @@flare
    nop
    li      v0, RP_AGAIN
    b       RpStay
    sw      v0, RP_PAUSE(s0)
@@board:
    li      v0, 1
    b       RpStay
    sw      v0, RP_FAILED(s0)
@@flare:
    sw      zero, RP_TOLD(s0)       ; the service may have lost the quest: it is told once more before the next try
    li      v0, 1
    b       RpStay
    sw      v0, RP_SOS_FAILED(s0)

; (a0 = microseconds): v0 = 1 if this step takes longer
RpLate:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SystemTimeLow
    sw      a0, 0x08(sp)
    lw      v1, RP_START(s0)
    subu    v0, v0, v1
    lw      a0, 0x08(sp)
    sltu    v0, a0, v0
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

RpClose:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      a0, RP_SOCKET(s0)
    li      v0, -1
    bltz    a0, @@return
    sw      v0, RP_SOCKET(s0)
    jal     NetClose
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = 1 stream or 2 datagrams, a1 = address, a2 = port and kind): a socket that never waits. v0 below 0: none
RpOpen:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      v0, RpAddress
    sw      a2, 0(v0)
    sw      a1, 4(v0)
    sw      zero, 8(v0)
    sw      zero, 12(v0)
    move    a1, a0
    li      a0, 2
    jal     NetSocket
    li      a2, 0
    bltz    v0, @@return
    sw      v0, RP_SOCKET(s0)
    li      v1, 1
    sw      v1, 0x10(sp)
    move    a0, v0
    ori     a1, zero, 0xFFFF
    li      a2, 0x1009              ; do not wait
    addiu   a3, sp, 0x10
    jal     NetSetOption
    li      t0, 4
    jal     SystemTimeLow
    nop
    sw      v0, RP_START(s0)
    li      v0, 0
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = text): v0 = its end
RpEnd:
    lbu     v1, 0(a0)
    bnez    v1, RpEnd
    addiu   a0, a0, 1
    jr      ra
    addiu   v0, a0, -1

.if TEST_SOS == 0
; The server in PPSSPP's settings, into RpHost. As ReadSettings in net.asm, which is not in the memory now
RpSettings:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s3, 0x28(sp)
    sw      s4, 0x24(sp)
    sw      s5, 0x20(sp)
    sw      s6, 0x1C(sp)
    li      v0, RpWlan
    sb      zero, 0(v0)
    li      a0, RpHost
    li      a1, RpServers           ; PPSSPP's own choice, as long as nothing was changed
    jal     CopyBytes
    li      a2, 9
    li      s6, RpPaths
@@file:
    lw      a0, 0(s6)
    beqz    a0, @@return
    li      a1, 1
    jal     IoOpen
    li      a2, 0
    bltz    v0, @@next_file
    move    s3, v0
    li      s5, 0                   ; letters of the line
@@read:
    move    a0, s3
    li      a1, RpIn
    jal     IoRead
    li      a2, RP_FILE_ROOM
    blez    v0, @@end
    nop
    li      s4, RpIn
    addu    v0, v0, s4
    sw      v0, 0x10(sp)
@@letter:
    lbu     v0, 0(s4)
    li      v1, RpLine
    addu    v1, v1, s5
    sltiu   t0, v0, 0x20
    bnez    t0, @@line
    sltiu   t0, s5, RP_LINE_MOST - 1
    beqz    t0, @@next
    nop
    sb      v0, 0(v1)
    b       @@next
    addiu   s5, s5, 1
@@line:
    beqz    s5, @@next
    sb      zero, 0(v1)
    li      s5, 0
    li      a0, RpLine
    li      a1, RpKey
    jal     CompareBytes
    li      a2, RP_KEY_SIZE
    beqz    v0, @@host
    nop
    li      a0, RpLine
    li      a1, RpKeyWlan
    jal     CompareBytes
    li      a2, 13
    bnez    v0, @@next
    nop
    li      v1, RpLine
    lbu     v0, 13(v1)
    xori    v0, v0, 0x54            ; True
    sltiu   v0, v0, 1
    li      v1, RpWlan
    b       @@next
    sb      v0, 0(v1)
@@host:
    li      a1, RpLine + RP_KEY_SIZE
    lbu     v0, 0(a1)
    beqz    v0, @@next
    nop
    li      a0, RpHost
    jal     CopyBytes
    li      a2, RP_HOST_MOST        ; a longer name is none of ours
@@next:
    addiu   s4, s4, 1
    lw      v0, 0x10(sp)
    bne     s4, v0, @@letter
    nop
    b       @@read
    nop
@@end:
    jal     IoClose
    move    a0, s3
@@next_file:
    b       @@file
    addiu   s6, s6, 4
@@return:
    lw      s6, 0x1C(sp)
    lw      s5, 0x20(sp)
    lw      s4, 0x24(sp)
    lw      s3, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; v0 = the public server that is in RpHost, or -1
RpFind:
    li      t0, RpServers
@@server:
    lbu     v0, 0(t0)
    beqz    v0, @@none
    move    t1, t0
    li      t2, RpHost
@@letter:
    lbu     v0, 0(t1)
    lbu     v1, 0(t2)
    bne     v0, v1, @@skip
    addiu   t1, t1, 1
    bnez    v0, @@letter
    addiu   t2, t2, 1
    jr      ra
    move    v0, t0
@@skip:
    lbu     v0, 0(t0)
    bnez    v0, @@skip
    addiu   t0, t0, 1
    b       @@server
    nop
@@none:
    jr      ra
    li      v0, -1

; (a0 = size of the name server's answer in RpIn): v0 = the first address in it, or 0
RpAnswer:
    li      t0, RpIn
    addu    t9, t0, a0
    lbu     t3, 7(t0)               ; answers
    addiu   t1, t0, 12
@@question:
    sltu    v0, t1, t9
    beqz    v0, @@none
    lbu     v0, 0(t1)
    addiu   t1, t1, 1
    bnez    v0, @@question
    addu    t1, t1, v0
    addiu   t1, t1, 4
@@answer:
    beqz    t3, @@none
    addiu   t3, t3, -1
@@name:
    sltu    v0, t1, t9
    beqz    v0, @@none
    lbu     v0, 0(t1)
    sltiu   v1, v0, 0xC0
    beqz    v1, @@pointer
    addiu   t1, t1, 1
    bnez    v0, @@name
    addu    t1, t1, v0
    b       @@what
    nop
@@pointer:
    addiu   t1, t1, 1
@@what:
    addiu   v0, t1, 14
    sltu    v0, t9, v0
    bnez    v0, @@none
    lbu     v0, 1(t1)
    lbu     v1, 9(t1)
    lbu     t4, 8(t1)
    sll     t4, t4, 8
    or      v1, v1, t4
    addiu   v0, v0, -1
    addiu   t4, v1, -4
    or      v0, v0, t4
    beqz    v0, @@address
    addiu   t1, t1, 10
    b       @@answer
    addu    t1, t1, v1
@@address:
    lwr     v0, 0(t1)
    jr      ra
    lwl     v0, 3(t1)
@@none:
    jr      ra
    li      v0, 0
.endif

.align 4
RpSteps:        .word 0, RpServer, RpName, RpWrite, RpSend, RpReceive
RpStages:       .word RpHallText, RpInsideText, RpOverText
Report:         .fill RP_SIZE
RpSince:        .fill 20                ; the version of the last list
RpHall:         .fill 12                ; where the quest is that we have told
RpNow:          .word 0, 0
RpLast:         .word 0, 0
RpLeft:         .word 0                 ; seconds
RpAddress:      .fill 16
.if TEST_SOS
RpTestServer:   .asciiz "socom.cc"
.else
RpNameServers:  .word 0x01010101, 0x08080808
RpPaths:        .word RpPathGeneral, RpPathGame, 0
RpPathGeneral:  .asciiz "ms0:/PSP/SYSTEM/ppsspp.ini"
RpPathGame:     .asciiz "ms0:/PSP/SYSTEM/ULUS10084_ppsspp.ini"
RpKey:          .ascii "proAdhocServer = "
RpKeyWlan:      .ascii "EnableWlan = "
RpWlan:         .byte 0
; The public servers, as in net.asm and in the service
RpServers:      .asciiz "socom.cc"
                .asciiz "psp.mgn.pub"
                .asciiz "eahub.eu"
                .asciiz "psi-hate.com"
                .asciiz "jpa36a7.glddns.com"
                .asciiz "sayaakanlawan.my.id"
                .asciiz "adhoc.gamesnexus.ovh"
                .byte 0
RpHost:         .fill RP_HOST_MOST
RpLine:         .fill RP_LINE_MOST + RP_HOST_MOST
RpQuestion:     .byte 0x4D, 0x48, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0    ; the address of sos.mhf1x.workers.dev
                .byte 3
                .ascii "sos"
                .byte 5
                .ascii "mhf1x"
                .byte 7
                .ascii "workers"
                .byte 3
                .ascii "dev"
                .byte 0, 0, 1, 0, 1
.endif
RpHallText:     .asciiz "hall"
RpInsideText:   .asciiz "quest"
RpOverText:     .asciiz "over"
RpPlaceText:    .asciiz "{\"game\":\"F1\",\"server\":\"%s\",\"hall\":\"%s\",\"mark\":\"%04x\",\"by\":\"%04x\",\"stage\":\"%s\""
RpQuestText:    .asciiz ",\"quest\":%d,\"hunters\":%d,\"size\":%d,\"left\":%d,\"names\":[%s],\"locked\":%s,\"keep\":30}"
RpFlareText:    .asciiz "{\"game\":\"F1\",\"server\":\"%s\",\"hall\":\"%s\",\"mark\":\"%04x\",\"on\":%s,\"by\":\"%04x\",\"mod\":\"" + MOD_VERSION + "\",\"name\":\""
RpTrue:         .asciiz "true"
RpFalse:        .asciiz "false"
RpNoServer:     .asciiz "-"
RpWorld:        .asciiz "&world=Z     "
RpNoWorld:      .byte 0
RpPutFlareText: .ascii "PUT /v1/flares HTTP/1.0"
                .byte 13, 10
                .ascii "Host: sos.mhf1x.workers.dev"
                .byte 13, 10
                .ascii "User-Agent: MHF1X"
                .byte 13, 10
                .ascii "Content-Type: application/json"
                .byte 13, 10
                .ascii "Content-Length: %d"
                .byte 13, 10
                .ascii "Connection: close"
                .byte 13, 10
                .byte 13, 10
                .asciiz "%s"
RpPutText:      .ascii "PUT /v1/hunts HTTP/1.0"
                .byte 13, 10
                .ascii "Host: sos.mhf1x.workers.dev"
                .byte 13, 10
                .ascii "User-Agent: MHF1X"
                .byte 13, 10
                .ascii "Content-Type: application/json"
                .byte 13, 10
                .ascii "Content-Length: %d"
                .byte 13, 10
                .ascii "Connection: close"
                .byte 13, 10
                .byte 13, 10
                .asciiz "%s"
RpGetText:      .ascii "GET /v1/board?game=F1&server=%s&since=%s%s HTTP/1.0"
                .byte 13, 10
                .ascii "Host: sos.mhf1x.workers.dev"
                .byte 13, 10
                .ascii "User-Agent: MHF1X"
                .byte 13, 10
                .ascii "Connection: close"
                .byte 13, 10
                .byte 13, 10
                .byte 0
RpNames:        .fill 64                ; four at most, 12 letters each, with quotes and commas
RpBody:         .fill 384
RpOut:          .fill 768
.align 4
