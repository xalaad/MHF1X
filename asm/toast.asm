; Pop-ups in the middle of the screen, in towns and in quests: what has just become of the flare, the quest and the party. Each stays
; some seconds, one after the other. ToastFrame notices what is new, ToastAdd takes any other. To add one: its texts and a call.

TOAST_MOST      equ 4                   ; in the queue
TOAST_X         equ 114
TOAST_H_TIMED   equ 62                  ; with the time left
TOAST_Y         equ (272 - TOAST_H_TIMED)/2     ; in the middle of the screen, across and down
TOAST_W         equ 252
TOAST_H         equ 46
TOAST_TIME      equ 2800000             ; microseconds
TOAST_SLIDE     equ 12                  ; pixels that it comes from above
TOAST_TITLE_W   equ 16
; One of them
TT_GOOD         equ 0                   ; 1: yellow with a bright sound, 0: orange with a low one
TT_TITLE        equ 4
TT_SUB          equ 48
TT_TIMED        equ 100                 ; 1: below it how long the hunt still goes on
TT_SIZE         equ 104
; Toast
TO_COUNT        equ 0
TO_START        equ 4                   ; when the first one was shown, 0 = not yet
TO_TOLD         equ 8                   ; what was so in the last frame: RP_SOS_TOLD,
TO_STATE        equ 12                  ; the network's state,
TO_GUEST        equ 16                  ; 1: we are in a hunt that ran already, and said so,
TO_PHASE        equ 20                  ; and B_PHASE
TO_WAIT         equ 24                  ; frames until the party is looked at again
TO_KNOWN        equ 28                  ; 1: ToastWas is filled
TO_LOST         equ 32                  ; per place: who lost the connection there, as in TH_MARK
TO_MAKES        equ 48                  ; 1: we have said that one is on the way back
TO_SINCE        equ 52                  ; since when we are in this hall without a quest, 0 = we are not
TO_BYTES        equ 56
TOAST_QUIET     equ 6000000             ; whoever comes into a hall hears about its quests one after the other: they are not new
HUD_LINES       equ 0x6AC               ; the game's own messages, in the middle of the screen too:
HUD_LINE        equ 0x24                ; u8 each, not 0 = on the screen
HUD_LINES_MOST  equ 20
; A hunter of the party
TH_MARK         equ 0
TH_NAME         equ 4
TH_PLACE        equ 19                  ; u8, in a hunt
TH_SIZE         equ 20
TH_MOST         equ 3

; (a0 = title, a1 = the line below, a2 = a value of the title, a3 and t0 = values of the line, t1 = TT_GOOD). Formats
ToastAdd:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      a1, 0x14(sp)
    sw      a3, 0x10(sp)
    sw      t0, 0x0C(sp)
    li      t2, Toast
    lw      v0, TO_COUNT(t2)
    sltiu   v1, v0, TOAST_MOST
    beqz    v1, @@return
    addiu   v1, v0, 1
    sw      v1, TO_COUNT(t2)
    li      v1, TT_SIZE
    mult    v0, v1
    mflo    v0
    li      s0, Toasts
    addu    s0, s0, v0
    sw      t1, TT_GOOD(s0)
    sw      zero, TT_TIMED(s0)
    move    a1, a0
    jal     Sprintf
    addiu   a0, s0, TT_TITLE
    lw      a1, 0x14(sp)
    lw      a2, 0x10(sp)
    lw      a3, 0x0C(sp)
    jal     Sprintf
    addiu   a0, s0, TT_SUB
@@return:
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The one that was just added gets the time left, if we hunt
ToastTimed:
    li      v0, LINK
    lbu     v0, LK_STATE(v0)
    li      v1, 4
    bne     v0, v1, @@return
    nop
    li      v0, Toast
    lw      v0, TO_COUNT(v0)
    beqz    v0, @@return
    li      v1, TT_SIZE
    mult    v0, v1
    mflo    v0
    li      v1, Toasts - TT_SIZE
    addu    v1, v1, v0
    li      v0, 1
    sw      v0, TT_TIMED(v1)
@@return:
    jr      ra
    nop

; (a1 = "Time limit: 50 min."): a quest begins. In a hunt that ran already the limit says nothing, and its pop-up has the time left
ToastBegins:
    li      v0, Late
    lw      v0, LT_JOINED(v0)
    beqz    v0, @@begins
    nop
    jr      ra
    nop
@@begins:
    move    a3, a1
    li      a0, FormatText
    li      a1, FormatText
    li      a2, ToastBeginsText
    j       ToastAdd
    li      t1, 1

; (a1 = "Time left: 10 min.")
ToastTime:
    move    a2, a1
    li      a0, FormatText
    li      a1, ToastTimeSub
    j       ToastAdd
    li      t1, 0

; Once a frame, everywhere: s2 = Board
ToastFrame:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s3, 0x20(sp)
    sw      s4, 0x1C(sp)
    li      s0, Toast
    ; s3 = the network's state, s1 = network
    li      s3, 0
    li      v1, PingGate
    lw      v0, PG_NETWORK(v1)
    beqz    v0, @@state
    lui     v0, hi(NETWORK_PTR)
    lw      s1, lo(NETWORK_PTR)(v0)
    lui     v1, 0x0880
    sltu    v1, s1, v1
    bnez    v1, @@state
    lui     v1, 0x0A00
    sltu    v1, s1, v1
    beqz    v1, @@state
    nop
    lbu     s3, NETWORK_STATE_(s1)
@@state:
    ; The flare
    li      v1, Report
    lw      v0, RP_SOS_TOLD(v1)
    lw      t0, TO_TOLD(s0)
    beq     v0, t0, @@quest
    sw      v0, TO_TOLD(s0)
    beqz    v0, @@out
    nop
    li      a0, ToastFired
    li      a1, ToastFiredSub
    jal     ToastAdd
    li      t1, 1
    b       @@quest
    nop
@@out:
    addiu   v0, s3, -3              ; else the quest went, which is told below
    sltiu   v0, v0, 3
    beqz    v0, @@quest
    nop
    li      a0, ToastOut
    li      a1, ToastOutSub
    jal     ToastAdd
    li      t1, 0
@@quest:
    ; The quest
    lw      s4, TO_STATE(s0)
    beq     s4, s3, @@guest
    sw      s3, TO_STATE(s0)
    li      v0, 5
    bne     s4, v0, @@posted
    nop
    sw      zero, TO_COUNT(s0)      ; back from the hunt: what was not shown there is old
    sw      zero, TO_START(s0)
@@posted:
    addiu   v0, s3, -3
    sltiu   v0, v0, 2
    beqz    v0, @@cancelled
    li      v1, 2
    bne     s4, v1, @@guest
    sw      zero, TO_KNOWN(s0)
    lbu     v0, NW_POSTED(s1)
    li      t1, 1
    beqz    v0, @@joined
    nop
    li      a0, ToastPosted
    li      a1, ToastPostedSub
    jal     ToastAdd
    nop
    b       @@guest
    nop
@@joined:
    li      a0, ToastJoined
    li      a1, ToastJoinedSub
    jal     ToastAdd
    nop
    b       @@guest
    nop
@@cancelled:
    sw      zero, TO_KNOWN(s0)
    bne     s3, v1, @@guest
    addiu   v0, s4, -3
    sltiu   v0, v0, 2
    beqz    v0, @@guest
    nop
    li      a0, ToastCancelled
    li      a1, ToastCancelledSub
    jal     ToastAdd
    li      t1, 0
@@guest:
    ; Into a running hunt
    li      v1, Late
    lw      v0, LT_JOINED(v1)
    beqz    v0, @@entered
    li      t1, 5
    lw      v0, TO_GUEST(s0)
    bnez    v0, @@way               ; said already. The game loads us a second time just after, and maybe later
    nop
    bne     s3, t1, @@entered
    li      v0, 0
    li      t1, LINK
    lbu     t2, LK_STATE(t1)
    li      t3, 4
    bne     t2, t3, @@entered
    lbu     t2, LK_OWN(t1)
    addu    t2, t2, t1
    lbu     t2, LK_PEER(t2)
    xori    t2, t2, 3
    sltiu   v0, t2, 1               ; all is loaded: the hunter stands there
@@entered:
    beqz    v0, @@way
    sw      v0, TO_GUEST(s0)
    li      a0, ToastHunt
    li      a1, ToastHuntSub
    jal     ToastAdd
    li      t1, 1
    jal     ToastTimed
    nop
@@way:
    ; Into another hall
    lw      v0, B_PHASE(s2)
    lw      t0, TO_PHASE(s0)
    sw      v0, TO_PHASE(s0)
    li      v1, 2
    bne     t0, v1, @@party
    li      v1, 3
    li      a1, ToastSearchSub
    beq     v0, v1, @@arrived
    nop
    bnez    v0, @@party
    lw      v0, B_MARK(s2)
    bgez    v0, @@party             ; it did not get there
    nop
    li      a1, ToastArrivedSub
@@arrived:
    lw      v0, B_WORLD(s2)
    sltiu   v1, v0, 5
    beqz    v1, @@party
    sll     v0, v0, 2
    li      a2, BoardWorlds
    addu    a2, a2, v0
    lw      a2, 0(a2)
    lw      a3, B_HALL(s2)
    addiu   a3, a3, 0x41
    sw      a1, 0x14(sp)
    li      a0, ToastLine
    li      a1, ToastHall
    jal     Sprintf
    nop
    li      a0, FormatText
    lw      a1, 0x14(sp)
    li      a2, ToastLine
    jal     ToastAdd
    li      t1, 1
@@party:
    jal     ToastPosts
    nop
    lw      v0, TO_WAIT(s0)
    addiu   v0, v0, -1
    bgez    v0, @@return
    sw      v0, TO_WAIT(s0)
    li      v0, 15
    sw      v0, TO_WAIT(s0)
    addiu   v0, s3, -3
    sltiu   v0, v0, 3
    beqz    v0, @@return
    nop
    jal     ToastParty
    nop
@@return:
    lw      s4, 0x1C(sp)
    lw      s3, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; Who has come to our party, and who has left? s0 = Toast, s1 = network, s3 = its state
ToastParty:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s4, 0x24(sp)
    sw      s5, 0x20(sp)
    sw      s6, 0x1C(sp)
    sw      s7, 0x18(sp)
    lui     v0, hi(SAVE_PTR)
    lw      s2, lo(SAVE_PTR)(v0)
    li      s6, ToastNow
    li      t0, TH_MOST
    move    v0, s6
@@clear:
    sw      zero, TH_MARK(v0)
    addiu   t0, t0, -1
    bnez    t0, @@clear
    addiu   v0, v0, TH_SIZE
    li      s7, 0
    li      v0, 5
    beq     s3, v0, @@inside
    nop
    ; In the hall: whose party is ours
    sw      zero, TO_LOST(s0)
    sw      zero, TO_LOST+4(s0)
    sw      zero, TO_LOST+8(s0)
    sw      zero, TO_LOST+12(s0)
    jal     LateOwn
    nop
    beqz    v0, @@return
    move    s5, v0
    lhu     v0, MEMBER_PARTY(s5)
    lhu     v1, MEMBER_PARTY+4(s5)
    or      v0, v0, v1
    beqz    v0, @@return            ; not yet
    nop
    lb      s4, MEMBER_COUNT(s1)
    addiu   a0, s1, HALL_MEMBERS
@@member:
    blez    s4, @@compare
    addiu   s4, s4, -1
    beq     a0, s5, @@next
    lhu     v0, MEMBER_PARTY(a0)
    lhu     v1, MEMBER_PARTY(s5)
    bne     v0, v1, @@next
    lhu     v0, MEMBER_PARTY+2(a0)
    lhu     v1, MEMBER_PARTY+2(s5)
    bne     v0, v1, @@next
    lhu     v0, MEMBER_PARTY+4(a0)
    lhu     v1, MEMBER_PARTY+4(s5)
    bne     v0, v1, @@next
    nop
    jal     ToastHunter
    nop
@@next:
    b       @@member
    addiu   a0, a0, MEMBER_SIZE
    ; In the quest: the places that are taken
@@inside:
    li      v0, LINK
    lbu     v0, LK_STATE(v0)
    li      v1, 4
    bne     v0, v1, @@return
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    beqz    v0, @@return
    nop
    ; Is one of us on the way back?
    li      v1, Late
    lw      v0, LT_BUSY(v1)
    li      a0, LateRecord
    lbu     v1, LM_BACK - LM_RECORD(a0)
    beqz    v1, @@nobody
    lw      v1, TO_MAKES(s0)
    beqz    v0, @@nobody
    nop
    bnez    v1, @@taken
    li      v0, 1
    sw      v0, TO_MAKES(s0)
    li      s6, RejoinHost
    sb      zero, TH_NAME(s6)
    jal     ToastHunter
    li      s4, 0
    li      s6, ToastNow
    li      s7, 0
    li      a0, ToastMakes
    li      a1, ToastMakesSub
    li      a2, RejoinHost + TH_NAME
    jal     ToastAdd
    li      t1, 1
    b       @@taken
    nop
@@nobody:
    sw      zero, TO_MAKES(s0)
@@taken:
    li      s4, 0
    move    s5, s2
    addiu   a0, s1, QUEST_MEMBERS
@@place:
    lbu     v0, SAVE_HUNTER(s5)
    beqz    v0, @@empty
    lbu     v0, SAVE_PLACE(s2)
    beq     v0, s4, @@empty
    nop
    li      v1, Late
    lw      v0, LT_BUSY(v1)         ; a newcomer counts from when it stands there, not from when we make room
    beqz    v0, @@here
    lw      v0, LT_PLACE(v1)
    bne     v0, s4, @@here
    lw      v0, LT_STEP(v1)
    sltiu   t0, v0, 9
    beqz    t0, @@here
    addiu   v0, v0, -8
    bnez    v0, @@empty
    lw      v0, LT_SHOWN(v1)
    beqz    v0, @@empty
    nop
@@here:
    jal     ToastHunter
    nop
@@empty:
    addiu   s5, s5, SAVE_HUNTER_SIZE
    addiu   a0, a0, MEMBER_SIZE
    addiu   s4, s4, 1
    sltiu   v0, s4, 4
    bnez    v0, @@place
    nop
@@compare:
    lw      v0, TO_KNOWN(s0)
    beqz    v0, @@keep              ; the first look: who is there already
    li      v0, 5
    bne     s3, v0, @@look
    nop
    jal     RejoinHolds             ; or is it us who lost the connection?
    nop
    li      v1, 1
    beq     v0, v1, @@return
    nop
    bnez    v0, @@keep
    nop
@@look:
    li      a0, ToastNow
    li      a1, ToastWas
    jal     ToastMissing
    nop
    beqz    v0, @@left
    move    a2, v0
    addiu   a3, s7, 1
    li      a1, ToastCameSub
    li      v1, Report
    lw      t0, RP_PLACES(v1)
    beqzl   t0, @@places
    li      t0, 4
@@places:
    sltu    v0, a3, t0
    bnez    v0, @@came
    nop
    li      a1, ToastFullSub
@@came:
    li      a0, ToastCame
    li      v0, 5
    bne     s3, v0, @@town
    nop
    li      a0, ToastEntered
    lw      t1, TH_MARK-TH_NAME(a2)
    addiu   t3, s0, TO_LOST
    li      t2, 4
@@lost:
    lw      v0, 0(t3)
    bne     v0, t1, @@other
    addiu   t2, t2, -1
    sw      zero, 0(t3)
    li      a0, ToastIsBack         ; not somebody new
@@other:
    bnez    t2, @@lost
    addiu   t3, t3, 4
@@town:
    jal     ToastAdd
    li      t1, 1
    jal     ToastTimed
    nop
@@left:
    li      a0, ToastWas
    li      a1, ToastNow
    jal     ToastMissing
    nop
    beqz    v0, @@keep
    sw      v0, 0x10(sp)
    li      v0, 5
    bne     s3, v0, @@leaves
    li      v0, 0
    lw      a0, 0x10(sp)
    jal     RejoinDropped
    lbu     a0, TH_PLACE-TH_NAME(a0)
@@leaves:
    lw      a2, 0x10(sp)
    li      a0, ToastDropped
    li      a1, ToastDroppedSub
    beqz    v0, @@gone
    lbu     v1, TH_PLACE-TH_NAME(a2)
    sll     v1, v1, 2
    addu    v1, v1, s0
    lw      v0, TH_MARK-TH_NAME(a2)
    b       @@says
    sw      v0, TO_LOST(v1)
@@gone:
    li      a0, ToastLeft
    li      a1, ToastLeftSub
@@says:
    jal     ToastAdd
    li      t1, 0
    jal     ToastTimed
    nop
@@keep:
    li      a0, ToastWas
    li      a1, ToastNow
    jal     CopyBytes
    li      a2, TH_MOST*TH_SIZE
    li      v0, 1
    sw      v0, TO_KNOWN(s0)
@@return:
    lw      s7, 0x18(sp)
    lw      s6, 0x1C(sp)
    lw      s5, 0x20(sp)
    lw      s4, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; Once a frame: somebody else in this hall has posted a quest. The game tells it to nobody. s0 = Toast, s1 = network, s3 = its state
ToastPosts:
    li      v0, 2
    beq     s3, v0, @@hall
    nop
    jr      ra
    sw      zero, TO_SINCE(s0)
@@hall:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s4, 0x24(sp)
    sw      s5, 0x20(sp)
    sw      s6, 0x1C(sp)
    sw      s7, 0x18(sp)
    jal     SystemTimeLow
    nop
    ori     v0, v0, 1
    lw      v1, TO_SINCE(s0)
    beqzl   v1, @@since
    sw      v0, TO_SINCE(s0)
@@since:
    lw      v1, TO_SINCE(s0)
    subu    v0, v0, v1
    li      v1, TOAST_QUIET
    sltu    v0, v0, v1
    sw      v0, 0x10(sp)            ; 1: do not tell
    li      s2, 0
    addiu   s5, s1, NW_QUEST
@@quest:
    sltiu   v0, s2, POSTED_MOST
    beqz    v0, @@done
    lb      v0, NW_QUESTS(s1)
    slt     v0, s2, v0
    beqz    v0, @@empty
    li      v1, 0
    jal     ReportMark
    move    a0, s5
    lui     v1, 1
    or      v0, v0, v1
    sw      v0, 0x14(sp)
    ; did we know it?
    li      t0, ToastPostsWas
    li      t1, POSTED_MOST
@@known:
    lw      v1, 0(t0)
    beq     v1, v0, @@keep
    addiu   t1, t1, -1
    bnez    t1, @@known
    addiu   t0, t0, 4
    lw      v1, 0x10(sp)
    bnez    v1, @@keep
    nop
    ; its name
    lb      t0, MEMBER_COUNT(s1)
    addiu   a0, s1, HALL_MEMBERS
@@member:
    blez    t0, @@keep
    lhu     v0, 0(a0)
    lhu     v1, 0(s5)
    bne     v0, v1, @@next
    lhu     v0, 2(a0)
    lhu     v1, 2(s5)
    bne     v0, v1, @@next
    lhu     v0, 4(a0)
    lhu     v1, 4(s5)
    beq     v0, v1, @@found
    nop
@@next:
    addiu   t0, t0, -1
    b       @@member
    addiu   a0, a0, MEMBER_SIZE
@@found:
    li      v0, PingOwn             ; our own, from a moment ago
    lhu     v1, 4(v0)
    lhu     t1, 4(a0)
    bne     t1, v1, @@other
    lw      v0, 0(v0)
    lw      v1, 0(a0)
    beq     v0, v1, @@keep
    nop
@@other:
    li      s6, RejoinHost
    sb      zero, TH_NAME(s6)
    li      s7, 0
    jal     ToastHunter
    li      s4, 0
    beqz    s7, @@keep
    nop
    jal     MenuQuestName
    lhu     a0, PQ_ID(s5)
    move    a3, v0
    li      a0, ToastPostsText
    li      a1, FormatText
    li      a2, RejoinHost + TH_NAME
    jal     ToastAdd
    li      t1, 1
@@keep:
    lw      v1, 0x14(sp)
@@empty:
    sll     v0, s2, 2
    li      t0, ToastPostsNow
    addu    t0, t0, v0
    sw      v1, 0(t0)
    addiu   s2, s2, 1
    b       @@quest
    addiu   s5, s5, PQ_SIZE
@@done:
    li      a0, ToastPostsWas
    li      a1, ToastPostsNow
    jal     CopyBytes
    li      a2, POSTED_MOST*4
    lw      s7, 0x18(sp)
    lw      s6, 0x1C(sp)
    lw      s5, 0x20(sp)
    lw      s4, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = a member's record), s6 = room, s7 = how many: takes the hunter into the list. Keeps a0
ToastHunter:
    sltiu   v0, s7, TH_MOST
    beqz    v0, @@none
    lhu     v0, MEMBER_NAME(a0)
    beqz    v0, @@none              ; not known yet
    nop
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     ReportMark
    nop
    lui     v1, 1                   ; 0 is an empty place
    or      v0, v0, v1
    sw      v0, TH_MARK(s6)
    addiu   t0, a0, MEMBER_NAME
    addiu   t1, s6, TH_NAME
    li      t2, 12
@@letter:
    lhu     v0, 0(t0)
    beqz    v0, @@end
    addiu   v1, v0, -0x20
    sltiu   v1, v1, 0x5F
    beqzl   v1, @@plain
    li      v0, 0x3F
@@plain:
    sb      v0, 0(t1)
    addiu   t1, t1, 1
    addiu   t2, t2, -1
    bnez    t2, @@letter
    addiu   t0, t0, 2
@@end:
    sb      zero, 0(t1)
    sb      s4, TH_PLACE(s6)
    addiu   s6, s6, TH_SIZE
    addiu   s7, s7, 1
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
@@none:
    jr      ra
    nop

; (a0, a1 = lists of hunters): v0 = the name of the first of a0 who is not in a1, or 0
ToastMissing:
    li      t0, TH_MOST
@@one:
    lw      v1, TH_MARK(a0)
    beqz    v1, @@next
    li      t1, TH_MOST
    move    t2, a1
@@other:
    lw      v0, TH_MARK(t2)
    beq     v0, v1, @@next
    addiu   t1, t1, -1
    bnez    t1, @@other
    addiu   t2, t2, TH_SIZE
    jr      ra
    addiu   v0, a0, TH_NAME
@@next:
    addiu   t0, t0, -1
    bnez    t0, @@one
    addiu   a0, a0, TH_SIZE
    jr      ra
    li      v0, 0

; (a0 = hud): the first of the queue. v0 = 1 if there is one
ToastDraw:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    move    s0, a0
    jal     RejoinDraw              ; a question or the way back is in the same place
    nop
    bnez    v0, @@return
    nop
    li      s2, Toast
    lw      v0, TO_COUNT(s2)
    beqz    v0, @@return
    lui     v1, hi(FONT_PTR)
    lw      v0, lo(FONT_PTR)(v1)
    beqz    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    li      s3, Toasts
    ; the game's own messages come first, or one would cover the other
    addiu   t0, s0, HUD_LINES
    li      t1, HUD_LINES_MOST
@@game:
    lbu     t2, 0(t0)
    bnez    t2, @@waits
    addiu   t1, t1, -1
    bnez    t1, @@game
    addiu   t0, t0, HUD_LINE
    lw      v1, TO_START(s2)
    bnez    v1, @@runs
    nop
    ori     v0, v0, 1               ; 0 means not yet
    sw      v0, TO_START(s2)
    lw      v1, TT_GOOD(s3)
    li      a2, SOUND_BACK
    bnezl   v1, @@sound
    li      a2, SOUND_ITEM
@@sound:
    jal     MenuSound
    nop
    b       @@draw
    li      t8, 0
@@waits:
    lw      v1, TO_START(s2)        ; begun already: it comes again when the message is gone, without its sound
    beqz    v1, @@return
    ori     v0, v0, 1
    sw      v0, TO_START(s2)
    b       @@return
    li      v0, 0
@@runs:
    subu    t8, v0, v1
    li      v0, TOAST_TIME
    sltu    v0, t8, v0
    bnez    v0, @@draw
    nop
    ; Its time is over: the next one moves up
    lw      v0, TO_COUNT(s2)
    addiu   v0, v0, -1
    sw      v0, TO_COUNT(s2)
    sw      zero, TO_START(s2)
    li      a0, Toasts
    li      a1, (TOAST_MOST - 1)*TT_SIZE/4
@@move:
    lw      v0, TT_SIZE(a0)
    sw      v0, 0(a0)
    addiu   a1, a1, -1
    bnez    a1, @@move
    addiu   a0, a0, 4
    b       @@return
    li      v0, 0
@@draw:
    srl     t8, t8, 13              ; it slides in within a tenth of a second
    li      v0, TOAST_SLIDE
    subu    v0, v0, t8
    bltzl   v0, @@there
    li      v0, 0
@@there:
    li      v1, TOAST_Y
    lw      t0, TT_TIMED(s3)
    beqzl   t0, @@middle
    li      v1, (272 - TOAST_H)/2
@@middle:
    subu    v1, v1, v0
    sw      v1, 0x10(sp)
    jal     BoardDrawBegin
    move    a0, s0
    li      a1, TOAST_X
    lw      a2, 0x10(sp)
    li      a3, TOAST_W
    lw      v0, TT_TIMED(s3)
    li      t0, TOAST_H
    bnezl   v0, @@high
    li      t0, TOAST_H_TIMED
@@high:
    jal     BoardBox
    nop
    ; a line under the title, brown for what has ended
    lw      v0, TT_GOOD(s3)
    li      t1, 128
    li      t2, 66
    beqz    v0, @@line
    li      t3, 28
    li      t1, 0
    li      t2, 112
    li      t3, 58
@@line:
    li      a1, TOAST_X + 20
    lw      a2, 0x10(sp)
    addiu   a2, a2, 24
    li      a3, TOAST_W - 40
    li      t0, 1
    jal     FillRect
    move    a0, s0
    li      a0, TOAST_TITLE_W
    jal     SetTextSize
    li      a1, 16
    li      t4, C_ORANGE
    lw      v0, TT_GOOD(s3)
    bnezl   v0, @@coloured
    li      t4, C_YELLOW
@@coloured:
    addiu   t0, s3, TT_TITLE
    lw      a2, 0x10(sp)
    addiu   a2, a2, 7
    jal     ToastCentred
    li      t5, TOAST_TITLE_W/2
    li      a0, 12
    jal     SetTextSize
    li      a1, 12
    addiu   t0, s3, TT_SUB
    lw      a2, 0x10(sp)
    addiu   a2, a2, 28
    li      t4, C_WHITE
    jal     ToastCentred
    li      t5, 6
    lw      v0, TT_TIMED(s3)
    beqz    v0, @@timed
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    beqz    v0, @@timed
    nop
    lw      v0, QUEST_TIMER(v0)
    bltzl   v0, @@time
    li      v0, 0
@@time:
    li      v1, 30
    divu    v0, v1
    mflo    v0
    li      v1, 60
    divu    v0, v1
    mflo    a2
    mfhi    a3
    li      a0, ToastLine
    li      a1, FormatLateTime
    jal     Sprintf
    nop
    li      t0, ToastLine
    lw      a2, 0x10(sp)
    addiu   a2, a2, 43
    li      t4, C_LIGHT
    jal     ToastCentred
    li      t5, 6
@@timed:
    jal     BoardDrawEnd
    nop
    li      v0, 1
@@return:
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (t0 = text, a2 = y, t4 = colour, t5 = pixels per letter)
ToastCentred:
    move    v0, t0
@@letter:
    lbu     v1, 0(v0)
    bnez    v1, @@letter
    addiu   v0, v0, 1
    subu    v0, v0, t0
    addiu   v0, v0, -1
    mult    v0, t5
    mflo    v0
    srl     v0, v0, 1
    li      a1, TOAST_X + TOAST_W/2
    subu    a1, a1, v0
    li      a3, FormatText
    j       BoardText
    nop

.align 4
Toast:          .fill TO_BYTES
Toasts:         .fill (TOAST_MOST + 1)*TT_SIZE
ToastNow:       .fill TH_MOST*TH_SIZE
ToastWas:       .fill TH_MOST*TH_SIZE
ToastPostsWas:  .fill POSTED_MOST*4         ; whose quests are in this hall, as in TH_MARK
ToastPostsNow:  .fill POSTED_MOST*4
ToastLine:      .fill 32
FormatLateTime: .asciiz "Time left: %d:%02d"
.align 4
ToastFired:     .asciiz "SOS Flare Fired!"
ToastFiredSub:  .asciiz "Hunters everywhere can see your call."
ToastOut:       .asciiz "SOS Flare Put Out"
ToastOutSub:    .asciiz "No more hunters are called."
ToastPosted:    .asciiz "Quest Posted!"
ToastPostedSub: .asciiz "Need a hand? START: Fire SOS Flare"
ToastJoined:    .asciiz "Quest Joined!"
ToastJoinedSub: .asciiz "Get ready, the party is waiting."
ToastCancelled: .asciiz "Quest Cancelled"
ToastCancelledSub: .asciiz "The board has more work for you."
ToastHunt:      .asciiz "You Entered the Hunt!"
ToastHuntSub:   .asciiz "Your party is on the map. Good hunting!"
ToastHall:      .asciiz "%s, Hall %c"
ToastSearchSub: .asciiz "Catching up with the party..."
ToastArrivedSub: .asciiz "Welcome, hunter!"
ToastGone:      .asciiz "Too Late!"
ToastGoneSub:   .asciiz "This quest is already over."
ToastLate:      .asciiz "Too Late!"
ToastLateSub:   .asciiz "Under 10 minutes left."
ToastNoRoom:    .asciiz "Party Full"
ToastNoRoomSub: .asciiz "All places are taken."
ToastBusy:      .asciiz "No Answer"
ToastBusySub:   .asciiz "The party is too busy. Try again."
ToastSecret:    .asciiz "Wrong Password"
ToastSecretSub: .asciiz "Ask the host for the right one."
ToastCame:      .asciiz "%s Joined!"
ToastPostsText: .asciiz "%s Posted a Quest!"
ToastBeginsText: .asciiz "The Quest Begins!"
ToastTimeSub:   .asciiz "The clock is ticking!"
ToastIsBack:    .asciiz "%s Is Back!"
ToastMakes:     .asciiz "%s Is Rejoining..."
ToastMakesSub:  .asciiz "Your party makes room."
ToastEntered:   .asciiz "%s Entered!"
ToastCameSub:   .asciiz "Your party: %d of %d hunters."
ToastFullSub:   .asciiz "The party is full. Good hunting!"
ToastLeft:      .asciiz "%s Left"
ToastLeftSub:   .asciiz "The party is one hunter smaller."
.align 4
