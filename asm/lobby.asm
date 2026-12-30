; The list of online Gathering Halls: how many hunters are in each, and a new search.
;
; A search finds the names of the halls that are open, not who is in them. So the list goes into
; each open hall for a moment, without the PSP's connection screen, asks for the others in range
; and leaves again. The game itself does the same with a hall that turns out to be full: nothing
; is sent to the hunters inside. Closed halls are not visited.

HALL_ASK        equ 0xFF            ; in HallCounts: open, not counted yet
HALL_FULL       equ 10              ; from here the game lets nobody in
HALL_SETTLE     equ 30              ; frames in a hall, for the others to be known
HALL_PATIENCE   equ 60              ; frames to wait for them, or for leaving
HALL_CONNECT    equ 300             ; frames to wait for a connection
HALL_KEYS       equ 0x7008          ; X, circle, triangle and START
; From HallCounts
HALL_STEP_AT    equ 12
HALL_KEYS_AT    equ 16
HALL_TIMER_AT   equ 20
HALL_NOW_AT     equ 24
HALL_MOVED_AT   equ 28
HALL_SEEN_AT    equ 32
HALL_SAME_AT    equ 36
HALL_STEADY     equ 15              ; frames

; In place of reading the option, once after each search: v0 = the option.
HallsStart:
    li      v0, FOUND_HALLS
    li      v1, HallCounts
    addiu   t1, v1, HALLS
@@next:
    lbu     t0, HALL_OPEN(v0)
    beqz    t0, @@closed
    nop
    li      t0, HALL_ASK
@@closed:
    sb      t0, 0(v1)
    addiu   v1, v1, 1
    bne     v1, t1, @@next
    addiu   v0, v0, HALL_SIZE
    li      v1, HallStep
    sw      zero, 0(v1)
    sw      zero, 4(v1)             ; HallKeys
    sw      zero, HALL_MOVED_AT - HALL_STEP_AT(v1)
    lui     v0, hi(SettingValues + OPT_HALL)
    jr      ra
    lb      v0, lo(SettingValues + OPT_HALL)(v0)

; In place of reading the buttons, once a frame while the list is open. s0 = menu:
; v1 = the buttons. X, circle and triangle have to wait until no hall is being visited.
HallsInput:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s1, 0x18(sp)
    sw      s2, 0x14(sp)
    lui     v1, hi(REPEATED)
    lw      v1, lo(REPEATED)(v1)
    li      s1, HallCounts
    lw      t0, HALL_KEYS_AT(s1)
    andi    v0, v1, HALL_KEYS
    or      t0, t0, v0
    sw      t0, HALL_KEYS_AT(s1)
    andi    v0, v1, BUTTON_UP | BUTTON_DOWN
    lw      t1, HALL_MOVED_AT(s1)
    or      t1, t1, v0
    sw      t1, HALL_MOVED_AT(s1)
    lw      t1, HALL_STEP_AT(s1)
    lw      t2, HALL_TIMER_AT(s1)
    addiu   t2, t2, 1
    sw      t2, HALL_TIMER_AT(s1)
    lui     s2, hi(ADHOC_EVENTS)
    beqz    t1, @@idle
    li      v0, 1
    beq     t1, v0, @@connecting
    li      v0, 2
    beq     t1, v0, @@inside
    lw      v1, lo(ADHOC_EVENTS)(s2)

    ; 3: leaving
    andi    v1, v1, ADHOC_LEFT
    bnez    v1, @@left
    slti    v0, t2, HALL_PATIENCE
    bnez    v0, @@busy
    nop
@@left:
    sw      zero, lo(ADHOC_EVENTS)(s2)
    b       @@busy
    sw      zero, HALL_STEP_AT(s1)

@@connecting:
    lw      v1, lo(ADHOC_EVENTS)(s2)
    andi    v1, v1, ADHOC_JOINED
    bnez    v1, @@joined
    li      v0, 2
    slti    v0, t2, HALL_CONNECT
    bnez    v0, @@busy
    li      v0, HALL_NO_ANSWER
    b       @@leave
    nop
@@joined:
    sw      v0, HALL_STEP_AT(s1)
    b       @@busy
    sw      zero, HALL_TIMER_AT(s1)

@@inside:
    bnez    t0, @@skip              ; the player has chosen: no need to know
    li      v0, HALL_ASK
    slti    v0, t2, HALL_SETTLE
    bnez    v0, @@busy
    sw      zero, 0x10(sp)
    addiu   a0, sp, 0x10
    jal     AdhocPeers              ; the size of the list of the others
    li      a1, 0
    lw      v1, 0x10(sp)
    li      v0, PEER_SIZE
    divu    v1, v0
    mflo    v0
    lw      v1, HALL_SEEN_AT(s1)
    sw      v0, HALL_SEEN_AT(s1)
    bne     v0, v1, @@changed       ; until the number stays the same for some frames
    lw      t2, HALL_SAME_AT(s1)
    addiu   t2, t2, 1
    b       @@same
    sw      t2, HALL_SAME_AT(s1)
@@changed:
    sw      zero, HALL_SAME_AT(s1)
    li      t2, 0
@@same:
    slti    t2, t2, HALL_STEADY
    beqz    v0, @@nobody
    lw      a1, HALL_SEEN_AT(s1)
    bnez    t2, @@busy
    nop
    jal     KeepPlayers
    lw      a0, HALL_NOW_AT(s1)
    b       @@leave
    lw      v0, HALL_SEEN_AT(s1)
@@nobody:
    lw      t2, HALL_TIMER_AT(s1)
    slti    v1, t2, HALL_PATIENCE
    bnez    v1, @@busy
    nop
@@skip:
@@leave:                            ; v0 = what to remember
    lw      v1, HALL_NOW_AT(s1)
    addu    v1, v1, s1
    sb      v0, 0(v1)
    ; The cursor starts on the first hall with hunters, unless the player has moved it.
    addiu   v0, v0, -1
    sltiu   v0, v0, HALL_FULL - 1
    beqz    v0, @@stay
    lw      v1, HALL_MOVED_AT(s1)
    bnez    v1, @@stay
    lw      v1, HALL_NOW_AT(s1)
    sw      v0, HALL_MOVED_AT(s1)   ; 1
    sb      v1, MENU_CURSOR(s0)
@@stay:
    li      v0, 3
    sw      v0, HALL_STEP_AT(s1)
    jal     AdhocLeave
    sw      zero, HALL_TIMER_AT(s1)
@@busy:
    li      t0, HallCounts
    lw      t0, HALL_KEYS_AT(t0)
    lui     v1, hi(REPEATED)
    lw      v1, lo(REPEATED)(v1)
    beqz    t0, @@return
    andi    v1, v1, BUTTON_UP | BUTTON_DOWN
    b       @@return                ; the cursor stays on the hall that was chosen
    li      v1, 0

@@idle:
    bnez    t0, @@chosen
    sw      zero, HALL_KEYS_AT(s1)
    li      v0, 0
@@find:
    addu    v1, s1, v0
    lbu     v1, 0(v1)
    li      t0, HALL_ASK
    beq     v1, t0, @@visit
    addiu   v0, v0, 1
    slti    v1, v0, HALLS
    bnez    v1, @@find
    nop
    b       @@busy
    nop
@@visit:
    addiu   v0, v0, -1
    sw      v0, HALL_NOW_AT(s1)
    sw      zero, HALL_TIMER_AT(s1)
    li      v1, 1
    sw      v1, HALL_STEP_AT(s1)
    sw      zero, lo(ADHOC_EVENTS)(s2)
    li      a0, FOUND_HALLS
    sll     v0, v0, 4
    jal     AdhocConnect
    addu    a0, a0, v0
    bgez    v0, @@busy
    lw      v1, HALL_NOW_AT(s1)
    addu    v1, v1, s1
    li      v0, HALL_NO_ANSWER
    sb      v0, 0(v1)
    b       @@busy
    sw      zero, HALL_STEP_AT(s1)

@@chosen:
    andi    v0, t0, BUTTON_TRIANGLE
    beqz    v0, @@return
    move    v1, t0
    ; Search again: the way the game starts over when a hall was full
    lui     a0, hi(NETWORK_PTR)
    jal     CloseNetwork
    lw      a0, lo(NETWORK_PTR)(a0)
    lui     a0, hi(ADHOC_PTR)
    jal     CloseAdhoc
    lw      a0, lo(ADHOC_PTR)(a0)
    lui     a0, hi(ONLINE_PTR)
    lw      a0, lo(ONLINE_PTR)(a0)
    jal     CountOnline             ; one less, as the start adds one again
    li      a1, 1
    li      v0, STATE_SEARCH
    sw      v0, MENU_STATE(s0)
    li      v1, 0
@@return:
    lw      s2, 0x14(sp)
    lw      s1, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; In place of drawing a hall's name. a0 = font, a1 = x, a2 = y, s0 = row, s1 = menu. Empty halls are grey, the chosen one is white on a bar.
HallRow:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s1, 0x28(sp)
    sw      a1, 0x10(sp)
    sw      a2, 0x14(sp)
    lb      v0, MENU_CURSOR(s1)
    xor     v0, v0, s0
    sw      v0, 0x20(sp)            ; 0 = chosen
    move    s1, a0
    bnez    v0, @@other
    sb      zero, FONT_STYLE+2(s1)
    lui     a0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(a0)
    li      a1, HALLS_BAR_X
    addiu   a2, a2, -2
    li      a3, HALLS_BAR_W
    li      t0, 15
    li      t1, 0
    li      t2, 128
    jal     FillRect
    li      t3, 48
    b       @@name
    nop
@@other:
    li      v0, HallCounts
    addu    v0, v0, s0
    lbu     v0, 0(v0)
    bnez    v0, @@name
    li      v0, C_GREY
    sb      v0, FONT_STYLE+2(s1)
@@name:
    move    a0, s1
    lw      a1, 0x10(sp)
    lw      a2, 0x14(sp)
    li      a3, TextHallName
    jal     DrawText
    addiu   t0, s0, 0x41            ; its letter
    bnez    s0, @@count
    nop
    lui     a0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(a0)
    li      a1, HALLS_BAR_X
    li      a2, HALLS_KEYS_Y - 5
    li      a3, HALLS_BAR_W
    li      t0, 1
    li      t1, 0x80
    li      t2, 0x80
    jal     FillRect
    li      t3, 0x80
    jal     DrawPlayers
    lw      a0, 0x28(sp)
    li      a1, HALLS_X
    li      a2, HALLS_KEYS_Y
    li      v0, HallKeys
    lw      v0, 0(v0)
    li      a3, TextHallWait
    bnez    v0, @@keys
    nop
    li      v0, HallCounts
    li      v1, HALL_ASK
    addiu   t1, v0, HALLS
    li      a3, TextHallCheck
@@known:
    lbu     t0, 0(v0)
    beq     t0, v1, @@keys
    addiu   v0, v0, 1
    bne     v0, t1, @@known
    nop
    li      a3, TextHallKeys
@@keys:
    jal     DrawColoured
    li      t4, C_WHITE
@@count:
    li      v0, HallCounts
    addu    v0, v0, s0
    lbu     v0, 0(v0)
    li      t4, C_GREY
    li      a3, TextNobody
    beqz    v0, @@draw
    li      v1, HALL_ASK
    li      a3, TextCounting
    beq     v0, v1, @@draw
    li      v1, HALL_NO_ANSWER
    li      a3, TextNoAnswer
    beq     v0, v1, @@draw
    slti    v1, v0, HALL_FULL
    li      a3, TextFull
    beqz    v1, @@draw
    li      t4, C_GREEN
    li      a3, TextOneHunter
    li      v1, 1
    beq     v0, v1, @@draw
    addiu   v0, v0, 0x30
    li      a3, TextHunters
    sb      v0, 0(a3)
@@draw:
    lw      v0, 0x20(sp)
    bnez    v0, @@colour
    li      a1, HALLS_COUNT_X
    li      t4, C_WHITE             ; on the bar
@@colour:
    jal     DrawColoured
    lw      a2, 0x14(sp)
    sb      zero, FONT_STYLE+2(s1)
    lw      s1, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

TextHallName:   .asciiz "Gathering Hall %c"
TextHallKeys:   .asciiz "~B01 Join  ~B02 Search  ~B00 Back"
TextHallWait:   .asciiz "One moment..."
TextNobody:     .asciiz "Empty"
TextCounting:   .asciiz ""
TextHallCheck:  .asciiz "Checking the halls..."
TextNoAnswer:    .asciiz "No answer"
TextFull:       .asciiz "Full"
TextOneHunter:  .asciiz "1 hunter"
TextHunters:    .asciiz "0 hunters"
.align 4
HallCounts:     .fill HALLS         ; then, 12 from the start on:
.align 4
HallStep:       .word 0             ; 0 nothing, 1 connecting, 2 inside, 3 leaving
HallKeys:       .word 0             ; pressed and not acted on yet
HallTimer:      .word 0
HallNow:        .word 0
HallMoved:      .word 0             ; the cursor has been moved, by the player or by us
HallSeen:       .word 0             ; players in the hall being visited,
HallSame:       .word 0             ; and for how many frames
