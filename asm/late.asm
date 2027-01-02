; A hunter from the hall enters a hunt that is running already. The game fills its places only at the start, but it empties single
; ones while the hunt runs, and everything it keeps is kept by place. So one more place can be filled with the game's own steps:
; load the hunter, make it, open the connection. The newcomer goes the normal way into a quest, with the list of hunters it gets
; from inside. All hunters there need this version. It talks over the channel of the ping (ping.asm).

LATE_MARK       equ 0x4C58484D          ; "MHXL"
LATE_ASK        equ 0                   ; I want to come: +8 my own record
LATE_WELCOME    equ 1                   ; come: the quest and all hunters
LATE_STATE      equ 2                   ; what has happened in the hunt so far
LATE_ADD        equ 3                   ; to the others inside: make room for this one at this place
LATE_READY      equ 4                   ; from them: done
LM_KIND         equ 4
LM_RECORD       equ 8
LM_PARTY        equ LM_RECORD + MEMBER_SIZE     ; whose quest: the address of who posted it
LM_PLACE        equ LM_PARTY + 6                ; u8
LM_BACK         equ LM_PARTY + 7                ; u8: 0, or 1 + the place that it lost and comes back to (rejoin.asm)
LM_SECRET       equ LM_PARTY + 8        ; the quest's password, as its poster wants it
LATE_REFUSE     equ 5                   ; to the newcomer: that is not the password. As long as LATE_READY
LATE_ASK_SIZE   equ LM_SECRET + 20                ; LATE_ADD has the same form
LATE_READY_SIZE equ 16                  ; +8 for which place, +12 who
LM_TIME         equ 8
LM_LAST         equ 12                  ; 1: the goals are right too
LM_SUPPLY       equ 16                  ; 8 bytes, what is taken from the supply box
LM_BREAKS       equ 24
LM_GOALS        equ 28                  ; 0x20 bytes, QUEST_GOALS
LATE_STATE_SIZE equ LM_GOALS + 0x20
LM_QUEST        equ 8                   ; u16
LM_POSTER       equ 10                  ; u16, SAVE_POSTER
LM_RULES        equ 12                  ; 10 bytes, QUEST_RULES
LM_THERE        equ 22                  ; u8, a bit for each place somebody is at, and from bit 4 on how many the quest takes
LM_LEADER       equ 23                  ; u8
LM_SESSION      equ 24
LM_LEFT         equ LM_SESSION + SESSION_SIZE       ; the quest's time
LATE_WELCOME_SIZE equ LM_LEFT + 4

LATE_FRESH      equ 3000000             ; an invitation older than this may be to a hunt that is over
LATE_WAIT       equ 16                  ; to who asks while another one comes in: you are next
LATE_NO         equ 17                  ; to who asks: not now, +8 why
NO_LATE         equ 2                   ; the last 10 minutes have begun
NO_FULL         equ 3                   ; for now: somebody may be about to drop out
LATE_ALONE      equ 18                  ; does this party still hunt? +8 whose quest, +14 our place. As long as LATE_READY
LATE_STILL      equ 19                  ; yes: +8 the time left, +12 hunters, +13 places
LATE_EVERY      equ 500000              ; microseconds between two questions
LATE_CLOSED     equ 18000               ; the last 10 minutes of a quest, 30 a second: nobody may enter
LATE_LONGEST    equ 45000000            ; so long the way in may take
LATE_SETTLE     equ 20000000            ; then what died before is dead there too, and the goals can be set
LATE_SILENT     equ 0x4120              ; 10.0 seconds, its upper half. The game itself waits 20
LATE_GUEST      equ 90000000            ; so long a newcomer waits for the goals
LATE_ROSTER     equ 8                   ; monsters of a quest at most: too many messages at once end the connection
HIDDEN_Y        equ 0xC69C              ; -19968.0, its upper half
LATE_SHOWS      equ 8                   ; how often we tell the newcomer where we are

NETWORK_STATE_  equ 0xC61               ; u8: 2 in a hall, 5 in a hunt
SESSION         equ 0x6CC               ; own place, number, 2 bytes, then a record for each hunter
SESSION_SIZE    equ 0x1A4
HALL_MEMBERS         equ 0x2BC               ; of the hall
SAVE_PLACE      equ 0x28                ; u8
SAVE_HUNTER     equ 0x2C                ; per place: u8 is there, look at +0xC
SAVE_HUNTER_SIZE equ 0x2C
SAVE_POSTER     equ 0x144
SAVE_LEADER     equ 0x1DC
SAVE_QUEST      equ 0x499C
QUEST_RULES     equ 0x0897A708
SENT_QUEST      equ 0x08973AD0          ; the file of a quest that is not on the disc
UNITS_PTR       equ 0x098D4EC4          ; +0xC hunters, +0x24 how far each is loaded
LINK_PTR        equ 0x0986BA2C
LINK            equ 0x0986B510          ; the connections of a hunt
LK_SOCKET       equ 0x08
LK_STATE        equ 0x21                ; u8, 4 = it runs
LK_COUNT        equ 0x22
LK_OWN          equ 0x23
LK_ADDRESS      equ 0x24                ; 16 each
LK_PEER         equ 0x68                ; u8 each: 3 plays, 4 loads, 6 gone
LK_NOW          equ 0x78
LK_HEARD        equ 0xE0
LK_NUMBER       equ 0x114               ; u8 each
LK_OPENING      equ 0x0985FE30          ; 32 each: state, two clocks, address, socket
LK_ROOM         equ 0x0986B4DC          ; 12 each: used, size, where
LK_ROOMS        equ 0x0986B0B0
QUEST_HUNTERS   equ 0x258
QUEST_GOALS     equ 0x1C
QUEST_FAINTS    equ 0x3A - QUEST_GOALS
QUEST_LISTS     equ 0x7C                ; the monsters of the quest, but not those that belong to an area,
ROSTER_FLAGS    equ 0x2E                ; 2 it is there, 1 dead, 4 dead and the next one comes
ROSTER_SIZE     equ 0x3C                ; each: s16 which or -1, s8 how many are left at 4, s16 its number at 0x2C
SAVE_SUPPLY     equ 0x1CC
UNIT_LED_HERE   equ 0x748               ; u8: this game moves the monster
LINK_GONE       equ 0x172               ; u8, a bit for each place, of *LINK_PTR

LoadHunter1     equ 0x088AC8D0          ; (units, place): v0 = 1 done
LoadHunter2     equ 0x088ACA64
LoadHunter3     equ 0x088ACC34
MakeHunter      equ 0x088AC2B4
OpenLinks       equ 0x08888694          ; (link)
SendHello       equ 0x0888989C          ; (link)
SetNetState     equ 0x0888053C          ; (network, state)
TellNetState    equ 0x08880728          ; (network)
SetGone         equ 0x0888C6C8          ; (place, *LINK_PTR): the game clears the place itself
CloseLink       equ 0x0888C058          ; (where its socket is)
SendMonster     equ 0x09910AB0          ; (unit, 4 = all about it, 0, the place that leads it), in game_task.ovl
SendEvent       equ 0x0888C72C          ; (*LINK_PTR, 6, event)
QuestList       equ 0x088594C8          ; (quest, its lists, 0 or 1): the first monster or 0
LeaveForQuest   equ 0x098E9358          ; (menu, the door), in lobby_task.ovl
HALL_DOOR       equ 3                   ; where the hunter is after the quest: at the door in the hall

; Report, of report.asm
RP_STEP         equ 0                   ; 0 nothing to do, else a step of RpSteps
RP_JOB          equ 4                   ; 1 tell our quest, 2 get the board
RP_SOCKET       equ 8
RP_START        equ 12                  ; of this step
RP_TRY          equ 16
RP_IP           equ 20                  ; of the service
RP_LOOKED       equ 24
RP_SENT         equ 28
RP_PAUSE        equ 32                  ; until the next sign of life
RP_TOLD         equ 36                  ; 1: the service knows a quest of ours
RP_SERVER       equ 40                  ; the name of the public server, 0 = not known yet, -1 = it is none
RP_ASK          equ 44                  ; 1: the board is wanted, 2: at once, even if nothing is new
RP_BOARD        equ 48                  ; how often it has come; it is in RpIn from RP_TEXT on
RP_TEXT         equ 52
RP_FAILED       equ 56                  ; 1: the last board did not come
RP_LENGTH       equ 60
RP_PLACES       equ 64                  ; hunters that our quest takes, 0 = not known
RP_SECRET       equ 68                  ; 1: it has a password

POSTED_MARK     equ 0x5158484D          ; "MHXQ", of posted.asm
M_FLARES        equ 24                  ; of Menu, menu.asm: how many are in the last list

RP_SOS          equ 72                  ; 1: the hunter wants a flare for our quest
RP_SOS_TOLD     equ 76                  ; 1: the service has it
RP_SOS_SENT     equ 80                  ; what the message says that is on the way
RP_SOS_FAILED   equ 84
RP_SOS_AT       equ 88                  ; when it was tried last
RP_SOS_MODE     equ 92                  ; of menu.asm: its row is for a flare
RP_POLLED       equ 96                  ; when the board was asked for last
RP_WAS_OFF      equ 100                 ; 1: there was no network
RP_FOR          equ 104                 ; the server that RpSince belongs to
RP_SIZE         equ 108

; Late
LT_WANT         equ 0                   ; the player wants to enter a running hunt
LT_STEP         equ 4
LT_PLACE        equ 8
LT_CLOCK        equ 12                  ; of the last question or word
LT_START        equ 16
LT_ASKED        equ 20                  ; 1: somebody's record is in LateRecord
LT_WELCOME      equ 24                  ; 1: LateAnswer is filled
LT_SHOWN        equ 28
LT_LEADS        equ 32                  ; 1: we answer the newcomer, 2: and have told it to come
LT_READY        equ 36                  ; a bit for each place that has made room
LT_ADDED        equ 40                  ; 1: the record comes from the one who answers, its place is in LT_PLACE
LT_GUEST        equ 44                  ; 1: we are the newcomer, until the goals came. 2: and play already
LT_STATE        equ 48                  ; 1: LateNews is filled
LT_BUSY         equ 52                  ; 1: do not touch LateRecord
LT_JOINED       equ 56                  ; 1: our quest ran already when we came
LT_CAME         equ 60                  ; when LateAnswer came
LT_TIMED        equ 64                  ; 1: the clock is set by LateNews
LT_HIDDEN       equ 68                  ; 1: the newcomer is made but has not said where it is,
LT_HIDDEN_X     equ 72                  ; and stands here, x, y and z, where the game starts everybody
LT_REFUSED      equ 84                  ; 1: our password was wrong
LT_QUEUED       equ 88                  ; 1: LateQueue is somebody who asks while another one comes in
LT_WAITS        equ 92                  ; 1: we are told to wait for our turn
LT_NO           equ 96                  ; why we are not let in, NO_

; Rejoin, of rejoin.asm
RJ_ALONE        equ 0                   ; since when we are alone, 0 = we are not
RJ_ASKED        equ 4
RJ_FOUND        equ 8                   ; when the party answered last, 0 = it does not
RJ_TOLD         equ 12                  ; 1: the hunter has read it
RJ_GO           equ 16                  ; 1: on the way back to the hall
RJ_SINCE        equ 20                  ; and since when
RJ_NEWS         equ 24                  ; 1: an answer has come:
RJ_LEFT         equ 28                  ; the time,
RJ_HUNTERS      equ 32                  ; and the hunters
RJ_LOST         equ 36                  ; 1: somebody asks us:
RJ_WHO          equ 40                  ; its address,
RJ_WHOSE        equ 48                  ; its party, and at +6 its place
RJ_PARTY        equ 56                  ; our own
RJ_QUESTION     equ 64                  ; 1: to be asked, 2: it is on the screen
RJ_NO           equ 68                  ; 1: the cursor is at No
RJ_DEAF         equ 72
RJ_BACK         equ 76                  ; back into the party's hunt: 1 we ask, 2 the connections, 3 we say that we are there
RJ_TODO         equ 80                  ; a bit for each place that we are not connected to yet
RJ_STARTED      equ 84                  ; 1: the lowest of them is being made
RJ_AT           equ 88                  ; of the last word
RJ_SAID         equ 92                  ; 1: that we load, 0: that we are back
RJ_DEAD         equ 96                  ; large monsters that were dead when we lost the connection
RJ_ALL          equ 100                 ; the places of all others
RJ_SHOWN        equ 104                 ; how far the bar is, in eighths of a hundredth
RJ_SIZE         equ 108
REJOIN_CLOSED   equ 900                 ; the last 30 seconds: who was in the hunt may come back later than others may enter
REJOIN_DEPTH    equ 2                   ; of HUD_MENU_DEPTH: the game knows 0 and 1, and neither draws nor does anything at 2

; Once a frame, everywhere
LateFrame:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    sw      s4, 0x18(sp)
    li      s0, Late
    li      v1, PingGate
    lw      v0, PG_NETWORK(v1)
    li      t0, Posted
    beqzl   v0, @@nothing
    sw      zero, 8(t0)
    lui     v0, hi(NETWORK_PTR)
    lw      s1, lo(NETWORK_PTR)(v0)
    lui     v1, 0x0880
    sltu    v1, s1, v1
    bnez    v1, @@nothing
    lui     v1, 0x0A00
    sltu    v1, s1, v1
    beqz    v1, @@nothing
    nop
    jal     PostedEnter
    nop
    li      v1, PingGate
    lw      v0, PG_SOCKET(v1)
    blez    v0, @@nothing
    lui     v0, hi(SAVE_PTR)
    lw      s2, lo(SAVE_PTR)(v0)
    jal     PostedFrame
    nop
    jal     HallFigures
    nop
    lbu     v0, NETWORK_STATE_(s1)
    li      v1, 5
    beq     v0, v1, @@inside
    li      v1, 2
    bne     v0, v1, @@nothing
    lw      v0, LT_GUEST(s0)
    beqzl   v0, @@hall
    sw      zero, LT_JOINED(s0)
@@hall:
    jal     RejoinOver
    nop
    jal     LateOweNone
    sw      zero, LT_STEP(s0)       ; whom we were letting into the last hunt
    sw      zero, LT_ASKED(s0)
    sw      zero, LT_ADDED(s0)
    sw      zero, LT_BUSY(s0)
    jal     LateGuest
    nop
    b       @@return
    nop
@@inside:
    jal     RejoinFrame
    nop
    bnez    v0, @@return
    lw      v0, LT_GUEST(s0)
    beqz    v0, @@host
    nop
    jal     LateArrive
    nop
    lw      v0, LT_GUEST(s0)
    li      v1, 1
    beq     v0, v1, @@return        ; who plays already makes room for the next one, though its own goals are still to come
    nop
@@host:
    jal     LateHost
    nop
    b       @@return
    nop
@@nothing:
    jal     RejoinOver
    nop
    jal     LateOweNone
    sw      zero, LT_STEP(s0)
    sw      zero, LT_BUSY(s0)
    sw      zero, LT_ASKED(s0)
    sw      zero, LT_WELCOME(s0)
    sw      zero, LT_ADDED(s0)
    sw      zero, LT_GUEST(s0)
    sw      zero, LT_STATE(s0)
    sw      zero, LT_JOINED(s0)
@@return:
    lw      s4, 0x18(sp)
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; In the hall: ask until somebody inside answers, then go. s0 = Late, s1 = network, s2 = save
LateGuest:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, LT_WANT(s0)
    beqz    v0, @@return
    lbu     v0, SAVE_ROOM(s2)
    li      v1, ROOM_HALL
    bne     v0, v1, @@return
    lui     v0, hi(MENU_PTR)
    lw      s3, lo(MENU_PTR)(v0)
    jal     BoardLets
    nop
    beqz    v0, @@return            ; a menu is open
    lw      v0, LT_WELCOME(s0)
    beqz    v0, @@ask
    nop
    jal     SystemTimeLow           ; it can have come while a menu was open
    nop
    lw      v1, LT_CAME(s0)
    subu    v0, v0, v1
    li      v1, LATE_FRESH
    sltu    v0, v0, v1
    bnez    v0, @@go
    nop
    sw      zero, LT_WELCOME(s0)    ; who still wants us says it again twice a second
@@ask:
    jal     LateDue
    nop
    beqz    v0, @@return
    nop
    jal     LateChoose
    nop
    beqz    v0, @@return
    nop
    jal     LateAsk
    li      a0, 0
    b       @@return
    nop
@@go:
    sw      zero, LT_WANT(s0)
    sw      zero, LT_WELCOME(s0)
    sw      zero, LT_STATE(s0)
    ; An event quest is not among the game's own files. Whoever joins in time gets it from its poster; we have it on the disc
    li      a0, LateAnswer
    lhu     a0, LM_QUEST(a0)
    ori     v0, zero, 0xEA60
    sltu    v0, a0, v0
    bnez    v0, @@there
    nop
    jal     BoardFile
    nop
    beqz    v0, @@return
    move    a1, v0
    li      a0, SENT_QUEST
    jal     CopyBytes
    li      a2, EVENT_SIZE
@@there:
    li      v0, 1
    sw      v0, LT_GUEST(s0)
    sw      v0, LT_JOINED(s0)
    sw      zero, LT_TIMED(s0)
    li      s4, LateAnswer
    addiu   a0, s1, SESSION
    addiu   a1, s4, LM_SESSION
    jal     CopyBytes
    li      a2, SESSION_SIZE
    li      a0, QUEST_RULES
    addiu   a1, s4, LM_RULES
    jal     CopyBytes
    li      a2, 10
    lhu     v0, LM_QUEST(s4)
    sh      v0, SAVE_QUEST(s2)
    lhu     v0, LM_POSTER(s4)
    sh      v0, SAVE_POSTER(s2)
    lbu     v0, LM_THERE(s4)
    srl     v0, v0, 4
    li      v1, Report
    sw      v0, RP_PLACES(v1)
    li      a1, BoardSecret         ; should we answer the next one
    lhu     v0, 0(a1)
    sltu    v0, zero, v0
    sw      v0, RP_SECRET(v1)
    li      a0, RpSecret
    jal     CopyBytes
    li      a2, 18
    ; we belong to that party now, the hall hears it from us
    jal     LateOwn
    nop
    beqz    v0, @@told
    nop
    addiu   a0, v0, MEMBER_PARTY
    li      a1, LateParty
    jal     CopyBytes
    li      a2, 6
@@told:
    li      v0, LateParty
    sw      zero, 0(v0)
    sw      zero, 4(v0)
    sw      zero, 0x26C(s2)         ; as the game does for who joins at the board
    move    a0, s1
    jal     SetNetState
    li      a1, 5
    jal     TellNetState
    move    a0, s1
    move    a0, s3
    jal     LeaveForQuest
    li      a1, HALL_DOOR
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = LM_BACK): may we come in? To all, as the party of LateParty is nobody's address. s1 = network
LateAsk:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    jal     LateOwn                 ; our own record, as the hall knows it
    nop
    beqz    v0, @@return
    move    a1, v0
    li      a0, LateOut
    li      v1, LATE_MARK
    sw      v1, 0(a0)
    sw      zero, LM_KIND(a0)
    addiu   a0, a0, LM_RECORD
    jal     CopyBytes
    li      a2, MEMBER_SIZE
    li      a0, LateOut + LM_PARTY
    li      a1, LateParty
    jal     CopyBytes
    li      a2, 6
    li      a0, LateOut
    lw      v0, 0x08(sp)
    sb      zero, LM_PLACE(a0)
    sb      v0, LM_BACK(a0)
    addiu   a0, a0, LM_SECRET
    li      a1, BoardSecret
    jal     CopyBytes
    li      a2, 20
    li      a1, PingAll
    jal     LateSend
    li      a2, LATE_ASK_SIZE
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In the hunt: make room for whoever asked. s0 = Late, s1 = network, s2 = save
LateHost:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      s3, LINK
    lbu     v0, LK_STATE(s3)
    li      v1, 4
    bne     v0, v1, LateReturn        ; the hunt does not run yet, or it ends
    lui     v0, hi(UNITS_PTR)
    lw      s4, lo(UNITS_PTR)(v0)
    beqz    s4, LateReturn
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    beqz    v0, LateReturn
    nop
    jal     LateHide
    nop
    jal     LateOwe
    nop
    jal     LateNotYet
    nop
    ; while we load the newcomer the others do so too, not only after us
    lw      v0, LT_LEADS(s0)
    beqz    v0, @@step
    lw      v0, LT_STEP(s0)
    addiu   v0, v0, -1
    sltiu   v0, v0, 5
    beqz    v0, @@step
    nop
    jal     LateOthers
    lw      a1, LT_READY(s0)
    beq     v0, a1, @@step
    nop
    jal     LateDue
    nop
    beqz    v0, @@step
    nop
    jal     LateCall
    nop
@@step:
    lw      t0, LT_STEP(s0)
    sltiu   v0, t0, 9
    beqz    v0, LateReturn
    sll     t0, t0, 2
    li      t1, LateSteps
    addu    t0, t0, t1
    lw      t0, 0(t0)
    jr      t0
    lw      a1, LT_PLACE(s0)

; (a0 = NO_), to who is in LateRecord
LateSaysNo:
    li      t0, LateOut
    sw      a0, 8(t0)
    li      v0, LATE_MARK
    sw      v0, 0(t0)
    li      v0, LATE_NO
    sw      v0, LM_KIND(t0)
    li      a1, LateRecord
    j       LateSend
    li      a2, LATE_READY_SIZE

; One comes in after the other, each needs some seconds. Who asks meanwhile hears that it goes on, or it would give up too early
LateNotYet:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, LT_QUEUED(s0)
    beqz    v0, @@return
    lw      v0, LT_LEADS(s0)
    beqz    v0, @@done
    nop
    jal     LateOwn                 ; does it ask for our quest?
    nop
    beqz    v0, @@done
    addiu   t1, v0, MEMBER_PARTY
    li      t2, LateQueue + 6
    lhu     t3, 0(t1)
    lhu     t4, 0(t2)
    bne     t3, t4, @@done
    lhu     t3, 2(t1)
    lhu     t4, 2(t2)
    bne     t3, t4, @@done
    lhu     t3, 4(t1)
    lhu     t4, 4(t2)
    bne     t3, t4, @@done
    nop
    li      a0, LateOut
    li      v0, LATE_MARK
    sw      v0, 0(a0)
    li      v0, LATE_WAIT
    sw      v0, LM_KIND(a0)
    li      a1, LateQueue
    jal     LateSend
    li      a2, LATE_READY_SIZE
@@done:
    sw      zero, LT_QUEUED(s0)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; 0: has somebody asked, or does the first of us tell us to make room?
LateStep0:
    lw      v0, LT_ASKED(s0)
    beqz    v0, LateReturn
    lw      v1, LT_ADDED(s0)
    sw      zero, LT_ADDED(s0)
    sw      zero, LT_ASKED(s0)
    lbu     t0, SAVE_PLACE(s2)
    addu    t1, s3, t0
    lbu     t1, LK_PEER(t1)
    li      t2, 3
    bne     t1, t2, LateReturn      ; we still load ourselves
    ; is it our quest?
    sw      v1, 0(sp)
    jal     LateOwn
    nop
    beqz    v0, LateReturn
    lw      v1, 0(sp)
    addiu   t1, v0, MEMBER_PARTY
    lbu     t0, SAVE_PLACE(s2)
    li      t2, LateRecord + MEMBER_SIZE
    lhu     t3, 0(t1)
    lhu     t4, 0(t2)
    bne     t3, t4, LateReturn
    lhu     t3, 2(t1)
    lhu     t4, 2(t2)
    bne     t3, t4, LateReturn
    lhu     t3, 4(t1)
    lhu     t4, 4(t2)
    bne     t3, t4, LateReturn
    sw      zero, LT_LEADS(s0)
    sw      v1, 0(sp)
    jal     LateTwice
    nop
    bnez    v0, LateReturn
    lw      v1, 0(sp)
    lbu     t0, SAVE_PLACE(s2)
    bnez    v1, @@told
    lbu     v1, SAVE_LEADER(s2)
    bne     t0, v1, LateReturn      ; the first of us answers
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    lw      v0, QUEST_TIMER(v0)
    li      t0, LateRecord
    lbu     t0, LM_BACK - LM_RECORD(t0)
    li      v1, LATE_CLOSED
    bnezl   t0, @@closed
    li      v1, REJOIN_CLOSED
@@closed:
    slt     v0, v1, v0
    bnez    v0, @@time
    nop
    jal     LateSaysNo              ; too late for anybody to come
    li      a0, NO_LATE
    b       LateReturn
    nop
@@time:
    li      v1, Report
    lw      v0, RP_SECRET(v1)
    beqz    v0, @@welcome           ; its poster wants only those who know the password
    nop
    ; who was in this hunt and lost the connection needs none: the address is the one that its place had
    li      t0, LateRecord
    lbu     v0, LM_BACK - LM_RECORD(t0)
    beqz    v0, @@password
    addiu   v0, v0, -1
    sltiu   v1, v0, 4
    beqz    v1, @@password
    li      v1, MEMBER_SIZE
    mult    v0, v1
    mflo    v0
    addu    v0, v0, s1
    addiu   v0, v0, QUEST_MEMBERS
    lhu     t1, 0(v0)
    lhu     t2, 0(t0)
    bne     t1, t2, @@password
    lhu     t1, 2(v0)
    lhu     t2, 2(t0)
    bne     t1, t2, @@password
    lhu     t1, 4(v0)
    lhu     t2, 4(t0)
    beq     t1, t2, @@welcome
    nop
@@password:
    li      a0, RpSecret
    li      a1, LateRecord + LM_SECRET - LM_RECORD
    jal     SecretSame
    nop
    bnez    v0, @@welcome
    nop
    li      a0, LateOut
    li      v0, LATE_MARK
    sw      v0, 0(a0)
    li      v0, LATE_REFUSE
    sw      v0, LM_KIND(a0)
    li      a1, LateRecord
    jal     LateSend
    li      a2, LATE_READY_SIZE
    b       LateReturn
    nop
@@welcome:
    li      v1, Report
    lw      v0, RP_PLACES(v1)
    beqz    v0, @@room
    sw      v0, 0(sp)
    jal     ReportPresent
    nop
    lw      v1, 0(sp)
    sltu    v0, v0, v1
    bnez    v0, @@room
    nop
    jal     LateSaysNo
    li      a0, NO_FULL
    b       LateReturn
    nop
@@room:
    li      v0, 1
    sw      v0, LT_LEADS(s0)
    ; who comes back gets its own place, or none: its copy of the hunt has it there
    li      a1, LateRecord
    lbu     a1, LM_BACK - LM_RECORD(a1)
    beqz    a1, @@first
    addiu   a1, a1, -1
    sltiu   v0, a1, 4
    beqz    v0, LateReturn
    li      v0, SAVE_HUNTER_SIZE
    mult    a1, v0
    mflo    v0
    addu    v0, v0, s2
    lbu     v0, SAVE_HUNTER(v0)
    beqz    v0, @@own
    sll     v1, a1, 2
    jal     LateSaysNo              ; somebody else has it
    li      a0, NO_FULL
    b       LateReturn
    nop
@@own:
    addu    v1, v1, s4
    lw      v1, 0x0C(v1)            ; it stands there still: it asks again
    bnez    v1, LateReturn
    nop
    b       @@found
    nop
@@first:
    ; the first free place; the first of all only if there is no other
    li      a1, 1
@@place:
    li      v0, SAVE_HUNTER_SIZE
    mult    a1, v0
    mflo    v0
    addu    v0, v0, s2
    lbu     v0, SAVE_HUNTER(v0)
    bnez    v0, @@taken
    sll     v1, a1, 2
    addu    v1, v1, s4
    lw      v1, 0x0C(v1)            ; who left stands there for 10 seconds more, and then takes along what is loaded for the
    beqz    v1, @@found             ; place: with a newcomer there the game would draw a hunter that is not loaded
@@taken:
    sltiu   v0, a1, 3
    beqz    a1, LateReturn          ; full
    nop
    bnez    v0, @@place
    addiu   a1, a1, 1
    b       @@place
    li      a1, 0
@@told:
    lbu     a1, LateRecord + LM_PLACE - LM_RECORD
    sltiu   v0, a1, 4
    beqz    v0, LateReturn
    nop
    beq     a1, t0, LateReturn      ; that is our own
    sll     v1, a1, 2
    addu    v1, v1, s4
    lw      v1, 0x0C(v1)            ; somebody stands there still. We are told again twice a second
    beqz    v1, @@found
    nop
    jal     LateGone                ; for the first of us that one has left
    move    a0, a1
    b       LateReturn
    nop
@@found:
    sw      a1, LT_PLACE(s0)
    sw      zero, LT_READY(s0)
    sw      zero, LT_CLOCK(s0)
    li      v0, 1
    sw      v0, LT_BUSY(s0)
    jal     SystemTimeLow
    nop
    sw      v0, LT_START(s0)
    ; the record goes to the session, the look to its place
    lw      a1, LT_PLACE(s0)
    li      a0, LateRecord
    sb      a1, LM_PLACE - LM_RECORD(a0)
    li      v0, MEMBER_SIZE
    mult    a1, v0
    mflo    v0
    addu    a0, s1, v0
    addiu   a0, a0, QUEST_MEMBERS
    li      a1, LateRecord
    jal     CopyBytes
    li      a2, MEMBER_SIZE
    jal     LateSaveHunter
    nop
    move    t9, v0
    addiu   a0, v0, 0x0C
    li      a1, LateRecord + MEMBER_LOOK
    li      v0, 1
    sb      v0, 0(t9)
    jal     CopyBytes
    li      a2, 0x20
    lw      a1, LT_PLACE(s0)
    addiu   v0, a1, 1
    lbu     v1, SESSION+1(s1)
    sltu    t0, v1, v0
    beqz    t0, @@counted
    nop
    sb      v0, SESSION+1(s1)
@@counted:
    ; nobody is gone from there
    li      t0, 1
    sllv    t0, t0, a1
    nor     t0, t0, zero
    lui     t1, hi(LINK_PTR)
    lw      t1, lo(LINK_PTR)(t1)
    lbu     v0, LINK_GONE(t1)
    and     v0, v0, t0
    sb      v0, LINK_GONE(t1)
    addu    t1, t1, a1
    sb      zero, 2(t1)
    ; no connection yet, and nothing of it is loaded
    sll     v0, a1, 2
    addu    v1, s3, v0
    li      t0, -1
    sw      t0, LK_SOCKET(v1)
    addu    v1, s4, v0
    sw      zero, 0x24(v1)
    addu    v1, s3, a1
    sb      zero, LK_PEER(v1)
    b       LateNext
    nop

LateStep1:
    jal     LoadHunter1
    move    a0, s4
    b       LateDone
    nop
LateStep2:
    jal     LoadHunter2
    move    a0, s4
    b       LateDone
    nop
LateStep3:
    jal     LoadHunter3
    move    a0, s4
LateDone:
    andi    v0, v0, 0xFF
    beqz    v0, LateReturn
    nop
LateNext:
    lw      v0, LT_STEP(s0)
    addiu   v0, v0, 1
    sw      v0, LT_STEP(s0)
LateReturn:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

LateStep4:
    jal     MakeHunter
    move    a0, s4
    beqz    v0, LateReturn
    lui     v1, hi(QUEST_PTR)
    lw      v1, lo(QUEST_PTR)(v1)
    ; as many as are there now: the game does not take off who left
    move    a0, s2
    li      a1, 4
    li      v0, 0
@@count:
    lbu     t0, SAVE_HUNTER(a0)
    addu    v0, v0, t0
    addiu   a1, a1, -1
    bgtz    a1, @@count
    addiu   a0, a0, SAVE_HUNTER_SIZE
    sb      v0, QUEST_HUNTERS(v1)
    lw      v0, LT_PLACE(s0)
    sll     v0, v0, 2
    addu    v0, v0, s4
    lw      v0, 0x0C(v0)
    beqz    v0, LateNext
    nop
    lw      t0, 0x230(v0)
    lw      t1, 0x234(v0)
    lw      t2, 0x238(v0)
    sw      t0, LT_HIDDEN_X(s0)
    sw      t1, LT_HIDDEN_X+4(s0)
    sw      t2, LT_HIDDEN_X+8(s0)
    li      t0, 1
    sw      t0, LT_HIDDEN(s0)
    jal     LateHide
    nop
    b       LateNext
    nop

; The newcomer would stand inside of whoever has not left the start yet, and flicker, until its first word about its place comes.
; So long it is deep under the ground. s0 = Late, s4 = units
LateHide:
    lw      v0, LT_HIDDEN(s0)
    beqz    v0, @@return
    lw      v0, LT_PLACE(s0)
    sll     v0, v0, 2
    addu    v0, v0, s4
    lw      v0, 0x0C(v0)
    beqz    v0, @@over                  ; it is gone
    lui     t3, HIDDEN_Y
    lw      t0, 0x230(v0)
    lw      t1, LT_HIDDEN_X(s0)
    bne     t0, t1, @@seen
    lw      t0, 0x238(v0)
    lw      t1, LT_HIDDEN_X+8(s0)
    bne     t0, t1, @@seen
    lw      t0, LT_STEP(s0)
    addiu   t0, t0, -4
    sltiu   t0, t0, 5
    beqz    t0, @@seen                  ; it is here for some seconds, or does not come
    nop
    jr      ra
    sw      t3, 0x234(v0)
@@seen:
    lw      t0, 0x234(v0)
    bne     t0, t3, @@over
    lw      t1, LT_HIDDEN_X+4(s0)
    sw      t1, 0x234(v0)
@@over:
    sw      zero, LT_HIDDEN(s0)
@@return:
    jr      ra
    nop

; 5: listen for it
LateStep5:
    jal     LateListen
    nop
    lw      a1, LT_PLACE(s0)
    lbu     v0, SESSION+1(s1)
    sb      v0, LK_COUNT(s3)
    sll     t0, a1, 2
    addu    t0, t0, a1
    sll     v0, a1, 4
    addu    a0, s3, v0
    addiu   a0, a0, LK_ADDRESS
    li      a1, LateRecord
    jal     CopyBytes
    li      a2, 6
    ; its room for what comes
    lw      a1, LT_PLACE(s0)
    li      v0, 12
    mult    a1, v0
    mflo    v0
    li      v1, LK_ROOM
    addu    v1, v1, v0
    sw      zero, 0(v1)
    li      v0, 0xFF
    sw      v0, 4(v1)
    mult    a1, v0
    mflo    v0
    li      t0, LK_ROOMS
    addu    v0, v0, t0
    sw      v0, 8(v1)
    addu    v1, s3, a1
    li      v0, 0x80
    sb      v0, LK_NUMBER(v1)
    addu    v1, v1, a1
    sh      zero, 0x118(v1)
    sh      zero, 0x100(v1)
    sh      zero, 0x108(v1)
    b       LateNext
    nop

; 6: call it in when all of us have made room, until it is connected
LateStep6:
    jal     LateTooLong
    nop
    bnez    v0, LateGiveUp
    nop
    jal     LateDue
    nop
    beqz    v0, @@open
    lw      v0, LT_LEADS(s0)
    beqz    v0, @@ready
    nop
    jal     LateOthers
    lw      a1, LT_READY(s0)
    beq     v0, a1, @@welcome
    nop
    jal     LateCall
    nop
    b       @@open
    nop
@@welcome:
    lw      v0, LT_LEADS(s0)
    addiu   v0, v0, -1
    bnez    v0, @@again
    li      v0, 2
    sw      v0, LT_LEADS(s0)
    jal     SystemTimeLow           ; the way in starts now, however long the others took to make room
    nop
    sw      v0, LT_START(s0)
@@again:
    jal     LateWelcome
    nop
    b       @@open
    nop
@@ready:
    li      a0, LateOut
    li      v0, LATE_MARK
    sw      v0, 0(a0)
    li      v0, LATE_READY
    sw      v0, LM_KIND(a0)
    lw      v0, LT_PLACE(s0)
    sw      v0, 8(a0)
    lbu     v0, SAVE_PLACE(s2)
    sw      v0, 12(a0)
    li      a1, PingAll
    jal     LateSend
    li      a2, LATE_READY_SIZE
@@open:
    jal     OpenLinks
    move    a0, s3
    lw      a1, LT_PLACE(s0)
    sll     v0, a1, 5
    li      v1, LK_OPENING
    addu    v1, v1, v0
    lw      v0, 0(v1)
    li      t0, 6
    beq     v0, t0, @@opened
    sltiu   v0, v0, 7
    bnez    v0, LateReturn
    nop
    jal     LateListen              ; too long: again
    nop
    b       LateReturn
    nop
@@opened:
    lw      v0, 0x1C(v1)
    sll     t0, a1, 2
    addu    t0, s3, t0
    sw      v0, LK_SOCKET(t0)
    lwc1    f0, LK_NOW(s3)
    swc1    f0, LK_HEARD(t0)
    addu    t0, s3, a1
    li      v0, 3
    sb      v0, LK_PEER(t0)
    b       LateNext
    nop

; 7: greet it until it says that it loads
LateStep7:
    jal     LateTooLong
    nop
    bnez    v0, LateGiveUp
    nop
    jal     LateDue
    nop
    beqz    v0, @@look
    nop
    jal     SendHello
    move    a0, s3
@@look:
    lw      a1, LT_PLACE(s0)
    addu    t0, s3, a1
    lbu     v0, LK_PEER(t0)
    sltiu   v0, v0, 4
    bnez    v0, LateReturn
    nop
    sw      zero, LT_SHOWN(s0)
    b       LateNext
    nop

; (a0 = our own hunter): says to all where it stands. v0 = 0: not now.
; Telling that ends a way to another area. Before its end our hunter would stay where it was: in the rocks of the new area, or lying
; there for ever after a faint
LateWhere:
    lbu     v0, UNIT_MOVES(a0)
    bnez    v0, @@not
    nop
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    addiu   a3, sp, 0x10
    lbu     v0, UNIT_AREA(a0)
    sh      v0, 0(a3)
    lwc1    f0, 0x230(a0)
    swc1    f0, 4(a3)
    lwc1    f0, 0x234(a0)
    swc1    f0, 8(a3)
    lwc1    f0, 0x238(a0)
    swc1    f0, 12(a3)
    lhu     v0, 0x350(a0)
    sh      v0, 16(a3)
    lw      t9, 0(a0)
    lw      t9, 0x40(t9)
    li      a1, 3
    li      a2, 0
    jalr    t9
    li      t0, 0
    lw      ra, 0x2C(sp)
    addiu   sp, sp, 0x30
    jr      ra
    li      v0, 1
@@not:
    jr      ra
    li      v0, 0

; 8: it is back when it has loaded. Then it hears where we are and what has happened
LateStep8:
    addu    t0, s3, a1
    lbu     v0, LK_PEER(t0)
    li      v1, 4
    beq     v0, v1, LateReturn
    li      v1, 3
    bne     v0, v1, LateEnd         ; it is gone
    nop
    jal     LateDue
    nop
    beqz    v0, LateReturn
    lbu     t0, SAVE_PLACE(s2)
    sll     t0, t0, 2
    addu    t0, s4, t0
    lw      a0, 0x0C(t0)            ; our own hunter
    beqz    a0, LateEnd
    nop
    jal     LateWhere
    nop
    beqz    v0, LateReturn
    nop
    lw      v0, LT_SHOWN(s0)
    li      v1, 1
    bne     v0, v1, @@more
    nop
    jal     LateMonsters
    nop
@@more:
    jal     LateTell
    li      a0, 0
    lw      v0, LT_SHOWN(s0)
    addiu   v0, v0, 1
    sw      v0, LT_SHOWN(s0)
    sltiu   v0, v0, LATE_SHOWS
    bnez    v0, LateReturn
    nop
    ; when that has settled it gets the goals. Until then the next one can come already
    lw      v0, LT_LEADS(s0)
    beqz    v0, LateEnd
    nop
    jal     SystemTimeLow
    nop
    ori     v0, v0, 1
    lw      a0, LT_PLACE(s0)
    li      v1, 12
    mult    a0, v1
    mflo    a0
    li      v1, LateOwed
    addu    a0, a0, v1
    sw      v0, 0(a0)
    addiu   a0, a0, 4
    li      a1, LateRecord
    jal     CopyBytes
    li      a2, 6
LateEnd:
    sw      zero, LT_ASKED(s0)
    sw      zero, LT_ADDED(s0)
    sw      zero, LT_BUSY(s0)
    sw      zero, LT_STEP(s0)
    b       LateReturn
    nop

; The goals, to everybody whose time has come
LateOwe:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s5, 0x18(sp)
    sw      s6, 0x14(sp)
    li      s5, LateOwed
    li      s6, 4
@@place:
    lw      v0, 0(s5)
    beqz    v0, @@next
    nop
    jal     SystemTimeLow
    nop
    lw      v1, 0(s5)
    subu    v0, v0, v1
    li      v1, LATE_SETTLE
    sltu    v0, v0, v1
    bnez    v0, @@next
    nop
    sw      zero, 0(s5)
    li      a0, 1
    jal     LateTellTo
    addiu   a1, s5, 4
    li      a0, 1
    jal     LateTellTo              ; once more, if one is lost
    addiu   a1, s5, 4
@@next:
    addiu   s6, s6, -1
    bgtz    s6, @@place
    addiu   s5, s5, 12
    lw      s6, 0x14(sp)
    lw      s5, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Changes only v0. Its caller uses the place behind the jump
LateOweNone:
    li      v0, LateOwed
    sw      zero, 0(v0)
    sw      zero, 12(v0)
    sw      zero, 24(v0)
    jr      ra
    sw      zero, 36(v0)

; In place of LinkGone: (link, what the other thinks of each place). In the game whoever is gone for one is gone for all at once. But
; a place can be filled again now: two who know that the last one left tell it each other again and again, and the newcomer is thrown
; out, and with it, as its connections break, others. So others are believed only about who is silent here too
LateGossip:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    move    s0, a0
    move    s1, a1
    li      s2, 0
@@place:
    lbu     v0, LK_COUNT(s0)
    sltu    v0, s2, v0
    beqz    v0, @@return
    addu    t0, s1, s2
    lbu     t0, 0(t0)
    li      v1, 6
    bne     t0, v1, @@next
    addu    t1, s0, s2
    lbu     t1, LK_PEER(t1)
    beq     t1, v1, @@next
    lbu     v0, LK_STATE(s0)
    li      v1, 4
    beq     v0, v1, @@runs
    nop
    li      v1, Late
    lw      v0, LT_JOINED(v1)
    beqz    v0, @@gone              ; a hunt that starts, as in the game
    nop
@@runs:
    sltiu   v0, t1, 3
    bnez    v0, @@next              ; nobody is there, or on the way in
    lbu     v0, LK_OWN(s0)
    beq     v0, s2, @@next
    sll     v0, s2, 2
    addu    v0, v0, s0
    lwc1    f0, LK_NOW(s0)
    lwc1    f1, LK_HEARD(v0)
    sub.s   f0, f0, f1
    lui     v1, LATE_SILENT
    mtc1    v1, f1
    nop
    c.lt.s  f0, f1
    nop
    bc1t    @@next
    nop
@@gone:
    move    a0, s0
    move    a1, s2
    jal     LinkPeer
    li      a2, 6
@@next:
    b       @@place
    addiu   s2, s2, 1
@@return:
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; To the others inside: make room
LateCall:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, LateOut
    li      v0, LATE_MARK
    sw      v0, 0(a0)
    li      v0, LATE_ADD
    sw      v0, LM_KIND(a0)
    addiu   a0, a0, LM_RECORD
    li      a1, LateRecord
    jal     CopyBytes
    li      a2, MEMBER_SIZE + 8
    li      a1, PingAll
    jal     LateSend
    li      a2, LATE_ASK_SIZE
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; It did not come: the game clears a place whose hunter is gone
LateGiveUp:
    jal     LateGone
    lw      a0, LT_PLACE(s0)
    b       LateEnd
    nop

; (place): whoever is there has left. The connection is closed, and the game does the rest, as if it had noticed itself
LateGone:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    lui     v0, hi(LINK_PTR)
    lw      v0, lo(LINK_PTR)(v0)
    lbu     v0, LINK_GONE(v0)
    srlv    v0, v0, a0
    andi    v0, v0, 1
    bnez    v0, @@return            ; it knows
    sll     v0, a0, 5
    li      v1, LK_OPENING
    addu    v1, v1, v0
    li      v0, 8
    sw      v0, 0(v1)
    addu    v0, s3, a0
    li      t0, 6
    sb      t0, LK_PEER(v0)
    jal     CloseLink
    addiu   a0, v1, 0x1C
    lw      a0, 0x08(sp)
    sll     v0, a0, 2
    addu    v0, s3, v0
    li      t0, -1
    sw      t0, LK_SOCKET(v0)
    lui     a1, hi(LINK_PTR)
    jal     SetGone
    lw      a1, lo(LINK_PTR)(a1)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; v0 = 1 if who asks is in this hunt already, as far as we know: a game that was closed or lost its network comes back before
; the others have noticed. The old one goes first. Needs LateRecord
LateTwice:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, 0
    li      t9, LateRecord
@@place:
    lbu     v0, SAVE_PLACE(s2)
    beq     a0, v0, @@next
    li      v0, SAVE_HUNTER_SIZE
    mult    a0, v0
    mflo    v0
    addu    v0, v0, s2
    lbu     v0, SAVE_HUNTER(v0)
    beqz    v0, @@next
    li      v0, MEMBER_SIZE
    mult    a0, v0
    mflo    v0
    addu    v0, v0, s1
    addiu   v0, v0, QUEST_MEMBERS
    lhu     t0, 0(v0)
    lhu     t1, 0(t9)
    bne     t0, t1, @@next
    lhu     t0, 2(v0)
    lhu     t1, 2(t9)
    bne     t0, t1, @@next
    lhu     t0, 4(v0)
    lhu     t1, 4(t9)
    bne     t0, t1, @@next
    nop
    jal     LateGone
    nop
    b       @@return
    li      v0, 1
@@next:
    addiu   a0, a0, 1
    sltiu   v0, a0, 4
    bnez    v0, @@place
    nop
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; v0 = 1 if the way in takes too long
LateTooLong:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SystemTimeLow
    nop
    lw      v1, LT_START(s0)
    subu    v0, v0, v1
    li      v1, LATE_LONGEST
    lw      t0, LT_LEADS(s0)
    bnez    t0, @@limit
    nop
    sll     v1, v1, 1               ; the others start before the newcomer is told: who gives up too early never sees it
@@limit:
    sltu    v0, v1, v0
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; v0 = a bit for each place that has a hunter, without ourselves and the newcomer
LateOthers:
    li      v0, 0
    li      t0, 0
@@place:
    li      t1, SAVE_HUNTER_SIZE
    mult    t0, t1
    mflo    t1
    addu    t1, t1, s2
    lbu     t1, SAVE_HUNTER(t1)
    beqz    t1, @@next
    lbu     t2, SAVE_PLACE(s2)
    beq     t0, t2, @@next
    lw      t2, LT_PLACE(s0)
    beq     t0, t2, @@next
    li      t2, 1
    sllv    t2, t2, t0
    or      v0, v0, t2
@@next:
    addiu   t0, t0, 1
    sltiu   t1, t0, 4
    bnez    t1, @@place
    nop
    jr      ra
    nop

; All about the monsters we move, and which large ones are dead
LateMonsters:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s5, 0x18(sp)
    sw      s6, 0x14(sp)
    li      s5, 0
@@unit:
    sll     v0, s5, 2
    li      a0, MONSTER_LIST
    addu    a0, a0, v0
    lw      a0, 0(a0)
    beqz    a0, @@next
    nop
    lbu     v0, UNIT_LED_HERE(a0)
    beqz    v0, @@next
    lh      v0, UNIT_HP(a0)
    blez    v0, @@next              ; the event below does that
    li      a1, 4
    li      a2, 0
    jal     SendMonster
    addiu   a3, s2, SAVE_PLACE
@@next:
    addiu   s5, s5, 1
    sltiu   v0, s5, MONSTER_SLOTS
    bnez    v0, @@unit
    nop
    lw      v0, LT_LEADS(s0)
    beqz    v0, @@return
    lui     a0, hi(QUEST_PTR)
    lw      a0, lo(QUEST_PTR)(a0)
    lw      a1, QUEST_LISTS(a0)
    beqz    a1, @@return
    nop
    jal     QuestList
    li      a2, 1                   ; the other list has another form
    beqz    v0, @@return
    move    s6, v0
    li      s5, LATE_ROSTER
@@monster:
    lh      v0, 0(s6)
    bltz    v0, @@return
    lhu     v0, ROSTER_FLAGS(s6)
    andi    v1, v0, 2               ; it lives: the event would kill it there
    bnez    v1, @@passed
    andi    v1, v0, 5               ; it has not come yet
    beqz    v1, @@passed
    nop
    li      a2, LateEvent
    lhu     v0, 0x2C(s6)
    sh      v0, 4(a2)
    lb      v0, 4(s6)
    bltz    v0, @@passed
    sll     v0, v0, 8
    ori     v0, v0, 0xFF            ; in no area of its own
    sh      v0, 6(a2)
    lui     a0, hi(LINK_PTR)
    lw      a0, lo(LINK_PTR)(a0)
    jal     SendEvent
    li      a1, 6
@@passed:
    addiu   s5, s5, -1
    bnez    s5, @@monster
    addiu   s6, s6, ROSTER_SIZE
@@return:
    lw      s6, 0x14(sp)
    lw      s5, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (1 = the goals too): time, faints, supplies
LateTell:
    lw      v0, LT_LEADS(s0)
    li      a1, LateRecord
    bnez    v0, LateTellTo
    nop
    jr      ra
    nop
; (the same, address)
LateTellTo:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a1, 0x08(sp)
    li      t0, LateOut
    sw      a0, LM_LAST(t0)
    li      v0, LATE_MARK
    sw      v0, 0(t0)
    li      v0, LATE_STATE
    sw      v0, LM_KIND(t0)
    lui     t1, hi(QUEST_PTR)
    lw      t1, lo(QUEST_PTR)(t1)
    lw      v0, QUEST_TIMER(t1)
    sw      v0, LM_TIME(t0)
    lw      v0, SAVE_SUPPLY(s2)
    sw      v0, LM_SUPPLY(t0)
    lw      v0, SAVE_SUPPLY+4(s2)
    sw      v0, LM_SUPPLY+4(t0)
    lw      v0, QUEST_BREAKS(t1)
    sw      v0, LM_BREAKS(t0)
    addiu   a0, t0, LM_GOALS
    addiu   a1, t1, QUEST_GOALS
    jal     CopyBytes
    li      a2, 0x20
    lw      a1, 0x08(sp)
    jal     LateSend
    li      a2, LATE_STATE_SIZE
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; We are the newcomer, on the way in or just arrived
LateArrive:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      s3, LINK
    lbu     v0, LK_STATE(s3)
    beqz    v0, @@return
    nop
    jal     LateClock
    nop
    lbu     v0, LK_STATE(s3)
    sltiu   v1, v0, 4
    beqz    v1, @@inside
    nop
    li      t0, LateAnswer
    lbu     v1, LM_LEADER(t0)
    sb      v1, SAVE_LEADER(s2)
    li      v1, 2
    bne     v0, v1, @@return
    ; the connections open: nobody comes from the places that are empty
    lbu     t1, LM_THERE(t0)
    li      t0, 0
@@place:
    srlv    v0, t1, t0
    andi    v0, v0, 1
    bnez    v0, @@next
    lbu     v0, SESSION+1(s1)
    sltu    v0, t0, v0
    beqz    v0, @@next
    sll     v0, t0, 5
    li      v1, LK_OPENING
    addu    v1, v1, v0
    li      v0, 8
    sw      v0, 0(v1)
    li      v0, SAVE_HUNTER_SIZE
    mult    t0, v0
    mflo    v0
    addu    v0, v0, s2
    sb      zero, SAVE_HUNTER(v0)
@@next:
    addiu   t0, t0, 1
    sltiu   v0, t0, 4
    bnez    v0, @@place
    nop
    b       @@return
    nop
@@inside:
    lbu     v0, LK_OWN(s3)
    addu    v0, v0, s3
    lbu     v0, LK_PEER(v0)
    li      v1, 3
    bne     v0, v1, @@loads
    li      v0, 2
    sw      v0, LT_GUEST(s0)
@@loads:
    jal     SystemTimeLow
    nop
    lw      v1, LT_CAME(s0)
    subu    v0, v0, v1
    li      v1, LATE_GUEST
    sltu    v0, v1, v0
    beqz    v0, @@news
    lw      v0, LT_STATE(s0)
    beqzl   v0, @@return
    sw      zero, LT_GUEST(s0)      ; what was still to come is lost
@@news:
    lw      v0, LT_STATE(s0)
    beqz    v0, @@return
    lui     t1, hi(QUEST_PTR)
    lw      t1, lo(QUEST_PTR)(t1)
    beqz    t1, @@return            ; the hunt ends just now
    nop
    li      t0, LateNews
    lw      v0, LM_TIME(t0)
    sw      v0, QUEST_TIMER(t1)
    li      v0, 1
    sw      v0, LT_TIMED(s0)
    lw      v0, LM_SUPPLY(t0)
    lw      v1, SAVE_SUPPLY(s2)
    or      v0, v0, v1
    sw      v0, SAVE_SUPPLY(s2)
    lw      v0, LM_SUPPLY+4(t0)
    lw      v1, SAVE_SUPPLY+4(s2)
    or      v0, v0, v1
    sw      v0, SAVE_SUPPLY+4(s2)
    lw      v0, LM_BREAKS(t0)
    lw      v1, QUEST_BREAKS(t1)
    or      v0, v0, v1
    sw      v0, QUEST_BREAKS(t1)
    lb      v0, LM_GOALS+QUEST_FAINTS(t0)
    sb      v0, QUEST_GOALS+QUEST_FAINTS(t1)
    lw      v0, LM_LAST(t0)
    beqz    v0, @@done
    sw      zero, LT_STATE(s0)
    sw      zero, LT_GUEST(s0)
    addiu   a0, t1, QUEST_GOALS
    addiu   a1, t0, LM_GOALS
    jal     CopyBytes
    li      a2, 0x1A
@@done:
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The clock is the host's from the first moment on: what was left when the welcome came, less the time since. s0 = Late
LateClock:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, LT_TIMED(s0)
    bnez    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    lw      v1, LT_CAME(s0)
    subu    v0, v0, v1
    li      v1, 100000              ; 3 frames
    divu    v0, v1
    mflo    v0
    sll     v1, v0, 1
    addu    v0, v0, v1
    li      t0, LateAnswer
    lw      t0, LM_LEFT(t0)
    subu    v0, t0, v0
    lui     t1, hi(QUEST_PTR)
    lw      t1, lo(QUEST_PTR)(t1)
    beqz    t1, @@return
    nop
    sw      v0, QUEST_TIMER(t1)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; v0 = our own record in the hall, or 0
LateOwn:
    lb      t0, MEMBER_COUNT(s1)
    addiu   v0, s1, HALL_MEMBERS
    li      t1, PingOwn
    lw      t2, 0(t1)
    lhu     t3, 4(t1)
@@member:
    blez    t0, @@none
    lw      t4, 0(v0)
    bne     t4, t2, @@next
    lhu     t5, 4(v0)
    beq     t5, t3, @@return
    nop
@@next:
    addiu   t0, t0, -1
    b       @@member
    addiu   v0, v0, MEMBER_SIZE
@@none:
    li      v0, 0
@@return:
    jr      ra
    nop

; v0 = 1: LateParty is the quest to enter. Without one it is the first in this hall that is hunted
LateChoose:
    li      t0, LateParty
    lhu     v0, 0(t0)
    lhu     v1, 4(t0)
    or      v0, v0, v1
    bnez    v0, @@known
    lb      t1, MEMBER_COUNT(s1)
    addiu   t2, s1, HALL_MEMBERS
@@member:
    blez    t1, @@none
    lbu     v0, MEMBER_STATE(t2)
    li      v1, MEMBER_LEAVING
    beq     v0, v1, @@found
    addiu   t1, t1, -1
    b       @@member
    addiu   t2, t2, MEMBER_SIZE
@@found:
    lhu     v0, MEMBER_PARTY(t2)
    sh      v0, 0(t0)
    lhu     v0, MEMBER_PARTY+2(t2)
    sh      v0, 2(t0)
    lhu     v0, MEMBER_PARTY+4(t2)
    sh      v0, 4(t0)
@@known:
    jr      ra
    li      v0, 1
@@none:
    jr      ra
    li      v0, 0

; v0 = the entry of the newcomer's place in the save
LateSaveHunter:
    lw      v0, LT_PLACE(s0)
    li      v1, SAVE_HUNTER_SIZE
    mult    v0, v1
    mflo    v0
    addu    v0, v0, s2
    jr      ra
    addiu   v0, v0, SAVE_HUNTER

; The game's own list of connections to open: only the newcomer's is new
LateListen:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      a1, LT_PLACE(s0)
    sll     v0, a1, 5
    li      v1, LK_OPENING
    addu    v1, v1, v0
    lbu     t0, LK_OWN(s3)
    sltu    t0, t0, a1
    bnez    t0, @@mode              ; the later place comes to the earlier one
    li      v0, 4
    li      v0, 1
@@mode:
    sw      v0, 0(v1)
    lwc1    f0, LK_NOW(s3)
    swc1    f0, 4(v1)
    swc1    f0, 8(v1)
    li      v0, -1
    sw      v0, 0x1C(v1)
    addiu   a0, v1, 0x0C
    li      a1, LateRecord
    jal     CopyBytes
    li      a2, 6
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Tells the newcomer the quest and who is in it
LateWelcome:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, LateOut
    li      v0, LATE_MARK
    sw      v0, 0(t0)
    li      v0, LATE_WELCOME
    sw      v0, LM_KIND(t0)
    lhu     v0, SAVE_QUEST(s2)
    sh      v0, LM_QUEST(t0)
    lhu     v0, SAVE_POSTER(s2)
    sh      v0, LM_POSTER(t0)
    addiu   a0, t0, LM_RULES
    li      a1, QUEST_RULES
    jal     CopyBytes
    li      a2, 10
    li      a0, LateOut + LM_SESSION
    addiu   a1, s1, SESSION
    jal     CopyBytes
    li      a2, SESSION_SIZE
    jal     LateOthers
    nop
    li      t0, LateOut
    li      t1, 1
    lw      v1, LT_PLACE(s0)
    sb      v1, LM_SESSION(t0)
    sllv    v1, t1, v1
    or      v0, v0, v1
    lbu     v1, SAVE_PLACE(s2)
    sllv    v1, t1, v1
    or      v0, v0, v1
    li      v1, Report
    lw      v1, RP_PLACES(v1)
    sll     v1, v1, 4
    or      v0, v0, v1
    sb      v0, LM_THERE(t0)
    lbu     v0, SAVE_LEADER(s2)
    sb      v0, LM_LEADER(t0)
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    lw      v0, QUEST_TIMER(v0)
    sw      v0, LM_LEFT(t0)
    li      a1, LateRecord
    jal     LateSend
    li      a2, LATE_WELCOME_SIZE
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a1 = to whom, a2 = size): what is in LateOut
LateSend:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    move    t0, a2
    li      v0, PingGate
    lw      a0, PG_SOCKET(v0)
    li      a2, PING_PORT
    li      a3, LateOut
    li      t1, 0
    jal     SendPing
    li      t2, 1
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; v0 = 1 twice a second
LateDue:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SystemTimeLow
    nop
    lw      v1, LT_CLOCK(s0)
    subu    v1, v0, v1
    li      t0, LATE_EVERY
    sltu    t1, v1, t0
    bnez    t1, @@return
    xori    t1, t1, 1
    sw      v0, LT_CLOCK(s0)
@@return:
    move    v0, t1
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In the thread of the ping: a message that is none of its own is in PingIn, its size in PingLength
LateTake:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a1, PingIn
    lw      v0, 0(a1)
    li      v1, POSTED_MARK
    bne     v0, v1, @@late
    nop
    jal     PostedTake
    nop
    b       @@return
    nop
@@late:
    li      v1, LATE_MARK
    bne     v0, v1, @@return
    nop
    li      t0, PingLength
    lw      t0, 0(t0)
    li      t9, Late
    lw      t1, LM_KIND(a1)
    beqz    t1, @@ask
    li      v1, LATE_WELCOME
    beq     t1, v1, @@welcome
    li      v1, LATE_STATE
    beq     t1, v1, @@state
    li      v1, LATE_ADD
    beq     t1, v1, @@ask
    li      v1, LATE_WAIT
    beq     t1, v1, @@wait
    li      v1, LATE_NO
    beq     t1, v1, @@no
    addiu   v0, t1, -LATE_ALONE
    sltiu   v0, v0, 2
    bnez    v0, @@rejoin
    li      v1, LATE_REFUSE
    beq     t1, v1, @@refused
    li      v1, LATE_READY
    bne     t1, v1, @@return
    li      v1, LATE_READY_SIZE
    bne     t0, v1, @@return
    lw      v0, 8(a1)
    lw      v1, LT_PLACE(t9)
    bne     v0, v1, @@return
    lw      v1, 12(a1)
    andi    v1, v1, 3
    li      v0, 1
    sllv    v0, v0, v1
    lw      v1, LT_READY(t9)
    or      v0, v0, v1
    b       @@return
    sw      v0, LT_READY(t9)
@@rejoin:
    li      v1, LATE_READY_SIZE
    bne     t0, v1, @@return
    nop
    jal     RejoinTake
    nop
    b       @@return
    nop
@@wait:
    li      v1, LATE_READY_SIZE
    bne     t0, v1, @@return
    lw      v0, LT_WANT(t9)
    b       @@return
    sw      v0, LT_WAITS(t9)
@@no:
    li      v1, LATE_READY_SIZE
    bne     t0, v1, @@return
    lw      v0, LT_WANT(t9)
    beqz    v0, @@return
    lw      v0, 8(a1)
    b       @@return
    sw      v0, LT_NO(t9)
@@queue:                            ; t1 = 0: it asks itself
    bnez    t1, @@return
    lw      v0, LT_QUEUED(t9)
    bnez    v0, @@return
    nop
    li      a0, LateQueue
    addiu   a1, a1, LM_RECORD
    jal     CopyBytes
    li      a2, 6
    li      a0, LateQueue + 6
    li      a1, PingIn + LM_PARTY
    jal     CopyBytes
    li      a2, 6
    li      t9, Late
    li      v0, 1
    b       @@return
    sw      v0, LT_QUEUED(t9)
@@refused:
    li      v1, LATE_READY_SIZE
    bne     t0, v1, @@return
    lw      v0, LT_WANT(t9)
    b       @@return
    sw      v0, LT_REFUSED(t9)
@@state:
    li      v1, LATE_STATE_SIZE
    bne     t0, v1, @@return
    lw      v0, LT_GUEST(t9)
    beqz    v0, @@return
    lw      v0, LT_STATE(t9)
    bnez    v0, @@return
    li      a2, LATE_STATE_SIZE
    li      a0, LateNews
    jal     CopyBytes
    nop
    li      t9, Late
    li      v0, 1
    b       @@return
    sw      v0, LT_STATE(t9)
@@welcome:
    li      v1, LATE_WELCOME_SIZE
    bne     t0, v1, @@return
    lw      v0, LT_WANT(t9)
    beqz    v0, @@return
    lw      v0, LT_WELCOME(t9)
    bnez    v0, @@return
    move    a2, v1
    li      a0, LateAnswer
    jal     CopyBytes
    nop
    jal     SystemTimeLow
    nop
    li      t9, Late
    sw      v0, LT_CAME(t9)
    li      v0, 1
    b       @@return
    sw      v0, LT_WELCOME(t9)
@@ask:
    li      v1, LATE_ASK_SIZE
    bne     t0, v1, @@return
    lw      v0, LT_ASKED(t9)
    bnez    v0, @@return            ; the game has not looked at the last one yet
    lw      v0, LT_BUSY(t9)
    bnez    v0, @@queue
    lw      v0, LT_GUEST(t9)
    li      v1, 1
    beq     v0, v1, @@return
    li      a2, MEMBER_SIZE + 28
    beqz    t1, @@take
    li      v0, 0
    lbu     v0, LM_PLACE(a1)
    sltiu   v1, v0, 4
    beqz    v1, @@return
    nop
    sw      v0, LT_PLACE(t9)
    li      v0, 1
@@take:
    sw      v0, LT_ADDED(t9)
    li      a0, LateRecord
    jal     CopyBytes
    addiu   a1, a1, LM_RECORD
    ; it belongs to the party now
    li      a0, LateRecord + MEMBER_PARTY
    li      a1, LateRecord + MEMBER_SIZE
    jal     CopyBytes
    li      a2, 6
    li      t9, Late
    li      v0, 1
    sw      v0, LT_ASKED(t9)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
LateSteps:      .word LateStep0, LateStep1, LateStep2, LateStep3, LateStep4, LateStep5, LateStep6, LateStep7, LateStep8
Late:           .word 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
LateQueue:      .fill 12                ; the address of who asks, and of the party it asks for
.align 4
LateOwed:       .fill 4*12              ; per place: since when, 0 = nobody waits for its goals, and the address
LateEvent:      .byte 7, 0
                .halfword 0, 0, 0
LateParty:      .word 0, 0              ; whose quest we want to enter
LateRecord:     .fill MEMBER_SIZE + 28    ; and the party, the place, the password
LateNews:       .fill LATE_STATE_SIZE
LateOut:        .fill LATE_WELCOME_SIZE
LateAnswer:     .fill LATE_WELCOME_SIZE
