; The quest board of all halls: the quests that games with the mod have told the service (report.asm), of every open world on this
; server. It takes the place of the board in the online hall. One button goes there: to another hall with the game's own steps to leave
; a hall and to enter one, into a quest that waits with the game's own board, into one that runs with late.asm.

; Board
B_OPEN          equ 0                   ; 1 our screen, 2 the game's own board, for this hall only
B_COUNT         equ 4
B_ROW           equ 8
B_SEEN          equ 12                  ; RP_BOARD of what is shown
B_CLOCK         equ 16                  ; when it was asked for
B_ASK           equ 20                  ; 1: go there now?
B_NOTE          equ 24                  ; a text or 0
B_PHASE         equ 28                  ; on the way: 0 no, 1 leaves the hall, 2 enters another, 3 looks for the quest, 4 asks to join
B_START         equ 32                  ; of that
B_AUTO          equ 36                  ; 1: the game's board chooses by itself, 2: it joins
B_MARK          equ 40                  ; where we go: the quest's mark,
B_WORLD         equ 44                  ; the world
B_HALL          equ 48                  ; and the hall
B_LOOKED        equ 52
B_FIRST         equ 56                  ; the first row shown
B_TAB           equ 60
B_PAGE          equ 64                  ; of the paper: the game's page, goal and monsters, where they hunt
B_PAPER         equ 68                  ; the quest whose texts it has, or 0
B_WANT          equ 72                  ; the quest at the cursor,
B_STILL         equ 76                  ; and for how many frames
B_AGE           equ 80                  ; frames since the list was made
B_STAMP         equ 84                  ; when the service's list came, in microseconds
B_FAR           equ 88                  ; B_MARK for later: the flare's server has to be set in PPSSPP first
B_GONE          equ 100                 ; so many frames the game has had another menu than our board
B_RUNS          equ 104                 ; what was chosen: 1 waits, 2 runs. The poster of one that runs can have left it and wait with
                                        ; a new one: both have the same mark
B_BYTES         equ 108
BOARD_GONE      equ 10
; Private worlds and passwords (private.asm)
WORLD_SECRET    equ 4                   ; as WORLD_PRIVATE in net.asm
SECRET_SIZE     equ 20                  ; two bytes a letter, 8 at most
B_KEYS          equ 92                  ; of Board: KEYS_
KEYS_PASSWORD   equ 1                   ; a quest's password is typed,
KEYS_CODE       equ 2                   ; the code of its private world,
KEYS_CHECK      equ 3                   ; and the service is asked with that
KEYS_LONGEST    equ 12000000            ; microseconds
WORLD_CLOSED    equ 5                   ; in BR_WORLD: a private world whose code we do not have
B_ASKED         equ 96                  ; BR_KEY and BR_WORLD of the quest that was chosen
KEYBOARD_PTR    equ 0x0897A6AC
OpenKeyboard    equ 0x0885865C          ; (keyboard, 2, 0, text to start with, where to, letters with the end, 1)
KB_RESULT       equ 0x6C                ; 1 = left without a text
KB_OPEN         equ 0x74                ; u8
BOARD_OLD       equ 75000000            ; microseconds: the service answers at least every 25 seconds. An older list is gone
BOARD_HALLS     equ 3                   ; in B_OPEN: the online screen (halls.asm),
BOARD_CLOSES    equ 4                   ; which is left once circle is up
BOARD_LISTS     equ 6                   ; our lists take its place (menu.asm)
BOARD_CAT       equ 5                   ; the cat's window
BOARD_TABS      equ 2
TAB_QUESTS      equ 0
TAB_SOS         equ 1
BOARD_BY_QUEST  equ 0x10000             ; in B_MARK: no mark, but the quest's number
PAPER_PAGES     equ 3
BOARD_REMAKE    equ 20                  ; frames

; A quest in the list
BR_QUEST        equ 0                   ; u16
BR_MARK         equ 2                   ; u16
BR_STAGE        equ 4                   ; u8: 0 it waits, 1 it runs, 3 a downloaded one that we do not know
BR_HUNTERS      equ 5
BR_PLACES       equ 6
BR_SOS          equ 7                   ; u8: 1 a flare
BR_WORLD        equ 8
BR_HALL         equ 9
BR_KEY          equ 62                  ; u16: tells it from the others
BR_COUNTED      equ 10                  ; u8: the game itself keeps the flare up to date
BR_LOCKED       equ 11                  ; u8: it takes a password
BR_INFO         equ 12                  ; in BoardQuests, or 0
BR_LEFT         equ 16                  ; u16: seconds, or NO_TIME
BR_AGE          equ 18                  ; u16: of a flare, seconds
BR_HOST         equ 20                  ; of a flare: its server,
BR_HOST_ROOM    equ 22
BR_NAME         equ 42                  ; and who calls
BR_TEXT         equ 20                  ; the room of a name
BR_NAMES        equ 64                  ; who hunts, the host first: BR_HUNTER each, empty behind the last
BR_HUNTER       equ 16
BR_SIZE         equ (BR_NAMES + 4*BR_HUNTER)
NO_TIME         equ 0xFFFF
BOARD_LATE      equ 600
BOARD_MOST      equ 48
BOARD_UNKNOWN   equ 3
BOARD_KEPT      equ RP_IN_ROOM                ; bytes of the service's list
; In BoardQuests
BQ_STARS        equ 2
BQ_RANK         equ 3
BQ_NAME         equ 4
BQ_GOAL         equ 8
BQ_PLACE        equ 12
BQ_PREY         equ 16
BQ_SIZE         equ 20

BOARD_EVERY     equ 2000000             ; it is asked for again, if report.asm does not wait for news anyway
BOARD_FIND      equ 12000000            ; so long the quest is looked for in its hall
BOARD_JOIN      equ 30000000
BOARD_FULL      equ 12000000            ; the party is full: after this a hunter who dropped out would have made room
BOARD_ROWS      equ 4
BOARD_STEP      equ 44
BOARD_LIST_W    equ 222                 ; the paper is beside it
BOARD_WHERE     equ 30                  ; so many letters of host, world and hall fit in a row
BOARD_HERE_X    equ (DROPS_X + BOARD_LIST_W + 6)
BOARD_NOTE_Y    equ 184
BOARD_BAR_X     equ (DROPS_X + BOARD_LIST_W - 11)  ; the scroll bar, if there are more quests than rows
BOARD_BAR_W     equ 4
BOARD_BAR_H     equ (BOARD_ROWS*BOARD_STEP - 2)
BOARD_ROW_Y     equ (DROPS_Y + 8)

; The scene of a town is a machine: its step, then the function it runs as three words
SC_STEP         equ 0x18
SC_RUNS         equ 0x28
SceneNormal     equ 0x098E2930
SceneEnter      equ 0x098E4060          ; through the door in MENU_DOOR
SceneConnect    equ 0x098E3708
SceneDisconnect equ 0x098E3F20
MENU_DOOR       equ 0x28
MENU_BUSY       equ 8                   ; u8: the hunter stands still
MENU_ONLINE     equ 0x31                ; states in the menu's first word: connecting
MENU_BOARD      equ 1
HALL_WAY        equ 2                   ; doors in MENU_DOOR: into the hall,
VILLAGE_DOOR    equ 3                   ; and out of it
; The game's board, at MENU_PTR + GAME_BOARD
GAME_BOARD      equ 0x58F0
GB_STATE        equ 0                   ; s8: 2 its greeting, 4 the list, 5 reads the chosen one, 8 its page, 13 joins, 23 and 24 with a file from its poster
GB_STEP         equ 1
GB_PLACE        equ 2                   ; s8, in the list
GB_QUEST        equ 4
GB_SECRET       equ 0x138
StartGameBoard  equ 0x098F3978          ; (board)
RunGameBoard    equ 0x098F39A0
CloseGameBoard  equ 0x098F58A8
ListGameBoard   equ 0x098F48D0          ; (board): takes the posted quests over from the network
NeedsFile       equ 0x098F5938          ; (board)

; Once a frame, everywhere
BoardFrame:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    sw      s3, 0x0C(sp)
    jal     ReportFrame
    nop
    li      s2, Board
    li      v1, Report
    lw      v0, RP_BOARD(v1)
    lw      v1, B_SEEN(s2)
    beq     v0, v1, @@open
    nop
    sw      v0, B_SEEN(s2)
    li      v1, Report              ; its room is needed for the next answer
    lw      a1, RP_TEXT(v1)
    li      a0, BoardKept
    jal     CopyBytes
    li      a2, BOARD_KEPT - 1
    li      v0, BoardKept
    sb      zero, BOARD_KEPT - 1(v0)
    jal     SystemTimeLow
    nop
    sw      v0, B_STAMP(s2)
    jal     MenuNews
    nop
    b       @@make
    nop
@@open:
    li      v0, BoardKept
    lbu     v0, 0(v0)
    beqz    v0, @@still
    nop
    jal     SystemTimeLow
    nop
    lw      v1, B_STAMP(s2)
    subu    v0, v0, v1
    li      v1, BOARD_OLD
    sltu    v0, v0, v1
    bnez    v0, @@still
    nop
    li      v0, BoardKept
    sb      zero, 0(v0)
    jal     MenuNews
    nop
    b       @@make
    nop
@@still:
    lw      v0, B_OPEN(s2)
    li      v1, 1
    bne     v0, v1, @@way
    lw      v0, B_AGE(s2)
    addiu   v0, v0, 1
    sw      v0, B_AGE(s2)
    sltiu   v0, v0, BOARD_REMAKE
    bnez    v0, @@way
    nop
@@make:
    jal     BoardRead
    nop
@@way:
    lui     v0, hi(MENU_PTR)
    lw      s1, lo(MENU_PTR)(v0)
    lui     v0, hi(SCENE_PTR)
    lw      s3, lo(SCENE_PTR)(v0)
    jal     ScreensForget
    nop
    jal     BoardLost
    nop
    jal     HallsPlace
    nop
    jal     VillageFrame
    nop
    jal     MenuFrame
    nop
    jal     RejoinReturn
    nop
    jal     ToastFrame
    nop
    lw      v0, B_PHASE(s2)
    beqz    v0, @@return
    sll     v0, v0, 2
    li      v1, BoardPhases
    addu    v1, v1, v0
    lw      v1, 0(v1)
    jalr    v1
    nop
@@return:
    lw      s3, 0x0C(sp)
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The game can close its board without us, as when the quest is cancelled while the hunter still reads that he is in it. Without
; this, ours would go on with that quest the next time the board is opened. s1 = menu, s2 = Board
BoardLost:
    lw      v0, B_OPEN(s2)
    beqz    v0, @@fine
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    beqz    v0, @@fine
    nop
    lbu     v0, SAVE_ROOM(v0)       ; elsewhere there is no menu to look at
    li      v1, ROOM_HALL
    beq     v0, v1, @@look
    li      v1, ROOM_VILLAGE
    bne     v0, v1, @@fine
    nop
@@look:
    beqz    s1, @@fine
    nop
    lw      v0, 0(s1)
    li      v1, MENU_BOARD
    beq     v0, v1, @@fine
    lw      v0, B_GONE(s2)
    addiu   v0, v0, 1
    sltiu   v1, v0, BOARD_GONE
    bnez    v1, @@return
    sw      v0, B_GONE(s2)
    j       ScreensClose
    sw      zero, B_GONE(s2)
@@fine:
    sw      zero, B_GONE(s2)
@@return:
    jr      ra
    nop

; (a0 = function): the scene goes on with it. s3 = scene
BoardScene:
    sw      zero, SC_RUNS(s3)
    li      v0, -1
    sw      v0, SC_RUNS+4(s3)
    sw      a0, SC_RUNS+8(s3)
    jr      ra
    sw      zero, SC_STEP(s3)

; Sets out for the chosen quest: B_MARK, B_WORLD, B_HALL are set
BoardGo:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s1, 0x18(sp)
    sw      s3, 0x14(sp)
    lui     v0, hi(MENU_PTR)
    lw      s1, lo(MENU_PTR)(v0)
    lui     v0, hi(SCENE_PTR)
    lw      s3, lo(SCENE_PTR)(v0)
    jal     SystemTimeLow
    nop
    sw      v0, B_START(s2)
    sw      zero, B_NOTE(s2)
    jal     BoardLetters
    nop
    jal     BoardHere
    nop
    bltz    v0, @@offline
    nop
    li      a0, HALL_GROUP          ; of private worlds there are many
    li      a1, BoardPrefix
    jal     CompareBytes
    li      a2, 6
    bnez    v0, @@leave
    lw      v0, B_HALL(s2)
    li      t0, HALL_GROUP
    lbu     t0, 7(t0)
    addiu   t0, t0, -0x30
    bne     v0, t0, @@leave
    li      v0, 3
    b       @@return
    sw      v0, B_PHASE(s2)
@@leave:
    jal     BoardLeave
    nop
    b       @@return
    nop
@@offline:
    jal     BoardDoor
    nop
    jal     BoardConnect
    nop
@@return:
    lw      s3, 0x14(sp)
    lw      s1, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The letters of B_WORLD into BoardPrefix
BoardLetters:
    lw      v0, B_WORLD(s2)
    li      v1, WORLD_SECRET
    beq     v0, v1, @@secret
    sll     a1, v0, 3
    subu    a1, a1, v0              ; 7 bytes each
    li      v0, BoardPrefixes
    addu    a1, a1, v0
    li      a0, BoardPrefix
    j       CopyBytes
    li      a2, 6
@@secret:
    li      a0, BoardPrefix
    li      v0, 0x5A                ; Z, then the code
    sb      v0, 0(a0)
    addiu   a0, a0, 1
    li      a1, NetCode
    j       CopyBytes
    li      a2, 5

; Leaves the hall, for BoardPrefix and B_HALL
BoardLeave:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s1, 0x18(sp)
    sw      s3, 0x14(sp)
    lui     v0, hi(MENU_PTR)
    lw      s1, lo(MENU_PTR)(v0)
    lui     v0, hi(SCENE_PTR)
    lw      s3, lo(SCENE_PTR)(v0)
    li      v0, 1
    sw      v0, B_PHASE(s2)
    jal     BoardDoor
    nop
    li      a0, SceneDisconnect
    jal     BoardScene
    nop
    lw      s3, 0x14(sp)
    lw      s1, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

BoardDoor:
    li      v0, HALL_WAY
    sw      v0, MENU_DOOR(s1)
    li      v0, 1
    jr      ra
    sb      v0, MENU_BUSY(s1)

; Connects to the world and the hall. s3 = scene
BoardConnect:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, 2
    sw      v0, B_PHASE(s2)
    li      a0, SceneConnect
    jal     BoardScene
    nop
    li      a0, HALL_PREFIX
    li      a1, BoardPrefix
    jal     CopyBytes
    li      a2, 6
    lw      v0, B_HALL(s2)
    li      v1, NetPicked
    sw      v0, 0(v1)
    li      v0, 1
    li      v1, NetHop
    sw      v0, 0(v1)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; v0 = the world whose hall we are in, or -1
BoardHere:
    li      v1, PingGate
    lw      v0, PG_NETWORK(v1)
    beqz    v0, BoardNowhere
    nop
    li      a0, HALL_GROUP
; (a0 = name of a hall): v0 = its world, 4 for a private one, or -1
BoardWorldOf:
    lbu     v0, 0(a0)
    li      v1, 0x5A
    bne     v0, v1, BoardWorld
    nop
    jr      ra
    li      v0, 4
BoardWorld:
    lbu     v0, 0(a0)
    li      v1, 0x4D
    bne     v0, v1, BoardNowhere
    lbu     v0, 2(a0)
    li      v1, 0x50
    beql    v0, v1, @@return
    li      v0, 0x31
    lbu     v0, 5(a0)
@@return:
    jr      ra
    addiu   v0, v0, -0x31           ; MHF1X2 is the second
BoardNowhere:
    jr      ra
    li      v0, -1

; ---- On the way. s1 = menu, s2 = Board, s3 = scene

; 1: the game leaves the hall. When it is done it would go through the door
BoardLeaves:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, MENU_BOARD          ; so that BoardRun is called, which shows what is going on
    sw      v0, 0(s1)
    lw      v0, SC_RUNS+8(s3)
    li      v1, SceneEnter
    bne     v0, v1, BoardNext
    nop
    jal     BoardConnect
    nop
BoardNext:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; 2: it connects
BoardEnters:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, SC_RUNS+8(s3)
    li      v1, SceneConnect
    bne     v0, v1, @@over
    li      v0, MENU_BOARD
    b       BoardNext
    sw      v0, 0(s1)
@@over:
    li      v1, NetHop
    sw      zero, 0(v1)
    li      a0, HALL_PREFIX         ; for the next time through the door
    li      a1, BoardPrefixes
    jal     CopyBytes
    li      a2, 6
    lw      v0, SC_RUNS+8(s3)
    li      v1, SceneEnter
    bne     v0, v1, @@failed
    li      v0, MENU_ONLINE
    sw      v0, 0(s1)
    jal     SystemTimeLow
    nop
    sw      v0, B_START(s2)
    li      v0, 3
    lw      v1, B_MARK(s2)
    bltzl   v1, @@arrived
    li      v0, 0                   ; only the hall was chosen
@@arrived:
    b       BoardNext
    sw      v0, B_PHASE(s2)
@@failed:                               ; the game has said why. Without a network the hall is no place to be
    li      v1, SceneNormal
    bne     v0, v1, BoardNext
    lui     v0, hi(SAVE_PTR)
    sw      zero, B_PHASE(s2)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_ROOM(v0)
    li      v1, ROOM_HALL
    bne     v0, v1, BoardNext
    li      v0, VILLAGE_DOOR
    sw      v0, MENU_DOOR(s1)
    li      a0, SceneEnter
    jal     BoardScene
    nop
    b       BoardNext
    nop

; 3: in the hall: is it still posted, or does it run already?
BoardFinds:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     BoardStrays
    nop
    bnez    v0, BoardNext
    nop
    jal     BoardReady
    nop
    beqz    v0, BoardNext
    nop
    jal     SystemTimeLow
    nop
    lw      v1, B_LOOKED(s2)
    subu    v1, v0, v1
    li      t0, 500000
    sltu    v1, v1, t0
    bnez    v1, BoardNext
    lw      v1, B_START(s2)
    sw      v0, B_LOOKED(s2)
    subu    v0, v0, v1
    li      v1, BOARD_FIND
    sltu    v0, v1, v0
    bnez    v0, @@gone
    nop
    lw      v0, B_RUNS(s2)
    xori    v0, v0, 2
    bnez    v0, @@posted
    nop
    jal     BoardResolve
    nop
    jal     BoardHunter
    nop
    bnez    v0, @@found
    move    s0, v0
@@posted:
    jal     BoardPosted
    nop
    bltz    v0, @@runs
    li      v0, 1
    sw      v0, B_AUTO(s2)
    li      v0, 2
    sw      v0, B_OPEN(s2)
    sw      zero, B_PHASE(s2)
    jal     BoardStartGame
    nop
    b       BoardNext
    nop
@@runs:
    jal     BoardResolve            ; of a flare from another server we have only the quest: this server's list knows the rest
    nop
    jal     BoardHunter
    nop
    beqz    v0, BoardNext
    move    s0, v0
    lw      v0, B_RUNS(s2)
    xori    v0, v0, 1
    bnez    v0, @@found
    nop
    jal     PosterWaits             ; we want the one that waits, and have not heard of it yet
    addiu   a0, s0, MEMBER_PARTY
    bnez    v0, BoardNext
    nop
@@found:
    li      a0, LateParty
    addiu   a1, s0, MEMBER_PARTY
    jal     CopyBytes
    li      a2, 6
    li      v0, 1
    li      v1, Late
    sw      zero, LT_WELCOME(v1)    ; one from the last search would lead into a hunt that may be over
    sw      zero, LT_REFUSED(v1)
    sw      zero, LT_WAITS(v1)
    sw      zero, LT_NO(v1)
    sw      v0, LT_WANT(v1)
    li      v0, 4
    sw      v0, B_PHASE(s2)
    jal     SystemTimeLow
    nop
    b       BoardNext
    sw      v0, B_START(s2)
@@gone:
    sw      zero, B_PHASE(s2)
    li      a0, ToastGone
    li      a1, ToastGoneSub
    jal     ToastAdd
    li      t1, 0
    b       BoardNext
    nop

; v0 = somebody of the hall who is in the hunt B_MARK, or 0
BoardHunter:
    move    t9, ra
    lui     v0, hi(NETWORK_PTR)
    lw      t2, lo(NETWORK_PTR)(v0)
    lb      t1, MEMBER_COUNT(t2)
    addiu   t2, t2, HALL_MEMBERS
@@member:
    blez    t1, @@none
    lbu     v0, MEMBER_STATE(t2)
    li      v1, MEMBER_LEAVING
    bne     v0, v1, @@next
    nop
    jal     ReportMark
    addiu   a0, t2, MEMBER_PARTY
    lw      v1, B_MARK(s2)
    beq     v0, v1, @@found
@@next:
    addiu   t1, t1, -1
    b       @@member
    addiu   t2, t2, MEMBER_SIZE
@@none:
    li      t2, 0
@@found:
    jr      t9
    move    v0, t2

; (a0 = an address): v0 = 1 if that hunter is in the hall and not on a hunt. Keeps all but v1, a1, a2
PosterWaits:
    lui     v1, hi(NETWORK_PTR)
    lw      v1, lo(NETWORK_PTR)(v1)
    lb      a1, MEMBER_COUNT(v1)
    addiu   v1, v1, HALL_MEMBERS
@@member:
    blez    a1, @@none
    lhu     v0, 0(v1)
    lhu     a2, 0(a0)
    bne     v0, a2, @@next
    lhu     v0, 2(v1)
    lhu     a2, 2(a0)
    bne     v0, a2, @@next
    lhu     v0, 4(v1)
    lhu     a2, 4(a0)
    bne     v0, a2, @@next
    lbu     v0, MEMBER_STATE(v1)
    jr      ra
    sltiu   v0, v0, MEMBER_LEAVING
@@next:
    addiu   a1, a1, -1
    b       @@member
    addiu   v1, v1, MEMBER_SIZE
@@none:
    jr      ra
    li      v0, 0

; v0 = 1: the hunter does something else by now, out of the hall or with another quest, so the search is over
BoardStrays:
    lw      v0, SC_RUNS+8(s3)       ; on the way in the village is still the room
    li      v1, SceneNormal
    bne     v0, v1, @@return
    li      v0, 0
    li      v1, PingGate
    lw      v0, PG_NETWORK(v1)
    beqz    v0, @@over
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_ROOM(v0)
    li      v1, 0x57                ; the village
    beq     v0, v1, @@over
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE_(v0)
    addiu   v0, v0, -3
    sltiu   v0, v0, 3
    beqz    v0, @@return
    nop
@@over:
    sw      zero, B_PHASE(s2)
    li      v1, Late
    sw      zero, LT_WANT(v1)
    li      v0, 1
@@return:
    jr      ra
    nop

; B_MARK is a quest: the mark of the one that runs in this hall, once the list is there
BoardResolve:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s1, 0x08(sp)
    lw      v0, B_MARK(s2)
    bltz    v0, @@return
    nop
    li      v1, BOARD_BY_QUEST
    sltu    v1, v0, v1
    bnez    v1, @@return
    nop
    li      v1, Report
    li      v0, 1
    sw      v0, RP_ASK(v1)
    li      s1, BoardLooks
    lw      v0, B_MARK(s2)
    sh      v0, BR_QUEST(s1)
    lw      v0, B_WORLD(s2)
    sb      v0, BR_WORLD(s1)
    lw      v0, B_HALL(s2)
    sb      v0, BR_HALL(s1)
    jal     BoardMatch
    sh      zero, BR_MARK(s1)
    lhu     v0, BR_MARK(s1)
    bnezl   v0, @@return
    sw      v0, B_MARK(s2)
@@return:
    lw      s1, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; For late.asm: v0 = 1 if no menu keeps the hunter from asking those inside, or from going there. If it is only the card, that is
; closed first when the invitation has come. s0 = Late, s3 = menu
BoardLets:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, 0(s3)
    beqz    v0, @@return
    li      v1, MENU_BOARD
    bne     v0, v1, @@no
    nop
    li      t0, Board
    lw      v0, B_PHASE(t0)
    li      v1, 4
    bne     v0, v1, @@no
    lw      v0, B_OPEN(t0)
    bnez    v0, @@no
    lw      v0, LT_WELCOME(s0)
    beqz    v0, @@return
    li      v0, GAME_BOARD
    jal     CloseGameBoard
    addu    a0, s3, v0
@@no:
    li      v0, 1
@@return:
    sltiu   v0, v0, 1               ; those who come here with 0 may
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; 4: late.asm asks those inside
BoardJoins:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE_(v0)
    li      v1, 5
    beql    v0, v1, BoardNext       ; we are in
    sw      zero, B_PHASE(s2)
    jal     BoardStrays
    nop
    bnez    v0, BoardNext
    nop
    li      v1, Late
    lw      t0, LT_NO(v1)
    sw      t0, 0x04(sp)
    lw      v0, LT_REFUSED(v1)
    sw      v0, 0x08(sp)
    bnez    v0, @@over
    li      v0, NO_LATE
    beq     t0, v0, @@over
    nop
    jal     SystemTimeLow
    nop
    li      v1, Late
    lw      t0, LT_WAITS(v1)
    beqz    t0, @@next
    nop
    sw      v0, B_START(s2)         ; others come in before us
    sw      zero, LT_NO(v1)
@@next:
    sw      zero, LT_WAITS(v1)
    lw      v1, B_START(s2)
    subu    v0, v0, v1
    lw      t0, 0x04(sp)
    li      v1, NO_FULL
    beq     t0, v1, @@limit
    nop
    li      v1, BOARD_JOIN - BOARD_FULL
@@limit:
    li      t0, BOARD_FULL
    addu    v1, v1, t0
    sltu    v0, v1, v0
    beqz    v0, BoardNext
    nop
@@over:
    li      v1, Late
    sw      zero, LT_WANT(v1)
    sw      zero, LT_REFUSED(v1)
    li      v0, LateParty
    sw      zero, 0(v0)
    sw      zero, 4(v0)
    sw      zero, B_PHASE(s2)
    lw      v1, 0x04(sp)
    li      a0, ToastLate
    li      a1, ToastLateSub
    li      v0, NO_LATE
    beq     v1, v0, @@why
    nop
    li      a0, ToastNoRoom
    li      a1, ToastNoRoomSub
    li      v0, NO_FULL
    beq     v1, v0, @@why
    nop
    li      a0, ToastBusy
    li      a1, ToastBusySub
@@why:
    lw      v0, 0x08(sp)
    beqz    v0, @@say
    nop
    li      a0, ToastSecret
    li      a1, ToastSecretSub
@@say:
    jal     ToastAdd
    li      t1, 0
    b       BoardNext
    nop

; v0 = 1: the hunter stands in the online hall and has nothing open
BoardReady:
    lw      v0, 0(s1)
    li      v1, MENU_BOARD          ; only the card: nothing of a board is open
    beq     v0, v1, @@scene
    nop
    bnez    v0, @@no
    lbu     v0, MENU_BUSY(s1)
    bnez    v0, @@no
    nop
@@scene:
    lw      v0, SC_RUNS+8(s3)
    li      v1, SceneNormal
    bne     v0, v1, @@no
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_ROOM(v0)
    li      v1, ROOM_HALL
    bne     v0, v1, @@no
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE_(v0)
    xori    v0, v0, 2
    jr      ra
    sltiu   v0, v0, 1
@@no:
    jr      ra
    li      v0, 0

; v0 = the place of the quest among those posted in this hall, or -1
BoardPosted:
    lui     v0, hi(NETWORK_PTR)
    lw      t5, lo(NETWORK_PTR)(v0)
    lbu     t6, NW_QUESTS(t5)
    addiu   t7, t5, NW_QUEST
    li      t8, 0
    move    t9, ra
@@record:
    beq     t8, t6, @@none
    nop
    jal     ReportMark
    move    a0, t7
    lw      v1, B_MARK(s2)
    li      t0, BOARD_BY_QUEST
    sltu    t0, v1, t0
    bnez    t0, @@compare
    nop
    lhu     v0, PQ_ID(t7)
    lui     t0, hi(BOARD_BY_QUEST)
    or      v0, v0, t0
@@compare:
    beq     v0, v1, @@found
    addiu   t7, t7, PQ_SIZE
    b       @@record
    addiu   t8, t8, 1
@@none:
    li      t8, -1
@@found:
    jr      t9
    move    v0, t8

; As when the hunter opens the board. s1 = menu
BoardStartGame:
    li      v0, 1
    sb      v0, MENU_BUSY(s1)
    li      v0, MENU_BOARD
    sw      v0, 0(s1)
    li      v0, GAME_BOARD
    j       StartGameBoard
    addu    a0, s1, v0

; ---- While the board is open, in place of the game's: (a0 = its board)
BoardRun:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    li      s2, Board
    move    s0, a0
    lw      v0, B_PHASE(s2)
    bnez    v0, @@travel
    lw      v0, B_OPEN(s2)
    bnez    v0, @@open
    nop
    jal     BoardStart              ; the hunter has just opened it. That button is not for us: nothing more in this frame
    nop
    b       @@return
    nop
@@open:
    li      v1, 2
    beq     v0, v1, @@game
    sltiu   v1, v0, BOARD_HALLS
    bnez    v1, @@board
    nop
    li      v1, BOARD_CAT
    beq     v0, v1, @@cat
    li      v1, BOARD_LISTS
    beq     v0, v1, @@lists
    nop
    jal     HallsScreen
    nop
    b       @@return
    nop
@@lists:
    jal     ListsScreen
    nop
    b       @@return
    nop
@@cat:
    jal     CatScreen
    nop
    b       @@return
    nop
@@board:
    jal     BoardScreen
    nop
    b       @@return
    nop
@@travel:
    jal     BoardCard
    nop
    ; In the hall, where it looks for the quest or asks to be let in, the hunter has opened the board again and can stop that here.
    ; Without him it goes on behind the card (BoardReady, BoardLets)
    lw      v0, B_PHASE(s2)
    sltiu   v0, v0, 3
    bnez    v0, @@return
    lui     v0, hi(SAVE_PTR)
    jal     GetButtons
    lw      a0, lo(SAVE_PTR)(v0)
    andi    v0, v0, BUTTON_CIRCLE
    beqz    v0, @@return
    nop
    li      v1, Late
    sw      zero, LT_WANT(v1)
    sw      zero, LT_WELCOME(v1)
    sw      zero, LT_REFUSED(v1)
    sw      zero, B_PHASE(s2)
    jal     CloseGameBoard
    move    a0, s0
    jal     MenuSound
    li      a2, SOUND_BACK
    b       @@return
    nop
@@game:
    lw      v0, B_AUTO(s2)
    beqz    v0, @@run
    li      v1, 2
    beq     v0, v1, @@joins
    lb      v0, GB_STATE(s0)
    li      v1, 4
    beq     v0, v1, @@choose
    li      v1, 2                   ; "Select the quest": nobody has to read it
    li      t0, 3
    beql    v0, v1, @@run
    sb      t0, GB_STATE(s0)
    li      v1, 8                   ; the quest's page, and "accept?": that was asked already
    bne     v0, v1, @@run
    li      v0, 13
    sb      v0, GB_STATE(s0)
    sb      zero, GB_STEP(s0)
    addiu   a0, s0, GB_SECRET       ; what it would ask for now
    li      a1, BoardSecret
    jal     CopyBytes
    li      a2, 18
    li      v0, 2
    b       @@run
    sw      v0, B_AUTO(s2)
@@joins:
    li      v1, 4                   ; back at its list: it was refused, and the game has said why. Ours comes back
    bne     v0, v1, @@run
    nop
    jal     CloseGameBoard
    move    a0, s0
    sw      zero, B_AUTO(s2)
    sw      zero, B_OPEN(s2)
    lui     v0, hi(MENU_PTR)
    jal     BoardStartGame
    lw      s1, lo(MENU_PTR)(v0)
    b       @@return
    nop
@@choose:
    jal     ListGameBoard
    move    a0, s0
    jal     BoardPosted
    nop
    bltz    v0, @@lost
    li      v1, PQ_SIZE
    mult    v0, v1
    sb      v0, GB_PLACE(s0)
    mflo    v1
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    addu    v0, v0, v1
    lhu     v0, NW_QUEST+PQ_ID(v0)
    sh      v0, GB_QUEST(s0)
    ori     v1, zero, 0xEA60
    sltu    v0, v0, v1
    li      v1, 5
    bnez    v0, @@chosen
    sb      zero, GB_STEP(s0)
    jal     NeedsFile
    move    a0, s0
    li      v1, 24
    bnezl   v0, @@chosen
    li      v1, 23
@@chosen:
    b       @@run
    sb      v1, GB_STATE(s0)
@@lost:                                 ; it has left just now: look again
    jal     CloseGameBoard
    move    a0, s0
    sw      zero, B_AUTO(s2)
    sw      zero, B_OPEN(s2)
    li      v0, 3
    b       @@return
    sw      v0, B_PHASE(s2)
@@run:
    jal     RunGameBoard
    move    a0, s0
    lui     v0, hi(MENU_PTR)
    lw      v0, lo(MENU_PTR)(v0)
    lw      v0, 0(v0)
    li      v1, MENU_BOARD
    beq     v0, v1, @@return
    nop
    sw      zero, B_OPEN(s2)        ; closed
    sw      zero, B_AUTO(s2)
@@return:
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

BoardStart:
    li      v0, 1
    sw      v0, B_OPEN(s2)
    sw      zero, B_ASK(s2)
    sw      zero, B_NOTE(s2)
    sw      zero, B_CLOCK(s2)
    sw      zero, B_AUTO(s2)
    sw      zero, B_PAPER(s2)
    sw      zero, B_WANT(s2)
    sw      zero, B_KEYS(s2)
    li      v0, BOARD_REMAKE
    sw      v0, B_AGE(s2)           ; made in the next frame
    li      v1, Report
    jr      ra
    sw      zero, RP_FAILED(v1)

; Our screen, once a frame: s0 = the game's board, s2 = Board
BoardScreen:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s1, 0x18(sp)
    jal     SystemTimeLow
    nop
    lw      v1, B_CLOCK(s2)
    beqz    v1, @@ask               ; just opened
    li      a0, 2
    li      a0, 1
    subu    v1, v0, v1
    li      t0, BOARD_EVERY
    sltu    v1, v1, t0
    bnez    v1, @@asked
@@ask:
    li      v1, Report
    ori     v0, v0, 1               ; 0 means never
    sw      v0, B_CLOCK(s2)
    sw      a0, RP_ASK(v1)
@@asked:
    lui     v0, hi(SAVE_PTR)
    jal     GetButtons
    lw      a0, lo(SAVE_PTR)(v0)
    move    s1, v0
    li      v0, DropsOpen
    lw      v0, D_OPEN(v0)
    beqz    v0, @@board
    move    a1, s1
    lui     v0, hi(HUD_PTR)
    jal     DropsInput
    lw      a0, lo(HUD_PTR)(v0)
    li      v0, DropsOpen
    lw      v0, D_OPEN(v0)
    beqz    v0, @@draw
    lui     v0, hi(HUD_PTR)
    jal     DrawDrops
    lw      a0, lo(HUD_PTR)(v0)
    b       @@return
    nop
@@board:
    lw      v0, B_TAB(s2)
    xori    v0, v0, TAB_SOS
    bnez    v0, @@keys
    nop
    jal     MenuRead
    nop
@@keys:
    lw      v0, B_KEYS(s2)
    beqz    v0, @@input
    nop
    jal     KeysFrame
    nop
    beqz    v0, @@draw
    li      v0, 1
    sw      v0, B_ASK(s2)           ; the password is the answer to "join?"
    li      s1, BUTTON_X
@@input:
    jal     BoardInput
    move    a0, s1
    lw      v0, B_OPEN(s2)          ; it may be closed now
    li      v1, 1
    bne     v0, v1, @@return
    nop
@@draw:
    jal     BoardPaper
    nop
    lui     v0, hi(HUD_PTR)
    jal     DrawBoard
    lw      a0, lo(HUD_PTR)(v0)
@@return:
    lw      s1, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = buttons), s0 = the game's board
BoardInput:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s1, 0x18(sp)
    move    s1, a0
    lw      v0, B_ASK(s2)
    beqz    v0, @@list
    andi    v0, s1, BUTTON_X
    bnez    v0, @@go
    andi    v0, s1, BUTTON_CIRCLE
    beqz    v0, @@return
    nop
    sw      zero, B_ASK(s2)
    b       @@sound
    li      a2, SOUND_BACK
@@list:
    andi    v0, s1, BUTTON_CIRCLE
    bnez    v0, @@close
    andi    v0, s1, BUTTON_R
    bnez    v0, @@tab
    li      v1, 1
    andi    v0, s1, BUTTON_L
    bnez    v0, @@tab
    li      v1, BOARD_TABS - 1
    lw      a3, B_COUNT(s2)
    beqz    a3, @@return
    andi    v0, s1, BUTTON_X
    bnez    v0, @@choose
    andi    v0, s1, BUTTON_TRIANGLE
    bnez    v0, @@drops
    andi    v0, s1, BUTTON_SQUARE | BUTTON_SIDES
    bnez    v0, @@page
    andi    v0, s1, BUTTON_UP | BUTTON_DOWN
    beqz    v0, @@return
    nop
    sw      zero, B_NOTE(s2)
    lui     v0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(v0)
    addiu   a1, s2, B_ROW
    jal     MoveRow
    move    a2, s1
    b       @@return
    nop
@@tab:
    lw      v0, B_TAB(s2)
    addu    v0, v0, v1
    sltiu   v1, v0, BOARD_TABS
    beqzl   v1, @@set_tab
    addiu   v0, v0, -BOARD_TABS
@@set_tab:
    sw      v0, B_TAB(s2)
    sw      zero, B_NOTE(s2)
    sw      zero, B_ROW(s2)
    sw      zero, B_FIRST(s2)
    jal     BoardRead
    nop
    b       @@sound
    li      a2, SOUND_TAB
@@page:
    lw      v0, B_PAGE(s2)
    addiu   v0, v0, 1
    sltiu   v1, v0, PAPER_PAGES
    beqzl   v1, @@set_page
    li      v0, 0
@@set_page:
    sw      v0, B_PAGE(s2)
    b       @@sound
    li      a2, SOUND_TAB
@@choose:
    jal     BoardRefuses
    nop
    sw      v0, B_NOTE(s2)
    bnez    v0, @@sound
    li      a2, SOUND_NO
    jal     BoardChosen
    nop
    lhu     t0, BR_KEY(v0)
    lhu     t1, BR_WORLD(v0)
    sll     t1, t1, 16
    or      t0, t0, t1
    sw      t0, B_ASKED(s2)
    lbu     t0, BR_WORLD(v0)
    li      v1, WORLD_CLOSED
    beq     t0, v1, @@code
    lbu     t0, BR_STAGE(v0)
    li      v1, BOARD_UNKNOWN       ; the game gets the file from the poster
    beq     t0, v1, @@own
    nop
    li      v1, BoardSecret
    sh      zero, 0(v1)
    lbu     v0, BR_LOCKED(v0)
    beqz    v0, @@ask
    nop
    jal     KeysOpen
    li      a0, KEYS_PASSWORD
    b       @@sound
    li      a2, SOUND_OK
@@code:
    jal     KeysOpen
    li      a0, KEYS_CODE
    b       @@sound
    li      a2, SOUND_OK
@@ask:
    li      v0, 1
    sw      v0, B_ASK(s2)
    b       @@sound
    li      a2, SOUND_OK
@@go:
    jal     BoardRefuses            ; it may have changed
    sw      zero, B_ASK(s2)
    sw      v0, B_NOTE(s2)
    bnez    v0, @@sound
    li      a2, SOUND_NO
    jal     BoardChosen
    nop
    lhu     t0, BR_KEY(v0)          ; still the same one?
    lhu     t1, BR_WORLD(v0)
    sll     t1, t1, 16
    or      t0, t0, t1
    lw      t1, B_ASKED(s2)
    li      v1, TextQuestOver
    bnel    t0, t1, @@sound
    sw      v1, B_NOTE(s2)
    lbu     t0, BR_SOS(v0)
    beqz    t0, @@marked
    lhu     v1, BR_MARK(v0)         ; 0: the service does not know the quest from the game, so it is looked for there
    bnez    v1, @@marked
    nop
    lhu     v1, BR_QUEST(v0)
    beqz    v1, @@marked
    li      v1, -1                  ; any quest: only to the hall
    lhu     v1, BR_QUEST(v0)
    li      t0, BOARD_BY_QUEST
    or      v1, v1, t0
@@marked:
    sw      v1, B_MARK(s2)
    lbu     v1, BR_STAGE(v0)
    xori    v1, v1, 1
    sltiu   v1, v1, 1
    addiu   v1, v1, 1
    sw      v1, B_RUNS(s2)
    lbu     v1, BR_WORLD(v0)
    sw      v1, B_WORLD(s2)
    lbu     v1, BR_HALL(v0)
    sw      v1, B_HALL(s2)
    jal     CloseGameBoard
    move    a0, s0
    sw      zero, B_OPEN(s2)
    jal     BoardIsFar
    nop
    bnez    v0, @@far
    nop
    jal     BoardGo
    nop
    b       @@sound
    li      a2, SOUND_OK
@@far:                                  ; the online screen says what to set, notices it and goes on
    jal     BoardGuide
    nop
    b       @@sound
    li      a2, SOUND_OK
@@drops:
    jal     BoardChosen
    nop
    lhu     v1, BR_QUEST(v0)
    beqz    v1, @@sound             ; any quest: there is nothing to look up
    li      a2, SOUND_NO
    jal     BoardFile
    lhu     a0, BR_QUEST(v0)
    jal     OpenDrops
    li      a1, AT_COUNTER
    b       @@return
    nop
@@own:
    li      v0, 2
    sw      v0, B_OPEN(s2)
    b       @@sound
    li      a2, SOUND_OK
@@close:
    jal     CloseGameBoard
    move    a0, s0
    sw      zero, B_OPEN(s2)
    li      a2, SOUND_BACK
@@sound:
    jal     MenuSound
    nop
@@return:
    lw      s1, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; v0 = 1: the chosen one is a flare of another server
BoardIsFar:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     BoardChosen
    nop
    lbu     v1, BR_SOS(v0)
    beqz    v1, @@return
    li      v1, 0
    addiu   a0, v0, BR_HOST
    li      v1, Report
    lw      a1, RP_SERVER(v1)
    blez    a1, @@return
    li      v1, 1
    jal     SameHost
    nop
    xori    v1, v0, 1
@@return:
    move    v0, v1
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0, a1 = texts): v0 = 1 if they are the same
SameHost:
    lbu     v0, 0(a0)
    lbu     v1, 0(a1)
    bne     v0, v1, BoardNot
    addiu   a0, a0, 1
    bnez    v0, SameHost
    addiu   a1, a1, 1
    jr      ra
    li      v0, 1
BoardNot:
    jr      ra
    li      v0, 0

; The online screen with its card for the flare's server
BoardGuide:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    lw      v0, B_MARK(s2)
    sw      v0, B_FAR(s2)
    jal     BoardChosen
    nop
    li      a0, CatLine             ; the list is made again in between
    addiu   a1, v0, BR_HOST
    jal     CopyBytes
    li      a2, BR_HOST_ROOM
    jal     CatLoad
    nop
    beqz    v0, @@failed
    nop
    li      t5, Net
    lw      t6, N_COUNT(t5)
    li      t7, Servers
@@server:
    beqz    t6, @@failed
    lw      a0, SV_HOST(t7)
    li      a1, CatLine
    jal     SameHost
    nop
    bnez    v0, @@found
    addiu   t6, t6, -1
    b       @@server
    addiu   t7, t7, SV_SIZE
@@found:
    sw      t7, N_VIEW(t5)
    li      v0, TAB_HALLS
    sw      v0, N_TAB(t5)
    lw      v0, B_HALL(s2)
    sw      v0, N_ROW(t5)
    li      v0, 1
    sw      v0, N_MOVED(t5)
    sw      v0, N_ASKING(t5)
    lw      v0, B_WORLD(s2)
    li      v1, NetWorld
    sb      v0, 0(v1)
    li      v0, BOARD_HALLS
    b       @@return
    sw      v0, B_OPEN(s2)
@@failed:
    sw      zero, B_FAR(s2)
    li      v0, BOARD_CLOSES
    sw      v0, B_OPEN(s2)
@@return:
    lui     v0, hi(MENU_PTR)        ; the game's board has closed the menu
    lw      v1, lo(MENU_PTR)(v0)
    li      v0, 1
    sb      v0, MENU_BUSY(v1)
    li      v0, MENU_BOARD
    sw      v0, 0(v1)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; v0 = the chosen quest
BoardChosen:
    lw      v0, B_ROW(s2)
    sll     v0, v0, 7               ; BR_SIZE
    li      v1, BoardList
    jr      ra
    addu    v0, v0, v1

; v0 = why the chosen quest cannot be joined, or 0
BoardRefuses:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, B_COUNT(s2)
    beqz    v0, @@gone
    nop
    jal     BoardChosen
    nop
    move    t9, v0
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE_(v0)
    sltiu   v0, v0, 3
    beqz    v0, @@busy
    lbu     v0, BR_HUNTERS(t9)
    lbu     v1, BR_PLACES(t9)
    sltu    v0, v0, v1
    beqz    v0, @@full
    lbu     v0, BR_STAGE(t9)
    xori    v0, v0, 1
    bnez    v0, @@good
    lhu     v0, BR_LEFT(t9)
    sltiu   v0, v0, BOARD_LATE
    bnez    v0, @@late
    nop
@@good:
    b       @@return
    li      v0, 0
@@gone:
    li      v0, TextQuestOver
    b       @@return
    nop
@@busy:
    li      v0, TextBusy
    b       @@return
    nop
@@full:
    li      v0, TextFull
    b       @@return
    nop
@@late:
    li      v0, TextLate
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = quest ID): v0 = its file for the drop list, or 0
BoardFile:
    li      v0, EVENT_FIRST_ID
    subu    a1, a0, v0
    sltiu   v0, a1, EVENTS
    bnez    v0, @@event
    nop
    j       LoadQuest
    nop
@@event:
    move    a3, a0
    li      a2, EVENT_SIZE
    mult    a1, a2
    mflo    a1
    li      a0, EventPath
    j       ReadQuest
    nop

; ---- What the service said and what is posted in this hall, into BoardList: what belongs to the tab. The chosen one stays the
; chosen one. s0 = in the list of the service, s1 = where the next one goes, s3 = how many there are, s4 = this hall as in BR_WORLD
BoardRead:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s3, 0x20(sp)
    sw      s4, 0x1C(sp)
    sw      s5, 0x18(sp)
    sw      zero, B_AGE(s2)
    jal     SystemTimeLow
    nop
    lw      v1, B_STAMP(s2)
    subu    v0, v0, v1
    li      v1, 1000000
    divu    v0, v1
    mflo    v0
    li      v1, BoardLapse
    sw      v0, 0(v1)
    li      v0, -1
    li      v1, BoardWas
    sw      v0, 0(v1)
    lw      v0, B_COUNT(s2)
    beqz    v0, @@start
    lw      v0, B_ROW(s2)
    lw      v1, B_ASK(s2)
    or      v0, v0, v1
    beqz    v0, @@start             ; the cursor was not moved yet: it stays at the top
    nop
    jal     BoardChosen
    nop
    li      t0, BoardWas
    lhu     v1, BR_WORLD(v0)
    sw      v1, 4(t0)
    lhu     v0, BR_KEY(v0)
    sw      v0, 0(t0)
@@start:
    li      v0, BoardCounts
    sw      zero, 0(v0)
    sw      zero, 4(v0)
    li      s1, BoardList
    li      s3, 0
    ; This hall, from the game itself: all quests, also of players without the mod
    jal     BoardHere
    nop
    li      s4, -1
    bltz    v0, @@service
    li      v1, WORLD_SECRET        ; another code was typed since: its quests are wanted
    bne     v0, v1, @@here
    nop
    jal     SecretHere
    nop
    beqz    v0, @@service
    li      v0, WORLD_SECRET
@@here:
    lui     v1, hi(NETWORK_PTR)
    li      t0, HALL_GROUP
    lbu     s4, 7(t0)
    addiu   s4, s4, -0x30
    sll     s4, s4, 8
    or      s4, s4, v0
    lw      s0, lo(NETWORK_PTR)(v1)
    lbu     v0, NETWORK_STATE_(s0)
    addiu   v0, v0, -2
    sltiu   v0, v0, 3
    beqz    v0, @@service
    lbu     s5, NW_QUESTS(s0)
    addiu   s0, s0, NW_QUEST
@@record:
    beqz    s5, @@service
    nop
    jal     PosterWaits             ; the game keeps the quest in its list when its poster has gone on the hunt: the service has that
    move    a0, s0                  ; one, as running, and the board had it twice
    beqz    v0, @@left
    nop
    jal     ReportMark
    move    a0, s0
    sh      v0, BR_MARK(s1)
    sh      v0, BR_KEY(s1)
    sh      s4, BR_WORLD(s1)
    sb      zero, BR_SOS(s1)
    lhu     v0, PQ_ID(s0)
    sh      v0, BR_QUEST(s1)
    lbu     v0, PQ_SECRET(s0)
    sltu    v0, zero, v0
    sb      v0, BR_LOCKED(s1)
    sb      zero, BR_STAGE(s1)
    lbu     v0, PQ_MOST(s0)
    sb      v0, BR_PLACES(s1)
    sh      zero, BR_LEFT(s1)
    jal     BoardParty
    move    a0, s0
    beqz    v0, @@left              ; its hunters have gone
    sb      v0, BR_HUNTERS(s1)
    jal     BoardPartyNames
    move    a0, s0
    jal     BoardAdd
    li      a0, 1
@@left:
    addiu   s5, s5, -1
    b       @@record
    addiu   s0, s0, PQ_SIZE
@@service:
    lw      v0, B_SEEN(s2)
    beqz    v0, @@done
    nop
    li      s0, BoardKept
@@line:
    lbu     v0, 0(s0)
    beqz    v0, @@done
    li      v1, 0x51                ; Q
    beq     v0, v1, @@quest
    li      v1, 0x53                ; S
    bne     v0, v1, @@skip
    nop
    jal     BoardFlare
    addiu   a0, s0, 2
    beqz    v0, @@skip
    nop
    jal     BoardMatch
    nop
    b       @@add
    nop
@@quest:
    jal     BoardQuest
    addiu   a0, s0, 2
    beqz    v0, @@skip
    lbu     v0, BR_STAGE(s1)
    bnez    v0, @@add
    lhu     v0, BR_WORLD(s1)
    beq     v0, s4, @@skip          ; the game has said that one better
    nop
@@add:
    jal     BoardAdd
    li      a0, 0
@@skip:
    lbu     v0, 0(s0)
    beqz    v0, @@done
    xori    v0, v0, 0x0A
    bnez    v0, @@skip
    addiu   s0, s0, 1
    b       @@line
    nop
@@done:
    sw      s3, B_COUNT(s2)
    lw      v0, B_ROW(s2)
    sltu    v0, v0, s3
    bnez    v0, @@return
    addiu   v0, s3, -1
    bltzl   v0, @@last
    li      v0, 0
@@last:
    sw      v0, B_ROW(s2)
    sw      zero, B_ASK(s2)
@@return:
    lw      s5, 0x18(sp)
    lw      s4, 0x1C(sp)
    lw      s3, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = a line behind "Q "): the quest into s1, v0 = 0 if it is not for us
BoardQuest:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    jal     BoardWorldOf
    nop
    bltz    v0, @@no
    sltiu   v1, v0, 5
    beqz    v1, @@no
    lw      a0, 0x08(sp)
    lbu     v1, 1(a0)
    xori    v1, v1, 0x2A            ; *: the service does not say its code
    beqzl   v1, @@world
    li      v0, WORLD_CLOSED
@@world:
    sb      v0, BR_WORLD(s1)
    lbu     v0, 7(a0)
    addiu   v0, v0, -0x30
    sb      v0, BR_HALL(s1)
    sb      zero, BR_SOS(s1)
    addiu   a0, a0, 8
    jal     BoardNumber
    li      a1, 16
    sh      v0, BR_MARK(s1)
    sh      v0, BR_KEY(s1)
    jal     BoardNumber
    li      a1, 10
    sh      v0, BR_QUEST(s1)
    jal     BoardStageOf
    nop
    lbu     v0, BR_STAGE(s1)        ; the two of one poster have the same mark
    sll     v0, v0, 15
    lhu     v1, BR_KEY(s1)
    xor     v0, v0, v1
    sh      v0, BR_KEY(s1)
    jal     BoardNumber
    li      a1, 10
    sb      v0, BR_HUNTERS(s1)
    jal     BoardNumber
    li      a1, 10
    sb      v0, BR_PLACES(s1)
    jal     BoardNumber
    li      a1, 10
    li      v1, BoardLapse
    lw      v1, 0(v1)
    subu    v0, v0, v1
    bltzl   v0, @@left
    li      v0, 0
@@left:
    jal     BoardNames
    sh      v0, BR_LEFT(s1)
    b       @@return
    li      v0, 1
@@no:
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = a space and h or q, large if it takes a password): into BR_STAGE and BR_LOCKED, a0 = behind it
BoardStageOf:
    lbu     v0, 1(a0)
    andi    v1, v0, 0x20
    sltiu   v1, v1, 1
    sb      v1, BR_LOCKED(s1)
    ori     v0, v0, 0x20
    xori    v0, v0, 0x71
    sltiu   v0, v0, 1
    sb      v0, BR_STAGE(s1)
    jr      ra
    addiu   a0, a0, 2

; (a0 = a line behind "S "): the flare into s1, v0 = 0 if it is not for us. Its number is 16 digits: the first four tell it from others
BoardFlare:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t2, 4
    li      v0, 0
@@digit:
    lbu     v1, 0(a0)
    sll     v0, v0, 4
    sltiu   t0, v1, 0x3A
    beqzl   t0, @@value
    addiu   v1, v1, -0x27
@@value:
    addiu   v1, v1, -0x30
    or      v0, v0, v1
    addiu   t2, t2, -1
    bnez    t2, @@digit
    addiu   a0, a0, 1
    sh      v0, BR_KEY(s1)
    addiu   a0, a0, 13
    jal     BoardCopy
    addiu   a1, s1, BR_HOST
    addiu   a0, a0, 1
    sw      a0, 0x08(sp)
    jal     BoardWorld
    nop
    bltz    v0, @@no
    sltiu   v1, v0, 4
    beqz    v1, @@no
    sb      v0, BR_WORLD(s1)
    lw      a0, 0x08(sp)
    lbu     v0, 7(a0)
    addiu   v0, v0, -0x30
    sb      v0, BR_HALL(s1)
    li      v0, 1
    sb      v0, BR_SOS(s1)
    addiu   a0, a0, 8
    jal     BoardNumber
    li      a1, 10
    sh      v0, BR_QUEST(s1)
    jal     BoardStageOf
    nop
    jal     BoardNumber
    li      a1, 10
    li      v1, 4
    sb      v1, BR_PLACES(s1)
    subu    v1, v1, v0
    sb      v1, BR_HUNTERS(s1)
    jal     BoardNumber
    li      a1, 10
    sb      v0, BR_COUNTED(s1)
    jal     BoardNumber
    li      a1, 10
    li      v1, BoardLapse
    lw      v1, 0(v1)
    addu    v0, v0, v1
    sh      v0, BR_AGE(s1)
    addiu   a0, a0, 1
    jal     BoardCopyName
    addiu   a1, s1, BR_NAME
    jal     BoardNames
    nop
    sh      zero, BR_MARK(s1)
    li      v0, NO_TIME
    sh      v0, BR_LEFT(s1)
    b       @@return
    li      v0, 1
@@no:
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = from, a1 = to, BR_HOST_ROOM long): a word; a0 = behind it. A name may have spaces
BoardCopy:
    li      t1, BR_HOST_ROOM - 1
    b       BoardCopies
    li      t2, 0x20
; The same up to a comma: a name in a row of them
BoardCopyHunter:
    b       BoardCopyTo
    li      t1, BR_HUNTER - 1
BoardCopyName:
    li      t1, BR_TEXT - 1
BoardCopyTo:
    li      t2, 0x2C
BoardCopies:
@@letter:
    lbu     v0, 0(a0)
    beqz    v0, @@end
    li      v1, 0x0A
    beq     v0, v1, @@end
    nop
    beq     v0, t2, @@end
    sltiu   v1, v0, 0x80            ; a letter that the font does not have: "?" for its first byte
    bnez    v1, @@plain
    sltiu   v1, v0, 0xC0
    bnez    v1, @@next
    li      v0, 0x3F
@@plain:
    beqz    t1, @@next
    nop
    sb      v0, 0(a1)
    addiu   a1, a1, 1
    addiu   t1, t1, -1
@@next:
    b       @@letter
    addiu   a0, a0, 1
@@end:
    jr      ra
    sb      zero, 0(a1)

; (a0 = behind what comes before them, s1): the names at the end of a line into BR_NAMES
BoardNames:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t8, 4
    addiu   t9, s1, BR_NAMES
@@name:
    sb      zero, 0(t9)
    lbu     v0, 0(a0)
    li      v1, 0x20
    beq     v0, v1, @@copy
    li      v1, 0x2C
    bne     v0, v1, @@next
    nop
@@copy:
    addiu   a0, a0, 1
    jal     BoardCopyHunter
    move    a1, t9
@@next:
    addiu   t8, t8, -1
    bnez    t8, @@name
    addiu   t9, t9, BR_HUNTER
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = a posted quest's record, s1): the names of its hunters into BR_NAMES, from the hall itself
BoardPartyNames:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    sw      s5, 0x10(sp)
    jal     PosterWaits
    move    s3, a0
    sw      v0, 0x0C(sp)
    li      s4, 0
    addiu   s5, s1, BR_NAMES
@@pass:                                 ; first who posted it, then the others
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lb      t8, MEMBER_COUNT(v0)
    addiu   t9, v0, HALL_MEMBERS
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
    addiu   v0, s1, BR_NAMES + 4*BR_HUNTER
    beq     s5, v0, @@return
    move    v0, s5
    jal     RpLetters
    addiu   v1, t9, MEMBER_NAME
    sb      zero, 0(v0)
    addiu   s5, s5, BR_HUNTER
@@other:
    addiu   t8, t8, -1
    b       @@member
    addiu   t9, t9, MEMBER_SIZE
@@passed:
    addiu   s4, s4, 1
    sltiu   v0, s4, 2
    bnez    v0, @@pass
    nop
    addiu   v0, s1, BR_NAMES + 4*BR_HUNTER
@@rest:
    beq     s5, v0, @@return
    nop
    sb      zero, 0(s5)
    b       @@rest
    addiu   s5, s5, BR_HUNTER
@@return:
    lw      s5, 0x10(sp)
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; s1 = a flare of this server: what the service knows of its quest from the game, which is exact: mark, hunters, time
BoardMatch:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    lhu     v0, BR_QUEST(s1)
    beqz    v0, @@return
    nop
    li      v1, Report
    lw      a1, RP_SERVER(v1)
    li      v0, BoardLooks
    beq     s1, v0, @@search        ; no flare: only its place is given
    nop
    blez    a1, @@return
    nop
    jal     SameHost
    addiu   a0, s1, BR_HOST
    beqz    v0, @@return
    nop
@@search:
    li      s0, BoardKept
    li      s1, BoardMatched
@@line:
    lbu     v0, 0(s0)
    beqz    v0, @@return
    li      v1, 0x51
    bne     v0, v1, @@skip
    nop
    jal     BoardQuest
    addiu   a0, s0, 2
    beqz    v0, @@skip
    lw      t0, 0x14(sp)
    lhu     v0, BR_WORLD(s1)
    lhu     v1, BR_WORLD(t0)
    bne     v0, v1, @@skip
    lhu     v0, BR_QUEST(s1)
    lhu     v1, BR_QUEST(t0)
    bne     v0, v1, @@skip
    nop
    jal     BoardSameParty          ; a hall can have that quest twice
    nop
    beqz    v0, @@skip
    lw      t0, 0x14(sp)
    lhu     v0, BR_MARK(s1)
    sh      v0, BR_MARK(t0)
    lhu     v0, BR_LEFT(s1)
    sh      v0, BR_LEFT(t0)
    lbu     v0, BR_STAGE(s1)
    sb      v0, BR_STAGE(t0)
    lbu     v0, BR_HUNTERS(s1)
    sb      v0, BR_HUNTERS(t0)
    lbu     v0, BR_PLACES(s1)
    sb      v0, BR_PLACES(t0)
    addiu   a0, t0, BR_NAMES
    addiu   a1, s1, BR_NAMES
    jal     CopyBytes
    li      a2, 4*BR_HUNTER
    b       @@return
    nop
@@skip:
    lbu     v0, 0(s0)
    beqz    v0, @@return
    xori    v0, v0, 0x0A
    bnez    v0, @@skip
    addiu   s0, s0, 1
    b       @@line
    nop
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (t0 = a flare, s1 = a quest): v0 = 1 if it can be its quest: as many free places and the same hunters. Those of a flare from
; outside the game are not known, and of BoardLooks only the place is given: then any is right
BoardSameParty:
    li      v0, BoardLooks
    beq     t0, v0, @@same
    lbu     v0, BR_NAMES(t0)
    beqz    v0, @@same
    lbu     t1, BR_PLACES(t0)
    lbu     t2, BR_HUNTERS(t0)
    subu    t1, t1, t2
    lbu     t2, BR_PLACES(s1)
    lbu     t3, BR_HUNTERS(s1)
    subu    t2, t2, t3
    bne     t1, t2, @@other
    li      t1, 4
    addiu   t2, t0, BR_NAMES
    addiu   t3, s1, BR_NAMES
@@name:
    move    t4, t2
    move    t5, t3
@@letter:
    lbu     v0, 0(t4)
    lbu     v1, 0(t5)
    bne     v0, v1, @@other
    addiu   t4, t4, 1
    bnez    v0, @@letter
    addiu   t5, t5, 1
    addiu   t2, t2, BR_HUNTER
    addiu   t1, t1, -1
    bnez    t1, @@name
    addiu   t3, t3, BR_HUNTER
@@same:
    jr      ra
    li      v0, 1
@@other:
    jr      ra
    li      v0, 0

; (a0 = a posted quest's record): v0 = how many of the hall belong to it
BoardParty:
    move    t9, ra
    jal     PosterWaits
    nop
    move    t8, v0                  ; then nobody who still is in the hunt that its poster has left
    lui     v0, hi(NETWORK_PTR)
    lw      t0, lo(NETWORK_PTR)(v0)
    lb      t1, MEMBER_COUNT(t0)
    addiu   t0, t0, HALL_MEMBERS
    li      v0, 0
@@member:
    blez    t1, @@return
    addiu   t1, t1, -1
    lhu     t2, MEMBER_PARTY(t0)
    lhu     t3, 0(a0)
    bne     t2, t3, @@next
    lhu     t2, MEMBER_PARTY+2(t0)
    lhu     t3, 2(a0)
    bne     t2, t3, @@next
    lhu     t2, MEMBER_PARTY+4(t0)
    lhu     t3, 4(a0)
    bne     t2, t3, @@next
    lbu     t2, MEMBER_STATE(t0)
    sltiu   t2, t2, MEMBER_LEAVING
    sltu    t2, t2, t8
    xori    t2, t2, 1
    addu    v0, v0, t2
@@next:
    b       @@member
    addiu   t0, t0, MEMBER_SIZE
@@return:
    jr      t9
    nop

; Takes the one at s1 into the list, if it belongs to the tab. (a0 = 1: also a quest that we do not know)
BoardAdd:
    sltiu   v0, s3, BOARD_MOST
    beqz    v0, @@return
    nop
    li      t0, BoardQuests
    lw      t1, 0(t0)
    addiu   t0, t0, 4
    lhu     t2, BR_QUEST(s1)
    beqz    t2, @@any
    nop
@@quest:
    beqz    t1, @@unknown
    lhu     v0, 0(t0)
    beq     v0, t2, @@known
    addiu   t1, t1, -1
    b       @@quest
    addiu   t0, t0, BQ_SIZE
@@any:
    li      t0, BoardAny
    b       @@known
    nop
@@unknown:
    beqz    a0, @@return
    nop
    li      t0, BoardUnknown
    li      v0, BOARD_UNKNOWN
    sb      v0, BR_STAGE(s1)
@@known:
    sw      t0, BR_INFO(s1)
    lbu     t1, BR_SOS(s1)          ; TAB_SOS
    sll     t2, t1, 2
    li      t0, BoardCounts
    addu    t0, t0, t2
    lw      v0, 0(t0)
    addiu   v0, v0, 1
    sw      v0, 0(t0)
    lw      v0, B_TAB(s2)
    bne     v0, t1, @@return
    nop
    li      t0, BoardWas
    lhu     v0, BR_KEY(s1)
    lw      v1, 0(t0)
    bne     v0, v1, @@next
    lhu     v0, BR_WORLD(s1)
    lw      v1, 4(t0)
    beql    v0, v1, @@next
    sw      s3, B_ROW(s2)
@@next:
    addiu   s3, s3, 1
    addiu   s1, s1, BR_SIZE
@@return:
    jr      ra
    nop

; (a0 = a space and a number, a1 = 10 or 16): v0 = the number, a0 = behind it
BoardNumber:
    addiu   a0, a0, 1
    li      v0, 0
@@digit:
    lbu     v1, 0(a0)
    sltiu   t0, v1, 0x30
    bnez    t0, @@return
    sltiu   t0, v1, 0x3A
    bnez    t0, @@add
    addiu   t1, v1, -0x30
    addiu   t1, v1, -0x57
@@add:
    mult    v0, a1
    mflo    v0
    addu    v0, v0, t1
    b       @@digit
    addiu   a0, a0, 1
@@return:
    jr      ra
    nop

; ---- Drawing. s0 = hud, s1 = font, s2 = Board

BoardDrawBegin:
    move    s0, a0
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    li      v1, BoardStyle
    sw      v0, 0(v1)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 4(v1)
    lbu     v0, HUD_LAYER(s0)
    sw      v0, 8(v1)
    li      v0, LAYER_HUD + DROPS_LAYER - 1     ; the question comes over it
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER - 1
    j       LoadColours
    sb      v0, FONT_LAYER(s1)

BoardDrawEnd:
    li      v1, BoardStyle
    lw      v0, 0(v1)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 4(v1)
    sb      v0, FONT_LINE(s1)
    lw      v0, 8(v1)
    jr      ra
    sb      v0, HUD_LAYER(s0)

; (a1 = x, a2 = y, a3 = w, t0 = h): a window
BoardBox:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a1, 0x18(sp)
    sw      a2, 0x14(sp)
    sw      a3, 0x10(sp)
    sw      t0, 0x0C(sp)
    addiu   a1, a1, 4
    addiu   a2, a2, 4
    addiu   a3, a3, -8
    addiu   t0, t0, -8
    li      t1, DROPS_BACK_R
    li      t2, DROPS_BACK_G
    li      t3, DROPS_BACK_B
    jal     FillRect
    move    a0, s0
    lw      a1, 0x18(sp)
    lw      a2, 0x14(sp)
    lw      a3, 0x10(sp)
    lw      t0, 0x0C(sp)
    li      t1, 0xFF
    jal     DrawCardBox
    move    a0, s0
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a1 = x, a2 = y, a3 = format, t0 to t2 = values, t4 = colour)
BoardText:
    sb      t4, FONT_STYLE+2(s1)
    j       DrawText
    move    a0, s1

; What goes on while the hunter is on the way
BoardCard:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    lui     v0, hi(HUD_PTR)
    jal     BoardDrawBegin
    lw      a0, lo(HUD_PTR)(v0)
    li      a1, 100
    li      a2, 104
    li      a3, 280
    lw      v0, B_PHASE(s2)
    sltiu   v0, v0, 3
    bnez    v0, @@box
    li      t0, 54
    li      t0, 72                  ; the button too
@@box:
    jal     BoardBox
    nop
    li      a0, 14
    jal     SetTextSize
    li      a1, 16
    lw      t0, B_WORLD(s2)
    sll     t0, t0, 2
    li      v0, BoardWorlds
    addu    t0, t0, v0
    lw      t0, 0(t0)
    lw      t1, B_HALL(s2)
    addiu   t1, t1, 0x41
    li      a1, 118
    li      a2, 114
    li      a3, TextTravel
    jal     BoardText
    li      t4, C_YELLOW
    li      a1, 118
    li      a2, 132
    lw      v0, B_MARK(s2)
    li      a3, TextTravel3
    bltz    v0, @@only
    nop
    li      a3, TextTravel2
@@only:
    jal     BoardText
    li      t4, C_LIGHT
    lw      v0, B_PHASE(s2)
    sltiu   v0, v0, 3
    bnez    v0, @@drawn
    li      a1, 314                 ; at the right end
    li      a2, 150
    li      a3, KeysStop
    jal     DrawColoured
    li      t4, C_WHITE
@@drawn:
    jal     BoardDrawEnd
    nop
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = hud). s3 = row, s4 = quest, s5 = y, s6 = its texts
DrawBoard:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s3, 0x30(sp)
    sw      s4, 0x2C(sp)
    sw      s5, 0x28(sp)
    sw      s6, 0x24(sp)
    jal     BoardDrawBegin
    nop

    ; The two tabs with how many there are, and where we are
    li      a1, DROPS_X
    li      a2, DROPS_TABS_Y
    li      a3, DROPS_TABS_W
    jal     BoardBox
    li      t0, DROPS_TABS_H
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    li      a1, DROPS_X + 12
    li      a2, DROPS_TABS_Y + 7
    li      a3, TextL
    jal     DrawColoured
    li      t4, C_WHITE
    li      a1, DROPS_X + BOARD_LIST_W - 26
    li      a2, DROPS_TABS_Y + 7
    li      a3, TextR
    jal     DrawColoured
    li      t4, C_WHITE
    li      s3, 0
    li      s4, BoardTabs
@@tab:
    lw      v0, B_TAB(s2)
    bne     v0, s3, @@tab_name
    li      t4, C_LIGHT
    lhu     a1, 4(s4)
    addiu   a1, a1, -10
    li      a2, DROPS_TABS_Y + 5
    lhu     a3, 6(s4)
    jal     BoardFill
    li      t0, DROPS_TABS_H - 10
    li      t4, C_WHITE
@@tab_name:
    lhu     a1, 4(s4)
    li      a2, DROPS_TABS_Y + 7
    lw      a3, 0(s4)
    sll     v0, s3, 2
    li      t0, BoardCounts
    addu    t0, t0, v0
    lw      t0, 0(t0)
    beqz    s3, @@tab_text          ; there are flares
    nop
    bnezl   t0, @@tab_text
    li      t4, C_ORANGE
@@tab_text:
    jal     BoardText
    nop
    addiu   s3, s3, 1
    sltiu   v0, s3, BOARD_TABS
    bnez    v0, @@tab
    addiu   s4, s4, 8
    jal     BoardHere
    nop
    bltz    v0, @@placed
    sll     v0, v0, 2
    li      t0, BoardWorlds
    addu    t0, t0, v0
    lw      a2, 0(t0)
    li      t0, HALL_GROUP
    lbu     a3, 7(t0)
    addiu   a3, a3, 0x11
    li      v1, Report
    lw      t0, RP_SERVER(v1)
    li      a1, FormatHereOn
    bgtz    t0, @@here
    nop
    li      a1, FormatHereOnly
@@here:
    li      a0, BoardLine
    jal     Sprintf
    nop
    li      a1, BOARD_HERE_X
    li      a2, DROPS_TABS_Y + 7
    li      a3, FormatText
    li      t0, BoardLine
    jal     BoardText
    li      t4, C_GREEN
@@placed:

    li      a1, DROPS_X
    li      a2, DROPS_Y
    li      a3, BOARD_LIST_W
    jal     BoardBox
    li      t0, DROPS_H
    li      a1, DROPS_X
    li      a2, DROPS_KEYS_Y
    li      a3, BOARD_LIST_W
    jal     BoardBox
    li      t0, 26
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    lw      v0, B_COUNT(s2)
    bnez    v0, @@list
    nop

    ; Nothing to show: why
    li      v1, Report
    lw      v0, RP_SERVER(v1)
    li      a3, TextNotPublic
    bltz    v0, @@empty
    lw      v0, RP_FAILED(v1)
    li      a3, TextNoList
    bnez    v0, @@empty
    nop
    li      v0, BoardKept
    lbu     v0, 0(v0)
    li      a3, TextBoardWait
    beqz    v0, @@empty
    nop
    li      a3, TextNoQuests
    lw      v0, B_TAB(s2)
    beqz    v0, @@empty
    nop
    li      a3, TextNoFlares
@@empty:
    li      a1, DROPS_X + 14
    li      a2, DROPS_Y + 14
    jal     BoardText
    li      t4, C_WHITE
    jal     BoardNote
    nop
    li      s3, KeysEmpty
    b       @@keys
    nop

    ; The quests, from the first that is shown
@@list:
    lw      t0, B_FIRST(s2)
    lw      t1, B_ROW(s2)
    sltu    v0, t1, t0
    bnezl   v0, @@first
    move    t0, t1
    addiu   v0, t1, 1 - BOARD_ROWS
    slt     v1, t0, v0
    bnezl   v1, @@first
    move    t0, v0
@@first:
    lw      v0, B_COUNT(s2)         ; no empty rows below, when the list got shorter
    addiu   v0, v0, -BOARD_ROWS
    slt     v1, v0, t0
    bnezl   v1, @@filled
    move    t0, v0
@@filled:
    bltzl   t0, @@top
    li      t0, 0
@@top:
    sw      t0, B_FIRST(s2)
    move    s3, t0
    li      s5, BOARD_ROW_Y
@@row:
    lw      v0, B_COUNT(s2)
    sltu    v0, s3, v0
    beqz    v0, @@info
    sll     v0, s3, 7               ; BR_SIZE
    li      s4, BoardList
    addu    s4, s4, v0
    lw      v0, B_ROW(s2)
    bne     v0, s3, @@names
    li      t4, C_LIGHT
    li      a1, DROPS_X + 7
    move    a2, s5
    li      a3, BOARD_LIST_W - 14
    lw      v0, B_COUNT(s2)
    sltiu   v0, v0, BOARD_ROWS + 1
    beqzl   v0, @@fill
    addiu   a3, a3, -(BOARD_BAR_W + 3)
@@fill:
    jal     BoardFill
    li      t0, BOARD_STEP - 2
    li      t4, C_WHITE
@@names:
    lw      t0, BR_INFO(s4)
    jal     BoardInfo
    li      a0, BQ_NAME
    li      a1, DROPS_X + 14
    addiu   a2, s5, 2
    li      a3, FormatText
    jal     BoardText
    move    t0, v0
    lw      t0, BR_INFO(s4)
    lbu     t0, BQ_STARS(t0)
    beqz    t0, @@no_stars
    li      a1, DROPS_X + BOARD_LIST_W - 32
    addiu   a2, s5, 2
    li      a3, FormatStars
    jal     BoardText
    li      t4, C_ORANGE
@@no_stars:
    jal     BoardPlace
    nop
    li      t0, BoardLine
    lbu     v0, BR_LOCKED(s4)
    lbu     v1, BR_WORLD(s4)
    xori    v1, v1, WORLD_CLOSED
    sltiu   v1, v1, 1
    and     v0, v0, v1
    lbu     v1, BR_NAMES(s4)
    beqz    v1, @@where
    sb      zero, BOARD_WHERE(t0)   ; the end of a long server: the question has it in full
    bnezl   v0, @@where             ; beside "Code + Password" only the host has room
    addiu   t0, s4, BR_NAMES
@@where:
    li      a1, DROPS_X + 14
    addiu   a2, s5, 15
    li      a3, FormatText
    jal     BoardText
    li      t4, C_GREEN
    lbu     v0, BR_LOCKED(s4)
    lbu     v1, BR_WORLD(s4)
    xori    v1, v1, WORLD_CLOSED
    bnez    v1, @@password
    nop
    li      a3, TextTakesCode
    beqz    v0, @@takes
    li      a1, DROPS_X + BOARD_LIST_W - 41
    li      a3, TextTakesBoth
    b       @@takes
    li      a1, DROPS_X + BOARD_LIST_W - 120
@@password:
    beqz    v0, @@open
    nop
    li      a3, TextTakesSecret
    li      a1, DROPS_X + BOARD_LIST_W - 70
@@takes:
    addiu   a2, s5, 15
    jal     BoardText
    li      t4, C_ORANGE
@@open:
    ; A square for each place, with who is there
    li      s6, 0
@@place:
    lbu     v0, BR_PLACES(s4)
    sltu    v0, s6, v0
    beqz    v0, @@places
    sll     a1, s6, 3
    addu    a1, a1, s6
    addiu   a1, a1, DROPS_X + 14
    addiu   a2, s5, 32
    li      a3, 7
    li      t0, 7
    lbu     v0, BR_HUNTERS(s4)
    sltu    v0, s6, v0
    li      t1, 52
    li      t2, 66
    li      t3, 46
    beqz    v0, @@square
    nop
    li      t1, 235
    li      t2, 190
    li      t3, 70
@@square:
    jal     FillRect
    move    a0, s0
    b       @@place
    addiu   s6, s6, 1
@@places:
    lbu     t0, BR_HUNTERS(s4)
    lbu     t1, BR_PLACES(s4)
    li      a1, DROPS_X + 54
    addiu   a2, s5, 29
    li      a3, FormatPlaces
    jal     BoardText
    li      t4, C_YELLOW
    jal     BoardTime
    nop
    addiu   s3, s3, 1
    addiu   s5, s5, BOARD_STEP
    slti    v0, s5, BOARD_ROW_Y + BOARD_ROWS*BOARD_STEP
    bnez    v0, @@row
    nop

    ; The chosen one, on the paper
@@info:
    jal     BoardBar
    nop
    jal     BoardChosen
    nop
    move    s4, v0
    jal     PaperPage
    lw      s6, BR_INFO(s4)
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    jal     BoardNote
    nop
    jal     BoardKeys
    nop
    lw      v0, B_ASK(s2)
    beqz    v0, @@keys
    nop

    ; Really?
    li      v0, LAYER_HUD + DROPS_LAYER
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER
    sb      v0, FONT_LAYER(s1)
    li      a1, 90
    li      a2, 88
    li      a3, 300
    jal     BoardBox
    li      t0, 92
    li      a0, 14
    jal     SetTextSize
    li      a1, 16
    li      a1, 108
    li      a2, 100
    jal     BoardIsFar
    nop
    move    s3, v0
    li      a3, TextGoNow
    lw      v0, B_TAB(s2)
    xori    v0, v0, TAB_SOS
    bnez    v0, @@question
    nop
    li      a3, TextAnswer
@@question:
    li      a1, 108
    li      a2, 100
    jal     BoardText
    li      t4, C_WHITE
    move    t0, s6
    jal     BoardInfo
    li      a0, BQ_NAME
    move    t0, v0
    li      a1, 108
    li      a2, 119
    li      a3, FormatText
    jal     BoardText
    li      t4, C_YELLOW
    li      a1, 108
    jal     BoardWhere
    li      a2, 137
    li      a1, 108
    li      a2, 156
    li      a3, KeysAsk
    beqz    s3, @@near
    nop
    li      a3, KeysAskFar
@@near:
    jal     DrawColoured
    li      t4, C_WHITE
    li      v0, LAYER_HUD + DROPS_LAYER - 1
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER - 1
    sb      v0, FONT_LAYER(s1)
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    jal     BoardKeys
    nop
@@keys:
    li      a1, DROPS_X + 14
    li      a2, DROPS_KEYS_Y + 6
    move    a3, s3
    jal     DrawColoured
    li      t4, C_WHITE
    jal     BoardDrawEnd
    nop
    lw      s6, 0x24(sp)
    lw      s5, 0x28(sp)
    lw      s4, 0x2C(sp)
    lw      s3, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; s4 = the chosen quest: s3 = what the buttons do
BoardKeys:
    lbu     v0, BR_WORLD(s4)
    li      v1, WORLD_CLOSED
    li      s3, KeysBoardCode
    beq     v0, v1, @@return
    nop
    lbu     v0, BR_LOCKED(s4)
    li      s3, KeysBoard
    beqz    v0, @@return
    nop
    li      s3, KeysBoardLock
@@return:
    jr      ra
    nop
    jr      ra
    nop

; (t0 = in BoardQuests, a0 = BQ_NAME or another): v0 = the text
BoardInfo:
    addu    v0, t0, a0
    lw      v0, 0(v0)
    li      v1, BoardQuests
    jr      ra
    addu    v0, v0, v1

; (a1 = x, a2 = y), s4 = quest: its host, world, hall and server
BoardWhere:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a1, 0x18(sp)
    sw      a2, 0x14(sp)
    jal     BoardPlace
    nop
    lw      a1, 0x18(sp)
    lw      a2, 0x14(sp)
    li      a3, FormatText
    li      t0, BoardLine
    jal     BoardText
    li      t4, C_GREEN
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; s4 = quest: into BoardLine. The server only if it is not ours, which is said above; the host if the name is known
BoardPlace:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a1, FormatWhere
    lbu     v0, BR_SOS(s4)
    beqz    v0, @@write
    nop
    li      v1, Report
    lw      a1, RP_SERVER(v1)
    blez    a1, @@far
    nop
    jal     SameHost
    addiu   a0, s4, BR_HOST
    li      a1, FormatWhere
    bnez    v0, @@write
    nop
@@far:
    li      a1, FormatWhereOn
@@write:
    lbu     v0, BR_WORLD(s4)
    sll     v0, v0, 2
    li      a2, BoardWorlds
    addu    a2, a2, v0
    lw      a2, 0(a2)
    lbu     a3, BR_HALL(s4)
    addiu   a3, a3, 0x41
    addiu   t0, s4, BR_HOST
    addiu   t2, s4, BR_NAMES
    lbu     v0, 0(t2)
    bnez    v0, @@host
    lbu     v0, BR_SOS(s4)
    beqz    v0, @@print
    addiu   t2, s4, BR_NAME         ; called from outside the game: who called
    lbu     v0, 0(t2)
    beqz    v0, @@print
    nop
@@host:
    move    t1, t0
    move    t0, a3
    move    a3, a2
    move    a2, t2
    li      v0, FormatWhere
    li      v1, FormatHost
    beql    a1, v0, @@print
    move    a1, v1
    li      a1, FormatHostOn
@@print:
    li      a0, BoardLine
    jal     Sprintf
    nop
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a1 = x, a2 = y, a3 = w, t0 = h): the bar of what is chosen, brown for flares
BoardFill:
    lw      v0, B_TAB(s2)
    li      t1, 0
    li      t2, 112
    xori    v0, v0, TAB_SOS
    li      t3, 58
    bnez    v0, @@fill
    nop
    li      t1, 128
    li      t2, 66
    li      t3, 28
@@fill:
    j       FillRect
    move    a0, s0

; Beside the rows: which part of the list they are
BoardBar:
    addiu   sp, sp, -0x10
    lw      v0, B_COUNT(s2)
    sltiu   v0, v0, BOARD_ROWS + 1
    bnez    v0, @@return
    sw      ra, 0x0C(sp)
    li      a1, BOARD_BAR_X
    li      a2, BOARD_ROW_Y
    li      a3, BOARD_BAR_W
    li      t0, BOARD_BAR_H
    li      t1, 34
    li      t2, 52
    li      t3, 42
    jal     FillRect
    move    a0, s0
    lw      t4, B_COUNT(s2)
    li      v0, BOARD_BAR_H*BOARD_ROWS
    divu    v0, t4
    mflo    t0
    lw      v1, B_FIRST(s2)
    li      v0, BOARD_BAR_H
    mult    v0, v1
    mflo    v0
    divu    v0, t4
    mflo    a2
    addiu   a2, a2, BOARD_ROW_Y
    addiu   v0, t4, -BOARD_ROWS     ; at the end it touches the bottom
    bne     v0, v1, @@place
    li      v0, BOARD_ROW_Y + BOARD_BAR_H
    subu    a2, v0, t0
@@place:
    li      a1, BOARD_BAR_X
    li      a3, BOARD_BAR_W
    li      t1, 118
    li      t2, 186
    li      t3, 96
    lw      v0, B_TAB(s2)
    xori    v0, v0, TAB_SOS
    bnez    v0, @@thumb
    nop
    li      t1, 224
    li      t2, 134
    li      t3, 44
@@thumb:
    jal     FillRect
    move    a0, s0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; s4 = quest, s5 = the row's y: how it stands. While it runs, a bar and a clock
BoardTime:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    jal     BoardState
    nop
    sw      v0, 0x18(sp)
    sw      v1, 0x14(sp)
    li      t0, TextStateRuns
    bne     v0, t0, @@words
    li      a1, DROPS_X + 88
    addiu   a2, s5, 33
    li      a3, 78
    li      t0, 5
    li      t1, 52
    li      t2, 66
    li      t3, 46
    jal     FillRect
    move    a0, s0
    lhu     v0, BR_LEFT(s4)         ; of 50 minutes
    li      v1, 78
    mult    v0, v1
    mflo    v0
    li      v1, 3000
    divu    v0, v1
    mflo    a3
    sltiu   v0, a3, 79
    beqzl   v0, @@bar
    li      a3, 78
@@bar:
    beqz    a3, @@clock
    lhu     v0, BR_LEFT(s4)
    li      t1, 110
    li      t2, 200
    li      t3, 80
    sltiu   v0, v0, 1200
    beqz    v0, @@long
    nop
    li      t1, 235
    li      t2, 140
    li      t3, 40
@@long:
    li      a1, DROPS_X + 88
    addiu   a2, s5, 33
    li      t0, 5
    jal     FillRect
    move    a0, s0
@@clock:
    lhu     v0, BR_LEFT(s4)
    li      v1, 60
    divu    v0, v1
    mflo    t0
    mfhi    t1
    li      a1, DROPS_X + BOARD_LIST_W - 44
    addiu   a2, s5, 29
    li      a3, FormatClock
    jal     BoardText
    lw      t4, 0x14(sp)
    b       @@return
    nop
@@words:
    li      a1, DROPS_X + 88
    addiu   a2, s5, 29
    li      a3, FormatText
    lw      t0, 0x18(sp)
    jal     BoardText
    lw      t4, 0x14(sp)
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Why it cannot be, over the end of the list
BoardNote:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, B_NOTE(s2)
    beqz    v0, @@return
    li      v0, LAYER_HUD + DROPS_LAYER
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER
    sb      v0, FONT_LAYER(s1)
    li      a1, DROPS_X
    li      a2, BOARD_NOTE_Y
    li      a3, BOARD_LIST_W
    jal     BoardBox
    li      t0, 46
    li      a1, DROPS_X + 14
    li      a2, BOARD_NOTE_Y + 9
    lw      a3, B_NOTE(s2)
    jal     BoardText
    li      t4, C_ORANGE
    li      v0, LAYER_HUD + DROPS_LAYER - 1
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER - 1
    sb      v0, FONT_LAYER(s1)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; s4 = quest: v0 = how it stands, v1 = the colour
BoardState:
    lbu     t0, BR_HUNTERS(s4)
    lbu     t1, BR_PLACES(s4)
    lbu     t2, BR_STAGE(s4)
    lhu     t3, BR_LEFT(s4)
    li      v1, C_LIGHT
    li      t4, BOARD_UNKNOWN
    li      v0, TextStateFile
    beq     t2, t4, @@return
    sltu    t0, t0, t1
    li      v0, TextStateFull
    beqz    t0, @@return
    li      v1, C_GREY
    li      v0, TextStateWaits
    beqz    t2, @@return
    li      v1, C_LIGHT
    li      v0, TextStateHunts
    li      t4, NO_TIME
    beq     t3, t4, @@return
    li      v1, C_ORANGE
    li      v0, TextStateLate
    sltiu   t3, t3, BOARD_LATE
    bnez    t3, @@return
    li      v1, C_GREY
    li      v0, TextStateRuns
    li      v1, C_WHITE
@@return:
    jr      ra
    nop

.align 4
Board:          .fill B_BYTES
ScreensRoom:    .word -1                ; where the hunter was in the last frame
BoardStyle:     .word 0, 0, 0
BoardPhases:    .word 0, BoardLeaves, BoardEnters, BoardFinds, BoardJoins
BoardWorlds:    .word TextPublic, TextLowRank, TextHighRank, TextEvents, TextPrivate, TextPrivate
BoardTabs:                              ; name, x, width of the bar
    .word FormatQuests
    .halfword 52, 72
    .word FormatFlares
    .halfword 140, 58
BoardCounts:    .word 0, 0            ; per tab
BoardLapse:     .word 0                 ; seconds since the list came
BoardLooks:     .fill BR_SIZE           ; for BoardMatch
BoardMatched:   .fill BR_SIZE
BoardLine:      .fill 96
BoardWas:       .word 0, 0              ; key, world and hall of the chosen one
BoardUnknown:   .byte 0, 0, 0, 3        ; as in BoardQuests
                .word TextFileQuest - BoardQuests, TextNothingYet - BoardQuests, TextNothingYet - BoardQuests, TextNothingYet - BoardQuests
BoardAny:       .byte 0, 0, 0, 0
                .word TextAnyQuest - BoardQuests, TextNothingYet - BoardQuests, TextNothingYet - BoardQuests, TextNothingYet - BoardQuests
.if BOARD_READ
BoardQuests:    .incbin BOARD_PATH
.align 4
.else
BoardQuests:    .word 0
.endif
BoardList:      .fill (BOARD_MOST + 1)*BR_SIZE   ; one more: where the next one is read
BoardPrefix:    .fill 8
BoardPrefixes:  .asciiz "MHPSP0"
                .asciiz "MHF1X2"
                .asciiz "MHF1X3"
                .asciiz "MHF1X4"
TextPublic:     .asciiz "Public"
TextLowRank:    .asciiz "Low Rank"
TextHighRank:   .asciiz "High Rank"
TextEvents:     .asciiz "Events"
TextPrivate:    .asciiz "Private"
TextFileQuest:    .asciiz "Downloaded Quest"
TextNothingYet: .byte 0
TextAnyQuest:   .asciiz "Any Quest"
FormatQuests:   .asciiz "Quests %d"
FormatFlares:   .asciiz "SOS %d"
FormatHereOn:   .asciiz "You: %s %c, %s"
FormatHereOnly: .asciiz "You: %s %c"
FormatWhereOn:  .asciiz "%s %c, %s"
FormatHost:     .asciiz "%s, %s %c"
FormatHostOn:   .asciiz "%s, %s %c, %s"
FormatClock:    .asciiz "%02d:%02d"
FormatWhere:    .asciiz "%s %c"
FormatPlaces:   .asciiz "%d/%d"
FormatStars:    .ascii "%d"
                .byte 0x81, 0x9A, 0     ; a star
TextStateWaits: .asciiz "Waiting"
TextStateRuns:  .asciiz "Hunting"
TextStateHunts: .asciiz "On the hunt"
TextStateLate:  .asciiz "Last 10 minutes"
TextStateFull:  .asciiz "Full"
TextStateFile:  .asciiz "Download"
TextGoNow:      .asciiz "Join this quest now?"
TextAnswer:     .ascii "Answer this call for help?", 0
TextNoFlares:   .ascii "All is quiet. No hunter", 10, "calls for help right now.", 0
TextFull:       .ascii "The party is full.", 0
TextLate:       .ascii "Under 10 minutes left:", 10, "too late to join.", 0
TextBusy:       .ascii "You already have a quest.", 10, "Cancel it to join another.", 0
TextQuestOver:  .ascii "Too late! This quest is", 10, "already over.", 0
TextBoardWait:  .ascii "Reading the board...", 0
TextNoQuests:   .ascii "The board is empty.", 10, "Post a quest at the", 10, "counter for all to see!", 0
TextNoList:     .ascii "The guild's messenger is", 10, "late. Asking again...", 0
TextNotPublic:  .ascii "This board shows public", 10, "servers only. Yours is", 10, "another one.", 0
TextTravel:     .asciiz "Off to %s, Hall %c!"
TextTravel2:    .ascii "The party is waiting...", 0
TextTravel3:    .ascii "The doors open soon...", 0
KeysBoard:      .asciiz "~B01 Join  ~B02 Drops  ~B00 Back"
KeysAsk:        .asciiz "~B01 Yes  ~B00 No"
KeysAskFar:     .asciiz "~B01 Yes, show me the way  ~B00 No"
KeysEmpty:      .asciiz "~B00 Back"
KeysStop:       .asciiz "~B00 Stop"
.align 4

.include "board_paper.asm"
.include "halls.asm"
