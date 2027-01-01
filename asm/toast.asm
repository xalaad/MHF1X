; Pop-ups in the middle of the screen, in towns and in quests: what has just become of the flare, the quest and the party. Each stays
; some seconds, one after the other. ToastFrame notices what is new, ToastAdd takes any other. To add one: its texts and a call.

TOAST_MOST      equ 4                   ; in the queue
TOAST_X         equ 90
TOAST_Y         equ 58
TOAST_W         equ 300
TOAST_H         equ 52
TOAST_TIME      equ 3200000             ; microseconds
TOAST_SLIDE     equ 12                  ; pixels that it comes from above
TOAST_TITLE_W   equ 20
; One of them
TT_GOOD         equ 0                   ; 1: yellow with a bright sound, 0: orange with a low one
TT_TITLE        equ 4
TT_SUB          equ 48
TT_SIZE         equ 100
; Toast
TO_COUNT        equ 0
TO_START        equ 4                   ; when the first one was shown, 0 = not yet
TO_TOLD         equ 8                   ; what was so in the last frame: RP_SOS_TOLD,
TO_STATE        equ 12                  ; the network's state,
TO_GUEST        equ 16                  ; LT_GUEST
TO_PHASE        equ 20                  ; and B_PHASE
TO_WAIT         equ 24                  ; frames until the party is looked at again
TO_KNOWN        equ 28                  ; 1: ToastWas is filled
TO_BYTES        equ 32
; A hunter of the party
TH_MARK         equ 0
TH_NAME         equ 4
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
    lw      v0, LT_GUEST(v1)
    lw      t0, TO_GUEST(s0)
    sw      v0, TO_GUEST(s0)
    beqz    t0, @@way
    nop
    bnez    v0, @@way
    li      v0, 5
    bne     s3, v0, @@way
    nop
    li      a0, ToastHunt
    li      a1, ToastHuntSub
    jal     ToastAdd
    li      t1, 1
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
    li      s4, 0
    move    s5, s2
    addiu   a0, s1, QUEST_MEMBERS
@@place:
    lbu     v0, SAVE_HUNTER(s5)
    beqz    v0, @@empty
    lbu     v0, SAVE_PLACE(s2)
    beq     v0, s4, @@empty
    nop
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
    nop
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
    jal     ToastAdd
    li      t1, 1
@@left:
    li      a0, ToastWas
    li      a1, ToastNow
    jal     ToastMissing
    nop
    beqz    v0, @@keep
    move    a2, v0
    li      a0, ToastLeft
    li      a1, ToastLeftSub
    jal     ToastAdd
    li      t1, 0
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
    li      s2, Toast
    lw      v0, TO_COUNT(s2)
    beqz    v0, @@return
    lui     v1, hi(FONT_PTR)
    lw      v0, lo(FONT_PTR)(v1)
    beqz    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    lw      v1, TO_START(s2)
    li      s3, Toasts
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
    subu    v1, v1, v0
    sw      v1, 0x10(sp)
    jal     BoardDrawBegin
    move    a0, s0
    li      a1, TOAST_X
    lw      a2, 0x10(sp)
    li      a3, TOAST_W
    jal     BoardBox
    li      t0, TOAST_H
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
    li      a1, TOAST_X + 24
    lw      a2, 0x10(sp)
    addiu   a2, a2, 29
    li      a3, TOAST_W - 48
    li      t0, 1
    jal     FillRect
    move    a0, s0
    li      a0, TOAST_TITLE_W
    jal     SetTextSize
    li      a1, 20
    li      t4, C_ORANGE
    lw      v0, TT_GOOD(s3)
    bnezl   v0, @@coloured
    li      t4, C_YELLOW
@@coloured:
    addiu   t0, s3, TT_TITLE
    lw      a2, 0x10(sp)
    addiu   a2, a2, 8
    jal     ToastCentred
    li      t5, TOAST_TITLE_W/2
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    addiu   t0, s3, TT_SUB
    lw      a2, 0x10(sp)
    addiu   a2, a2, 33
    li      t4, C_WHITE
    jal     ToastCentred
    li      t5, 7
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
ToastLine:      .fill 32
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
ToastHunt:      .asciiz "You Joined the Hunt!"
ToastHuntSub:   .asciiz "Follow the paint and stay alive!"
ToastHall:      .asciiz "%s, Hall %c"
ToastSearchSub: .asciiz "Catching up with the party..."
ToastArrivedSub: .asciiz "Welcome, hunter!"
ToastGone:      .asciiz "Too Late!"
ToastGoneSub:   .asciiz "This quest is already over."
ToastBusy:      .asciiz "No Answer"
ToastBusySub:   .asciiz "The party is too busy. Try again."
ToastSecret:    .asciiz "Wrong Password"
ToastSecretSub: .asciiz "Ask the host for the right one."
ToastCame:      .asciiz "%s Joined!"
ToastCameSub:   .asciiz "Your party: %d of %d hunters."
ToastFullSub:   .asciiz "The party is full. Good hunting!"
ToastLeft:      .asciiz "%s Left"
ToastLeftSub:   .asciiz "The party is one hunter smaller."
.align 4
