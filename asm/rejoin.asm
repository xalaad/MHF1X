; Who loses the connection in a hunt goes on alone in a copy of it, and the game says only that the others have left. So a hunter who
; is suddenly alone asks whether its party still hunts. If somebody answers it is asked whether it wants to go back; the START menu
; has that too, in place of the SOS flare. It goes back from where it stands: the party makes room at its old place, as for anybody
; who enters a hunt that runs (late.asm), and the copy takes in the others with the same steps. Only if its place is taken, or a
; monster is dead here that may live there, it gives the copy up and takes the way of the board from the hall.
; Older versions do not know the question and stay silent: then it is as before.

GiveUpQuest     equ 0x08859CE4          ; (quest): what Yes does at Abandon Quest

REJOIN_HOLD     equ 2500000             ; so long "has left" waits for an answer
REJOIN_ASK      equ 500000
REJOIN_OLD      equ 8000000             ; no answer for so long: the hunt is over
REJOIN_WAY      equ 180000000           ; the end of the quest and the question about saving are on the way
REJOIN_DEAF     equ 20                  ; frames
REJOIN_X        equ 105
REJOIN_Y        equ 77                  ; the middle of the screen, as for the pop-ups
REJOIN_W        equ 270
REJOIN_H        equ 118
REJOIN_ANSWER   equ 70                  ; how wide Yes and No are
OpenQuestMenu   equ 0x0882551C          ; (hud)
CloseQuestMenu  equ 0x088257A0
REJOIN_LONGEST  equ 45000000            ; so long it asks, and so long the connections may take
REJOIN_SAYS     equ 1500000             ; "I load" and "I am back", again and again until the party tells how the hunt stands
REJOIN_LOADS    equ 400000              ; between the two
UNIT_LED_BY     equ 0x749               ; u8: the place that moves the monster
SayLoads        equ 0x0888B164          ; (0): to all. Only who plays says it,
SayBack         equ 0x0888B210          ; and this only who loads
REJOIN_SILENT   equ 0x4100              ; 8.0 seconds, its upper half: who leaves was heard until then

; v0 = 1 if everybody else of this hunt is gone. Changes t0 to t5
RejoinAlone:
    li      t0, LINK
    lbu     v0, LK_STATE(t0)
    li      v1, 4
    bne     v0, v1, @@return
    li      v0, 0
    lbu     t1, LK_COUNT(t0)
    lbu     t2, LK_OWN(t0)
    li      t3, 0
    li      t5, 6
@@place:
    sltu    v1, t3, t1
    beqz    v1, @@return
    addu    t4, t0, t3
    beq     t3, t2, @@next
    lbu     t4, LK_PEER(t4)
    beqz    t4, @@next
    nop
    bne     t4, t5, @@company
    nop
    li      v0, 1
@@next:
    b       @@place
    addiu   t3, t3, 1
@@company:
    li      v0, 0
@@return:
    jr      ra
    nop

; For toast.asm: v0 = 1: do not say yet that somebody has left, 2: do not say it at all
RejoinHolds:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, Rejoin
    lw      v1, RJ_BACK(t0)
    bnez    v1, @@return            ; we go back to them: nobody came or left
    li      v0, 2
    jal     RejoinAlone
    nop
    beqz    v0, @@return
    nop
    li      t0, Rejoin
    lw      v1, RJ_FOUND(t0)
    bnez    v1, @@return
    li      v0, 2
    lw      v1, RJ_ALONE(t0)
    beqz    v1, @@return
    li      v0, 1
    jal     SystemTimeLow
    nop
    li      t0, Rejoin
    lw      v1, RJ_ALONE(t0)
    subu    v0, v0, v1
    li      v1, REJOIN_HOLD
    sltu    v0, v0, v1
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; For toast.asm: (a0 = place): v0 = 1 if whoever was there fell silent before, so it did not leave by itself
RejoinDropped:
    li      t0, LINK
    sll     t1, a0, 2
    addu    t1, t1, t0
    lwc1    f0, LK_NOW(t0)
    lwc1    f1, LK_HEARD(t1)
    sub.s   f0, f0, f1
    lui     v0, REJOIN_SILENT
    mtc1    v0, f1
    nop
    c.lt.s  f0, f1
    nop
    bc1t    @@return
    li      v0, 0
    li      v0, 1
@@return:
    jr      ra
    nop

; Once a frame in a hunt: s1 = network, s2 = save. v0 = 1: this copy is not the party's hunt, nobody is let into it
RejoinFrame:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    li      s3, Rejoin
    lw      v0, RJ_LOST(s3)
    beqz    v0, @@asked
    nop
    jal     RejoinAnswer
    nop
    sw      zero, RJ_LOST(s3)
@@asked:
    lw      v0, RJ_BACK(s3)
    beqz    v0, @@stays
    nop
    jal     RejoinWay
    nop
    b       @@return
    li      v0, 1
@@stays:
    jal     RejoinAlone
    nop
    beqz    v0, @@together
    lw      v0, RJ_GO(s3)
    bnez    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    ori     v0, v0, 1
    sw      v0, 0x10(sp)
    lw      v1, RJ_ALONE(s3)
    bnez    v1, @@since
    nop
    sw      v0, RJ_ALONE(s3)
    jal     RejoinDead
    nop
    sw      v0, RJ_DEAD(s3)
    jal     LateOweNone             ; whoever still waits for the goals must not get them from this copy, later
    nop
    lw      v0, 0x10(sp)
@@since:
    lw      v1, RJ_NEWS(s3)
    beqz    v1, @@old
    sw      zero, RJ_NEWS(s3)
    sw      v0, RJ_FOUND(s3)
@@old:
    lw      v1, RJ_FOUND(s3)
    beqz    v1, @@ask
    subu    v1, v0, v1
    li      t0, REJOIN_OLD
    sltu    v1, t0, v1
    bnezl   v1, @@ask
    sw      zero, RJ_FOUND(s3)
    lw      v1, RJ_TOLD(s3)
    bnez    v1, @@ask
    li      v1, 1
    sw      v1, RJ_TOLD(s3)
    sw      v1, RJ_QUESTION(s3)
    jal     RejoinName
    nop
@@ask:
    jal     RejoinQuestion
    nop
    lw      v0, 0x10(sp)
    lw      v1, RJ_ASKED(s3)
    subu    v1, v0, v1
    li      t0, REJOIN_ASK
    sltu    v1, v1, t0
    bnez    v1, @@found
    nop
    sw      v0, RJ_ASKED(s3)
    jal     LateOwn                 ; whose quest it is
    nop
    beqz    v0, @@found
    addiu   a1, v0, MEMBER_PARTY
    addiu   a0, s3, RJ_PARTY
    jal     CopyBytes
    li      a2, 6
    li      t0, LateOut
    li      v0, LATE_MARK
    sw      v0, 0(t0)
    li      v0, LATE_ALONE
    sw      v0, LM_KIND(t0)
    lw      v0, RJ_PARTY(s3)
    sw      v0, 8(t0)
    lhu     v0, RJ_PARTY+4(s3)
    sh      v0, 12(t0)
    lbu     v0, SAVE_PLACE(s2)
    sh      v0, 14(t0)
    li      a1, PingAll
    jal     LateSend
    li      a2, LATE_READY_SIZE
@@found:
    lw      v0, RJ_FOUND(s3)
    b       @@return
    sltu    v0, zero, v0
@@together:
    sw      zero, RJ_ALONE(s3)
    sw      zero, RJ_FOUND(s3)
    sw      zero, RJ_TOLD(s3)
    sw      zero, RJ_NEWS(s3)
    sw      zero, RJ_QUESTION(s3)
    li      v0, 0
@@return:
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Somebody who is alone asks for its party. We answer if that is ours, and we are the ones to come back to: who has company, or of
; two who are both alone the one at the first place
RejoinAnswer:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     LateOwn
    nop
    beqz    v0, @@return
    addiu   t1, v0, MEMBER_PARTY
    lhu     t2, 0(t1)
    lhu     t3, RJ_WHOSE(s3)
    bne     t2, t3, @@return
    lhu     t2, 2(t1)
    lhu     t3, RJ_WHOSE+2(s3)
    bne     t2, t3, @@return
    lhu     t2, 4(t1)
    lhu     t3, RJ_WHOSE+4(s3)
    bne     t2, t3, @@return
    nop
    li      t0, LINK
    lbu     v0, LK_STATE(t0)
    li      v1, 4
    bne     v0, v1, @@return
    lbu     t1, LK_COUNT(t0)
    li      t2, 0                   ; the hunters here, with ourselves
    li      t3, 0
@@place:
    addu    t4, t0, t3
    lbu     t4, LK_PEER(t4)
    addiu   t4, t4, -3
    sltiu   t4, t4, 1
    addu    t2, t2, t4
    addiu   t3, t3, 1
    sltu    v0, t3, t1
    bnez    v0, @@place
    nop
    sltiu   v0, t2, 2
    beqz    v0, @@answer
    lbu     v0, SAVE_PLACE(s2)
    lhu     v1, RJ_WHOSE+6(s3)
    sltu    v0, v0, v1
    beqz    v0, @@return
    nop
@@answer:
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    beqz    v0, @@return
    nop
    lw      v0, QUEST_TIMER(v0)
    li      t0, LateOut
    sw      v0, 8(t0)
    sw      zero, 12(t0)
    sb      t2, 12(t0)
    li      v1, Report
    lw      v0, RP_PLACES(v1)
    sb      v0, 13(t0)
    li      v0, LATE_MARK
    sw      v0, 0(t0)
    li      v0, LATE_STILL
    sw      v0, LM_KIND(t0)
    addiu   a1, s3, RJ_WHO
    jal     LateSend
    li      a2, LATE_READY_SIZE
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In the thread of the ping: a1 = PingIn, t1 = its kind, LATE_ALONE or LATE_STILL
RejoinTake:
    li      t9, Rejoin
    li      v1, LATE_STILL
    beq     t1, v1, @@still
    lw      v0, RJ_LOST(t9)
    bnez    v0, @@return
    nop
    li      t0, PingFrom
    lw      v0, 0(t0)
    sw      v0, RJ_WHO(t9)
    lw      v0, 4(t0)
    sw      v0, RJ_WHO+4(t9)
    lw      v0, 8(a1)
    sw      v0, RJ_WHOSE(t9)
    lw      v0, 12(a1)
    sw      v0, RJ_WHOSE+4(t9)
    li      v0, 1
    jr      ra
    sw      v0, RJ_LOST(t9)
@@still:
    lw      v0, RJ_ALONE(t9)
    beqz    v0, @@return
    lw      v0, 8(a1)
    sw      v0, RJ_LEFT(t9)
    lw      v0, 12(a1)
    sw      v0, RJ_HUNTERS(t9)
    li      v0, 1
    sw      v0, RJ_NEWS(t9)
@@return:
    jr      ra
    nop

; Whose hunt it is: its poster is in the hall's list. s1 = network, s3 = Rejoin
RejoinName:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s6, 0x18(sp)
    sw      s7, 0x14(sp)
    sw      s4, 0x10(sp)
    li      s6, RejoinHost
    sb      zero, TH_NAME(s6)
    li      s7, 0
    lb      t0, MEMBER_COUNT(s1)
    addiu   a0, s1, HALL_MEMBERS
@@member:
    blez    t0, @@return
    lhu     v0, 0(a0)
    lhu     v1, RJ_PARTY(s3)
    bne     v0, v1, @@next
    lhu     v0, 2(a0)
    lhu     v1, RJ_PARTY+2(s3)
    bne     v0, v1, @@next
    lhu     v0, 4(a0)
    lhu     v1, RJ_PARTY+4(s3)
    bne     v0, v1, @@next
    nop
    li      v1, PingOwn             ; our own: then it is "your hunt"
    lhu     v1, 4(v1)
    lhu     v0, 4(a0)
    bne     v0, v1, @@other
    nop
    li      v1, PingOwn
    lw      v1, 0(v1)
    lhu     v0, 2(a0)
    sll     v0, v0, 16
    lhu     t1, 0(a0)
    or      v0, v0, t1
    beq     v0, v1, @@return
    nop
@@other:
    jal     ToastHunter
    nop
    b       @@return
    nop
@@next:
    addiu   t0, t0, -1
    b       @@member
    addiu   a0, a0, MEMBER_SIZE
@@return:
    lw      s4, 0x10(sp)
    lw      s7, 0x14(sp)
    lw      s6, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Would you like to go back? It stands in the game's quest menu, with that one's list not shown: so the hunter stands still, and the
; buttons do nothing else. s3 = Rejoin
RejoinQuestion:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lui     v0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(v0)
    beqz    a0, @@return
    lw      v0, RJ_QUESTION(s3)
    beqz    v0, @@return
    li      v1, 1
    bne     v0, v1, @@open
    lw      v0, RJ_FOUND(s3)
    beqz    v0, @@return
    lbu     v0, HUD_MENU(a0)        ; the hunter has the menu open: when it is closed
    bnez    v0, @@return
    lw      v0, 0x230(a0)
    beqz    v0, @@return
    nop
    lbu     v0, 0x532(v0)           ; as the game asks before START opens it
    bnez    v0, @@return
    nop
    jal     OpenQuestMenu
    sw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    li      v0, REJOIN_DEPTH
    sb      v0, HUD_MENU_DEPTH(a0)
    li      v0, 2
    sw      v0, RJ_QUESTION(s3)
    sw      zero, RJ_NO(s3)
    li      v0, REJOIN_DEAF
    sw      v0, RJ_DEAF(s3)
    jal     MenuSound
    li      a2, SOUND_BACK
    b       @@return
    nop
@@open:
    lbu     v0, HUD_MENU(a0)        ; the quest ends, or the game has closed it
    bne     v0, v1, @@gone
    lbu     v0, HUD_MENU_DEPTH(a0)
    li      v1, REJOIN_DEPTH
    bne     v0, v1, @@gone
    lw      v0, RJ_FOUND(s3)
    beqz    v0, @@over
    lw      v0, RJ_DEAF(s3)         ; a button that was meant for the hunt is no answer
    addiu   v0, v0, -1
    bgez    v0, @@return
    sw      v0, RJ_DEAF(s3)
    lui     t0, hi(PRESSED)
    lhu     t0, lo(PRESSED)(t0)
    andi    v0, t0, BUTTON_SIDES
    beqz    v0, @@chosen
    lw      v0, RJ_NO(s3)
    xori    v0, v0, 1
    sw      v0, RJ_NO(s3)
    jal     MenuSound
    li      a2, SOUND_CURSOR
    b       @@return
    nop
@@chosen:
    andi    v0, t0, BUTTON_CIRCLE
    bnez    v0, @@no
    andi    v0, t0, BUTTON_X
    beqz    v0, @@return
    lw      v0, RJ_NO(s3)
    bnez    v0, @@no
    nop
    jal     CloseQuestMenu
    sw      zero, RJ_QUESTION(s3)
    jal     MenuSound
    li      a2, SOUND_OK
    jal     RejoinGo
    nop
    b       @@return
    nop
@@over:                                 ; the party does not answer any more
    jal     CloseQuestMenu
    sw      zero, RJ_QUESTION(s3)
    li      a0, ToastGone
    li      a1, ToastGoneSub
    jal     ToastAdd
    li      t1, 0
    b       @@return
    nop
@@no:
    jal     CloseQuestMenu
    sw      zero, RJ_QUESTION(s3)
    jal     MenuSound
    li      a2, SOUND_BACK
    li      a0, ToastStay
    li      a1, ToastStaySub
    jal     ToastAdd
    li      t1, 0
    b       @@return
    nop
@@gone:
    sw      zero, RJ_QUESTION(s3)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = hud): v0 = 1 if the question is there, and it is drawn
RejoinDraw:
    li      v1, Rejoin
    lw      v0, RJ_BACK(v1)
    bnez    v0, RejoinSteps
    nop
    lw      v0, RJ_QUESTION(v1)
    li      v1, 2
    bne     v0, v1, @@none
    lbu     v0, HUD_MENU(a0)
    beqz    v0, @@none
    lui     v0, hi(FONT_PTR)
    lw      v0, lo(FONT_PTR)(v0)
    bnez    v0, @@draw
    nop
@@none:
    jr      ra
    li      v0, 0
@@draw:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s3, 0x20(sp)
    li      s3, Rejoin
    jal     BoardDrawBegin
    nop
    li      a1, REJOIN_X
    li      a2, REJOIN_Y
    li      a3, REJOIN_W
    jal     BoardBox
    li      t0, REJOIN_H
    li      a1, REJOIN_X + 20
    li      a2, REJOIN_Y + 27
    li      a3, REJOIN_W - 40
    li      t0, 1
    li      t1, 128
    li      t2, 66
    li      t3, 28
    jal     FillRect
    move    a0, s0
    ; the answer at the cursor
    lw      v0, RJ_NO(s3)
    li      a1, 240 - REJOIN_ANSWER - 6
    bnezl   v0, @@answer
    li      a1, 240 + 6
@@answer:
    li      a2, REJOIN_Y + 91
    li      a3, REJOIN_ANSWER
    li      t0, 18
    li      t1, 0
    li      t2, 112
    li      t3, 58
    jal     FillRect
    move    a0, s0
    li      a0, 16
    jal     SetTextSize
    li      a1, 16
    li      t0, ToastCut
    li      a2, REJOIN_Y + 8
    li      t4, C_ORANGE
    jal     ToastCentred
    li      t5, 8
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      t0, TextRejoinAsk
    li      a2, REJOIN_Y + 34
    li      t4, C_WHITE
    jal     ToastCentred
    li      t5, 7
    li      a0, RejoinLine
    li      a1, FormatRejoinOf
    li      a2, RejoinHost + TH_NAME
    lbu     v0, 0(a2)
    bnez    v0, @@named
    nop
    li      a1, TextRejoinOwn
@@named:
    jal     Sprintf
    nop
    li      t0, RejoinLine
    li      a2, REJOIN_Y + 51
    li      t4, C_YELLOW
    jal     ToastCentred
    li      t5, 7
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      t0, TextYes
    li      a2, REJOIN_Y + 93
    li      a1, 240 - 6 - REJOIN_ANSWER/2 - 10
    li      a3, FormatText
    lw      v0, RJ_NO(s3)
    li      t4, C_YELLOW
    bnezl   v0, @@yes
    li      t4, C_WHITE
@@yes:
    jal     BoardText
    nop
    li      t0, TextNo
    li      a2, REJOIN_Y + 93
    li      a1, 240 + 6 + REJOIN_ANSWER/2 - 7
    li      a3, FormatText
    lw      v0, RJ_NO(s3)
    li      t4, C_WHITE
    bnezl   v0, @@no
    li      t4, C_YELLOW
@@no:
    jal     BoardText
    nop
    li      a0, 12
    jal     SetTextSize
    li      a1, 12
    ; who hunts, and for how long
    lw      v0, RJ_LEFT(s3)
    li      v1, 30
    divu    v0, v1
    mflo    v0
    li      v1, 60
    divu    v0, v1
    mflo    a3
    mfhi    t0
    li      a0, RejoinLine
    li      a1, FormatRejoin
    lbu     a2, RJ_HUNTERS(s3)
    li      v0, 1
    bne     a2, v0, @@hunters
    nop
    li      a1, FormatRejoinOne
@@hunters:
    jal     Sprintf
    nop
    li      t0, RejoinLine
    li      a2, REJOIN_Y + 71
    li      t4, C_LIGHT
    jal     ToastCentred
    li      t5, 6
    jal     BoardDrawEnd
    nop
    lw      s3, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    addiu   sp, sp, 0x30
    jr      ra
    li      v0, 1

; (a0 = hud): how far the way back is. It stays until its end. v0 = 1
RejoinSteps:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s3, 0x30(sp)
    sw      s4, 0x2C(sp)
    sw      s6, 0x28(sp)
    sw      s7, 0x24(sp)
    li      s3, Rejoin
    jal     BoardDrawBegin
    nop
    lw      v0, RJ_BACK(s3)
    li      v1, 2
    beq     v0, v1, @@hunters
    li      v1, 3
    beq     v0, v1, @@nearly
    li      s4, 95
    jal     SystemTimeLow
    nop
    lw      v1, RJ_SINCE(s3)
    subu    s4, v0, v1
    srl     s4, s4, 17              ; about four seconds
    sltiu   v0, s4, 30
    beqzl   v0, @@asks
    li      s4, 30
@@asks:
    li      a0, RejoinLine
    li      a1, TextAsks
    jal     Sprintf
    nop
    b       @@box
    nop
@@nearly:
    li      a0, RejoinLine
    li      a1, TextNearly
    jal     Sprintf
    nop
    b       @@box
    nop
@@hunters:
    li      s6, RejoinHost
    sb      zero, TH_NAME(s6)
    li      s7, 0
    li      a0, LateRecord
    jal     ToastHunter
    nop
    ; of how many, and the how manieth
    lw      v0, RJ_ALL(s3)
    lw      v1, RJ_TODO(s3)
    li      t0, 0
    li      t1, 1
    li      t3, 4
@@count:
    andi    t2, v0, 1
    addu    t0, t0, t2
    andi    t4, v1, 1
    subu    t2, t2, t4
    addu    t1, t1, t2
    srl     v0, v0, 1
    addiu   t3, t3, -1
    bnez    t3, @@count
    srl     v1, v1, 1
    sltu    v0, t0, t1              ; the last one is just done
    bnezl   v0, @@counted
    move    t1, t0
@@counted:
    li      t2, Late
    lw      t2, LT_STEP(t2)
    addiu   v0, t1, -1
    sll     v1, v0, 2
    sll     v0, v0, 1
    addu    v0, v0, v1
    addu    v0, v0, t2
    li      v1, 10
    mult    v0, v1
    mflo    v0
    beqz    t0, @@known
    li      s4, 30
    divu    v0, t0
    mflo    v0
    addu    s4, s4, v0
@@known:
    li      a0, RejoinLine
    li      a1, FormatLoads
    sltiu   v0, t2, 5
    bnez    v0, @@loads
    nop
    li      a1, FormatConnects
@@loads:
    li      a2, RejoinHost + TH_NAME
    jal     Sprintf
    move    a3, t1
@@box:
    ; the bar goes there evenly
    sll     s4, s4, 3
    lw      v0, RJ_SHOWN(s3)
    sltu    v1, v0, s4
    beqz    v1, @@shown
    addiu   v0, v0, 4
    sw      v0, RJ_SHOWN(s3)
@@shown:
    li      a1, TOAST_X
    li      a2, TOAST_Y
    li      a3, TOAST_W
    jal     BoardBox
    li      t0, TOAST_H_TIMED
    li      a1, TOAST_X + 20
    li      a2, TOAST_Y + 24
    li      a3, TOAST_W - 40
    li      t0, 3
    li      t1, 60
    li      t2, 50
    li      t3, 40
    jal     FillRect
    move    a0, s0
    lw      v0, RJ_SHOWN(s3)
    li      v1, TOAST_W - 40
    mult    v0, v1
    mflo    a3
    li      v1, 800
    divu    a3, v1
    mflo    a3
    beqz    a3, @@text
    li      a1, TOAST_X + 20
    li      a2, TOAST_Y + 24
    li      t0, 3
    li      t1, 40
    li      t2, 190
    li      t3, 90
    jal     FillRect
    move    a0, s0
@@text:
    li      a0, 16
    jal     SetTextSize
    li      a1, 16
    li      t0, TextRejoining
    li      a2, TOAST_Y + 7
    li      t4, C_YELLOW
    jal     ToastCentred
    li      t5, 8
    li      a0, 12
    jal     SetTextSize
    li      a1, 12
    li      t0, RejoinLine
    li      a2, TOAST_Y + 29
    li      t4, C_WHITE
    jal     ToastCentred
    li      t5, 6
    li      t0, TextPlayOn
    li      a2, TOAST_Y + 43
    li      t4, C_LIGHT
    jal     ToastCentred
    li      t5, 6
    jal     BoardDrawEnd
    nop
    lw      s7, 0x24(sp)
    lw      s6, 0x28(sp)
    lw      s4, 0x2C(sp)
    lw      s3, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    addiu   sp, sp, 0x40
    jr      ra
    li      v0, 1

; v0 = how many of the quest's large monsters are dead
RejoinDead:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lui     a0, hi(QUEST_PTR)
    lw      a0, lo(QUEST_PTR)(a0)
    beqz    a0, @@none
    nop
    lw      a1, QUEST_LISTS(a0)
    beqz    a1, @@none
    nop
    jal     QuestList
    li      a2, 1
    beqz    v0, @@none
    move    t0, v0
    li      t1, LATE_ROSTER
    li      v0, 0
@@monster:
    lh      v1, 0(t0)
    bltz    v1, @@return
    lhu     v1, ROSTER_FLAGS(t0)
    andi    v1, v1, 5
    sltu    v1, zero, v1
    addu    v0, v0, v1
    addiu   t1, t1, -1
    bnez    t1, @@monster
    addiu   t0, t0, ROSTER_SIZE
    b       @@return
    nop
@@none:
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Yes, or the row in the menu
RejoinGo:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, BoardSecret
    li      a1, 0
    jal     ClearBytes
    li      a2, SECRET_SIZE
    li      v1, Report
    lw      v0, RP_SECRET(v1)
    beqz    v0, @@open
    nop
    li      a0, BoardSecret
    li      a1, RpSecret
    jal     CopyBytes
    li      a2, SECRET_SIZE
@@open:
    jal     RejoinDead
    nop
    li      t0, Rejoin
    lw      v1, RJ_DEAD(t0)
    bne     v0, v1, @@hall
    nop
    li      a0, LateParty
    addiu   a1, t0, RJ_PARTY
    jal     CopyBytes
    li      a2, 6
    jal     SystemTimeLow
    nop
    li      t0, Rejoin
    sw      v0, RJ_SINCE(t0)
    sw      zero, RJ_FOUND(t0)
    li      v0, 1
    sw      v0, RJ_BACK(t0)
    li      t1, Late
    sw      zero, LT_WELCOME(t1)
    sw      zero, LT_REFUSED(t1)
    sw      zero, LT_NO(t1)
    sw      v0, LT_WANT(t1)
    li      t0, Rejoin
    sw      zero, RJ_SHOWN(t0)
    b       @@return
    nop
@@hall:
    jal     RejoinHall
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The long way: this copy of the quest is given up, and the board is told where to go from the hall
RejoinHall:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SystemTimeLow
    nop
    li      t0, Rejoin
    sw      v0, RJ_SINCE(t0)
    li      v0, 1
    sw      v0, RJ_GO(t0)
    sw      zero, RJ_BACK(t0)
    li      t0, Late
    sw      zero, LT_WANT(t0)
    sw      zero, LT_WELCOME(t0)
    lui     a0, hi(QUEST_PTR)
    jal     GiveUpQuest
    lw      a0, lo(QUEST_PTR)(a0)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The hunt ended on the way back
RejoinOver:
    li      v1, Rejoin
    lw      v0, RJ_BACK(v1)
    beqz    v0, @@return
    nop
    li      v0, Late
    sw      zero, RJ_BACK(v1)
    sw      zero, LT_WANT(v0)
    sw      zero, LT_WELCOME(v0)
    sw      zero, LT_GUEST(v0)
@@return:
    jr      ra
    nop

; Once a frame on the way back, in the hunt. s0 = Late, s1 = network, s2 = save, s3 = Rejoin
RejoinWay:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    jal     SystemTimeLow
    nop
    sw      v0, 0x10(sp)
    lw      v1, RJ_SINCE(s3)
    subu    v0, v0, v1
    li      v1, REJOIN_LONGEST
    sltu    v0, v1, v0
    bnez    v0, @@fails
    lw      v0, RJ_BACK(s3)
    li      v1, 2
    beq     v0, v1, @@connects
    li      v1, 3
    beq     v0, v1, @@says
    nop
    ; 1: may we come back?
    lw      v0, LT_REFUSED(s0)
    bnez    v0, @@fails
    lw      v0, LT_NO(s0)
    li      v1, NO_FULL
    beq     v0, v1, @@hall          ; our place is taken. There may be another one
    nop
    bnez    v0, @@fails
    lw      v0, LT_WELCOME(s0)
    bnez    v0, @@welcome
    nop
    jal     LateDue
    nop
    beqz    v0, @@return
    lbu     a0, SAVE_PLACE(s2)
    jal     LateAsk
    addiu   a0, a0, 1
    b       @@return
    nop
@@hall:
    jal     RejoinHall
    nop
    b       @@return
    nop
@@welcome:
    li      s4, LateAnswer
    lbu     v0, LM_SESSION(s4)
    lbu     v1, SAVE_PLACE(s2)
    bne     v0, v1, @@hall
    lhu     v0, LM_QUEST(s4)
    lhu     v1, SAVE_QUEST(s2)
    bne     v0, v1, @@hall
    addiu   a0, s1, SESSION
    addiu   a1, s4, LM_SESSION
    jal     CopyBytes
    li      a2, SESSION_SIZE
    lbu     v0, LM_LEADER(s4)
    sb      v0, SAVE_LEADER(s2)
    lbu     v0, LM_THERE(s4)
    srl     v1, v0, 4
    li      t0, Report
    sw      v1, RP_PLACES(t0)
    andi    v0, v0, 15
    lbu     t0, SAVE_PLACE(s2)
    li      v1, 1
    sllv    v1, v1, t0
    nor     v1, v1, zero
    and     v0, v0, v1
    sw      v0, RJ_TODO(s3)
    sw      v0, RJ_ALL(s3)
    sw      zero, RJ_STARTED(s3)
    li      v0, 2
    sw      v0, RJ_BACK(s3)
    lw      v0, 0x10(sp)
    sw      v0, RJ_SINCE(s3)
    sw      zero, LT_WANT(s0)
    sw      zero, LT_WELCOME(s0)
    sw      zero, LT_STATE(s0)
    sw      zero, LT_TIMED(s0)
    sw      zero, LT_STEP(s0)
    sw      zero, LT_BUSY(s0)
    li      v0, 1                   ; nobody asks us now, and we listen for how the hunt stands
    b       @@return
    sw      v0, LT_GUEST(s0)

    ; 2: one after the other is taken in, as if it came to us
@@connects:
    lw      v0, RJ_TODO(s3)
    beqz    v0, @@connected
    li      s4, 0
@@lowest:
    andi    v1, v0, 1
    bnez    v1, @@place
    srl     v0, v0, 1
    b       @@lowest
    addiu   s4, s4, 1
@@place:
    lw      v0, LT_STEP(s0)
    bnez    v0, @@goes
    lw      v0, RJ_STARTED(s3)
    bnez    v0, @@fails             ; it was given up
    li      v0, MEMBER_SIZE
    mult    s4, v0
    mflo    a1
    addu    a1, a1, s1
    addiu   a1, a1, QUEST_MEMBERS
    li      a0, LateRecord
    jal     CopyBytes
    li      a2, MEMBER_SIZE
    li      a0, LateRecord + MEMBER_SIZE
    li      a1, LateParty
    jal     CopyBytes
    li      a2, 6
    li      v0, LateRecord
    sb      s4, LM_PLACE - LM_RECORD(v0)
    sb      zero, LM_BACK - LM_RECORD(v0)
    sw      s4, LT_PLACE(s0)
    li      v0, 1
    sw      v0, LT_ASKED(s0)
    sw      v0, LT_ADDED(s0)
@@goes:
    sw      zero, LT_LEADS(s0)
    sw      s4, 0x0C(sp)
    jal     LateHost
    nop
    lw      s3, 0x18(sp)
    lw      s4, 0x0C(sp)
    lw      v0, LT_STEP(s0)
    beqz    v0, @@return            ; the game has not cleared the place yet, or we load another area
    lw      v1, RJ_STARTED(s3)
    bnez    v1, @@started
    li      v1, 1
    sw      v1, RJ_STARTED(s3)
    lw      v0, RJ_TODO(s3)
    lw      v1, RJ_ALL(s3)
    bne     v0, v1, @@started
    nop
    jal     RejoinHands
    move    a0, s4
@@started:
    lw      v0, LT_STEP(s0)
    sltiu   v0, v0, 7
    bnez    v0, @@return
    li      v1, 1
    sllv    v1, v1, s4              ; connected: the next one
    lw      v0, RJ_TODO(s3)
    xor     v0, v0, v1
    sw      v0, RJ_TODO(s3)
    sw      zero, RJ_STARTED(s3)
    sw      zero, LT_STEP(s0)
    sw      zero, LT_BUSY(s0)
    sw      zero, LT_ASKED(s0)
    b       @@return
    sw      zero, LT_ADDED(s0)
@@connected:
    li      v0, 3
    sw      v0, RJ_BACK(s3)
    sw      zero, RJ_SAID(s3)
    lw      v0, 0x10(sp)
    li      v1, REJOIN_SAYS
    subu    v0, v0, v1
    b       @@return
    sw      v0, RJ_AT(s3)

    ; 3: they wait for "I load" and "I am back". Then they tell where everybody is, and how the hunt stands
@@says:
    lw      v0, LT_STATE(s0)
    beqz    v0, @@still
    lw      v0, RJ_SAID(s3)
    beqz    v0, @@done
    nop
@@still:
    lw      v0, 0x10(sp)
    lw      v1, RJ_AT(s3)
    subu    v0, v0, v1
    lw      v1, RJ_SAID(s3)
    bnez    v1, @@back
    nop
    li      v1, REJOIN_SAYS
    sltu    v0, v0, v1
    bnez    v0, @@return
    nop
    li      t0, LINK
    lbu     v0, SAVE_PLACE(s2)
    addu    v0, v0, t0
    lbu     v0, LK_PEER(v0)
    li      v1, 3
    bne     v0, v1, @@return        ; we really load another area: the game says it itself
    lw      v0, 0x10(sp)
    sw      v0, RJ_AT(s3)
    li      v0, 1
    sw      v0, RJ_SAID(s3)
    jal     SayLoads
    li      a0, 0
    b       @@return
    nop
@@back:
    li      v1, REJOIN_LOADS
    sltu    v0, v0, v1
    bnez    v0, @@return
    nop
    sw      zero, RJ_SAID(s3)
    jal     SayBack
    nop
    lui     v0, hi(UNITS_PTR)
    lw      v0, lo(UNITS_PTR)(v0)
    beqz    v0, @@return
    lbu     v1, SAVE_PLACE(s2)
    sll     v1, v1, 2
    addu    v0, v0, v1
    lw      a0, 0x0C(v0)
    beqz    a0, @@return
    nop
    jal     LateWhere
    nop
    b       @@return
    nop
@@done:
    sw      zero, RJ_BACK(s3)       ; the rest is as for everybody who enters a hunt that runs: LateArrive
    li      a0, ToastAgain
    li      a1, ToastAgainSub
    jal     ToastAdd
    li      t1, 1
    jal     ToastTimed
    nop
    b       @@return
    nop

@@fails:
    sw      zero, LT_WANT(s0)
    sw      zero, LT_WELCOME(s0)
    sw      zero, LT_GUEST(s0)
    sw      zero, LT_STATE(s0)
    sw      zero, LT_STEP(s0)
    sw      zero, LT_BUSY(s0)
    sw      zero, LT_ASKED(s0)
    sw      zero, LT_ADDED(s0)
    lw      v0, RJ_BACK(s3)
    sw      zero, RJ_BACK(s3)
    addiu   v0, v0, -1
    beqz    v0, @@told              ; nothing was begun
    lw      v0, RJ_SAID(s3)
    beqz    v0, @@leaves
    sw      zero, RJ_SAID(s3)
    jal     SayBack
    nop
@@leaves:
    li      s4, 0
@@other:
    lw      v0, RJ_ALL(s3)
    srlv    v0, v0, s4
    andi    v0, v0, 1
    beqz    v0, @@next
    nop
    li      s3, LINK
    jal     LateGone
    move    a0, s4
    lw      s3, 0x18(sp)
@@next:
    addiu   s4, s4, 1
    sltiu   v0, s4, 4
    bnez    v0, @@other
    nop
@@told:
    li      a0, ToastNot
    li      a1, ToastNotSub
    jal     ToastAdd
    li      t1, 0
@@return:
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = place): alone we moved all monsters. They are the party's again: until one of them says otherwise, those of this hunter
RejoinHands:
    li      t0, MONSTER_LIST
    li      t1, MONSTER_SLOTS
@@monster:
    lw      v0, 0(t0)
    beqz    v0, @@next
    addiu   t1, t1, -1
    sb      zero, UNIT_LED_HERE(v0)
    sb      a0, UNIT_LED_BY(v0)
@@next:
    bnez    t1, @@monster
    addiu   t0, t0, 4
    jr      ra
    nop

; Once a frame, everywhere: s1 = menu, s2 = Board, s3 = scene. Back in the hall it goes on by itself
RejoinReturn:
    li      t0, Rejoin
    lw      v0, RJ_GO(t0)
    beqz    v0, @@return
    nop
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SystemTimeLow
    nop
    li      t0, Rejoin
    lw      v1, RJ_SINCE(t0)
    subu    v1, v0, v1
    li      t1, REJOIN_WAY
    sltu    v1, t1, v1
    bnezl   v1, @@done
    sw      zero, RJ_GO(t0)
    li      v1, PingGate
    lw      v1, PG_NETWORK(v1)
    beqz    v1, @@done
    lui     v1, hi(SAVE_PTR)
    lw      v1, lo(SAVE_PTR)(v1)
    beqz    v1, @@done
    nop
    lbu     v1, SAVE_ROOM(v1)
    li      t1, ROOM_HALL
    bne     v1, t1, @@done
    lui     v1, hi(NETWORK_PTR)
    lw      v1, lo(NETWORK_PTR)(v1)
    beqz    v1, @@done
    nop
    lbu     v1, NETWORK_STATE_(v1)
    li      t1, 2
    bne     v1, t1, @@done
    nop
    beqz    s1, @@done
    nop
    beqz    s3, @@done
    nop
    lw      v1, SC_RUNS+8(s3)
    li      t1, SceneNormal
    bne     v1, t1, @@done
    nop
    lw      v1, 0(s1)
    bnez    v1, @@done
    lbu     v1, MENU_BUSY(s1)
    bnez    v1, @@done
    nop
    sw      zero, RJ_GO(t0)
    sw      v0, B_START(s2)
    sw      zero, B_NOTE(s2)
    sw      zero, B_OPEN(s2)
    jal     ReportMark
    addiu   a0, t0, RJ_PARTY
    sw      v0, B_MARK(s2)
    li      v0, 2
    sw      v0, B_RUNS(s2)
    li      v0, 3
    sw      v0, B_PHASE(s2)
@@done:
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
@@return:
    jr      ra
    nop

.align 4
Rejoin:         .fill RJ_SIZE
TextRejoin:     .asciiz "Rejoin Hunt"
HelpRejoin:     .ascii "Your party still hunts. Go back to", 10, "them from where you stand.", 0
TextRejoining:  .asciiz "Rejoining..."
TextAsks:       .asciiz "Asking your party"
FormatLoads:    .asciiz "Loading %s (%d of %d)"
FormatConnects: .asciiz "Connecting to %s (%d of %d)"
TextNearly:     .asciiz "Almost there"
TextPlayOn:     .asciiz "You can keep playing."
ToastAgain:     .asciiz "Back in the Hunt!"
ToastAgainSub:  .asciiz "Your party is on the map."
ToastNot:       .asciiz "Could Not Rejoin"
ToastNotSub:    .asciiz "START: Rejoin Hunt, to try again."
ToastCut:       .asciiz "Connection Lost"
TextRejoinAsk:  .asciiz "Would you like to rejoin"
FormatRejoinOf: .asciiz "%s's hunt?"
TextRejoinOwn:  .asciiz "your hunt?"
FormatRejoin:   .asciiz "%d hunters, time left %d:%02d"
FormatRejoinOne: .asciiz "%d hunter, time left %d:%02d"
TextYes:        .asciiz "Yes"
TextNo:         .asciiz "No"
TextRejoinNone: .asciiz ""
ToastStay:      .asciiz "You Hunt Alone"
ToastStaySub:   .asciiz "START: Rejoin Hunt, if you like."
ToastDropped:   .asciiz "%s Dropped Out"
ToastDroppedSub: .asciiz "Connection lost. They can rejoin."
.align 4
RejoinHost:     .fill TH_SIZE
RejoinLine:     .fill 64
