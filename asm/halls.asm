; The Felyne beside the quest board, who knows the way to other worlds: a character like the others of the hall, one of those that
; work on the farm. The game does the talk, with its camera; then our window takes the place of the game's.
; What there is in the worlds comes from the online screen (net.asm), which asks the server over a connection of its own: the hall
; stays as it is until the hunter has chosen. The way there is the quest board's. The last row opens the online screen itself.

PEOPLE_TABLE    equ 0x099395C0          ; whose characters are where: those of the hall
PEOPLE_COUNT    equ 0x099395DC          ; u8, how many
PEOPLE_HALL     equ 0x09938F80          ; the game's own
PERSON_SIZE     equ 0x44
PEOPLE_MOST     equ 7
MENU_TALK       equ 0x3A                ; the farm's cats are talked to in this state
MENU_PERSON     equ 0x40                ; u8: who is talked to
PERSON_CAT      equ 0x26                ; the game also takes the look from it: the wild one hides in a barrel
CAT_VOICE       equ 5                   ; the sounds of the characters:
CAT_MEOW        equ 0x0B
TALK            equ 0x6408              ; in the menu, s8 its step: 0 begins, 1 the first text, ...
CameraBack      equ 0x088169EC          ; (camera, 0)

; Cat
CAT_AGAIN       equ 180                     ; frames after a count until the next one
C_COUNT         equ 0
C_ROW           equ 4                   ; the world, or 5: other servers. MoveRow has it behind the count
C_LEVEL         equ 8                   ; 1: its halls, 2: the code of the private world
CAT_CODE        equ 2
C_HALL          equ 12
C_TEXT          equ 16                  ; what is said,
C_SHOWN         equ 20                  ; and so many letters of it, twice
C_NOTE          equ 24                  ; said until a button is pressed, or 0
C_TALK          equ 28                  ; 1: the game's camera has to go back
C_LEADS         equ 32                  ; 1: the cat has shown the online screen
CAT_ROWS        equ 6
CAT_W           equ 236
CAT_SAYS_H      equ 52
CAT_LIST_Y      equ (DROPS_TABS_Y + CAT_SAYS_H + 2)
CAT_LIST_H      equ (DROPS_KEYS_Y - 2 - CAT_LIST_Y)
CAT_ROW_Y       equ (CAT_LIST_Y + 28)
CAT_STEP        equ 21

; Once a frame: the cat is among the people of the hall while it is an online one. s1 = menu, s2 = Board, s3 = scene
HallsPlace:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lui     t0, hi(PEOPLE_TABLE)
    lw      t1, lo(PEOPLE_TABLE)(t0)
    li      t2, CatPeople
    beq     t1, t2, @@placed
    nop
    li      v0, PEOPLE_HALL
    bne     t1, v0, @@return        ; the code of the towns is not there
    nop
    move    a0, t2
    move    a1, v0
    jal     CopyBytes
    li      a2, PEOPLE_MOST*PERSON_SIZE
    lui     t0, hi(PEOPLE_TABLE)
    li      t2, CatPeople
    sw      t2, lo(PEOPLE_TABLE)(t0)
@@placed:
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE_(v0)
    sltu    v0, zero, v0
    addiu   t1, v0, PEOPLE_MOST
    lui     t0, hi(PEOPLE_COUNT)
    sb      t1, lo(PEOPLE_COUNT)(t0)
    li      v1, ROOM_HALL
    li      t1, HallsSign
    mult    v0, v1
    mflo    v0
    sh      v0, 0(t1)
    sw      v0, 0x08(sp)
    li      t1, BoardSign
    sh      v0, 0(t1)
    lw      v0, 0x08(sp)
    beqz    v0, @@return
    lw      v0, B_PHASE(s2)
    bnez    v0, @@return
    lw      v0, 0(s1)
    li      v1, MENU_TALK
    bne     v0, v1, @@return
    lbu     v0, MENU_PERSON(s1)
    li      v1, PERSON_CAT
    bne     v0, v1, @@return
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_ROOM(v0)
    li      v1, ROOM_HALL
    bne     v0, v1, @@return
    li      v0, TALK
    addu    v0, v0, s1
    lb      v1, 0(v0)
    beqz    v1, @@return            ; past 0 it has turned the camera. What it wants to say depends on the hunter's farm
    nop
    jal     CatLoad
    nop
    beqz    v0, @@return
    li      v0, TALK
    addu    v0, v0, s1
    sb      zero, 0(v0)
    li      v0, MENU_BOARD          ; so that BoardRun is called
    sw      v0, 0(s1)
    li      v0, BOARD_CAT
    sw      v0, B_OPEN(s2)
    li      a0, Cat
    li      a1, 0
    jal     ClearBytes
    li      a2, C_LEADS + 4
    li      t0, Cat
    li      v0, 1
    sw      v0, C_TALK(t0)
    li      v0, CAT_ROWS
    sw      v0, C_COUNT(t0)
    jal     CatMeow
    nop
@@return:                           ; the cursor starts at Public. A mark shows where we are
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

CatMeow:
    lui     v0, hi(SOUNDS_PTR)
    lw      a0, lo(SOUNDS_PTR)(v0)
    li      a1, CAT_VOICE
    li      a2, CAT_MEOW
    li      a3, 0
    li      t0, 0
    li      t1, 0
    li      t2, 0
    j       PlaySound
    li      t3, 0

; The online screen's code, which starts asking: v0 = 0 if it cannot be read
CatLoad:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, EventLoaded         ; it takes the quest's place
    sw      zero, 0(v0)
    li      a0, NetPath
    li      a1, 0
    li      a2, NetSize
    li      a3, EventQuest
    jal     ReadDisc
    nop
    beqz    v0, @@return
    nop
    jal     DcacheWritebackAll
    nop
    jal     IcacheInvalidateAll
    nop
    jal     StartNet
    nop
    jal     CatView
    nop
    li      v0, CatKnown
    sw      zero, 0(v0)
    li      v0, 1
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Our own server is the one whose hunters are noted by name
CatView:
    li      v1, Net
    lw      v0, N_MINE(v1)
    jr      ra
    sw      v0, N_VIEW(v1)

; Once a frame while its window is open. s2 = Board, s3 = Cat
CatScreen:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s1, 0x18(sp)
    sw      s3, 0x14(sp)
    sw      s2, 0x10(sp)
    li      s3, Cat
    li      s2, Net
    jal     NetStep
    nop
    jal     CatLive
    nop
    lw      s2, 0x10(sp)
    lui     v0, hi(SAVE_PTR)
    jal     GetButtons
    lw      a0, lo(SAVE_PTR)(v0)
    jal     CatInput
    move    a0, v0
    lw      v0, B_OPEN(s2)
    li      v1, BOARD_CAT
    bne     v0, v1, @@return
    lui     v0, hi(HUD_PTR)
    jal     CatDraw
    lw      a0, lo(HUD_PTR)(v0)
@@return:
    lw      s3, 0x14(sp)
    lw      s1, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The hunters are counted again and again while the window is open. What is shown is the last whole count
CatLive:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s3, 0x08(sp)
    lw      s3, N_MINE(s2)
    li      v0, CatKnown
    lw      v1, 0(v0)
    lbu     t0, SV_STATE(s3)
    xori    t1, t0, ST_DONE
    beqz    t1, @@copy
    nop
    bnez    v1, @@return
    xori    t1, t0, ST_COUNT
    beqz    t1, @@copy              ; the first time one hall after the other
    nop
    li      a0, CatHalls
    li      a1, ASK
    jal     ClearBytes
    li      a2, WORLD_HALLS
    b       @@return
    nop
@@copy:
    li      a0, CatHalls
    addiu   a1, s3, SV_HALLS
    jal     CopyBytes
    li      a2, WORLD_HALLS
    li      a0, CatHunters
    li      a1, Names
    jal     CopyBytes
    li      a2, NAMES_MOST*NAME_SIZE
    lbu     v0, SV_STATE(s3)
    li      v1, ST_DONE
    bne     v0, v1, @@return
    nop
    li      v0, CatKnown
    li      v1, 1
    sw      v1, 0(v0)
    jal     TakesTooLong
    li      a0, CAT_AGAIN
    beqz    v0, @@return
    nop
    jal     ClearNames
    nop
    jal     ResetServer
    nop
@@return:
    lw      s3, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = buttons)
CatInput:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s1, 0x18(sp)
    move    s1, a0
    beqz    s1, @@return
    lw      v0, C_LEVEL(s3)
    li      v1, CAT_CODE
    beq     v0, v1, @@code
    andi    v0, s1, BUTTON_CIRCLE
    sw      zero, C_NOTE(s3)
    bnez    v0, @@back
    andi    v0, s1, BUTTON_TRIANGLE
    bnez    v0, @@again
    lw      v0, C_LEVEL(s3)
    bnez    v0, @@halls
    andi    v0, s1, BUTTON_X
    bnez    v0, @@world
    andi    v0, s1, BUTTON_UP | BUTTON_DOWN
    beqz    v0, @@return
    lui     v0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(v0)
    addiu   a1, s3, C_ROW
    lw      a3, C_COUNT(s3)
    jal     MoveRow
    move    a2, s1
    b       @@return
    nop
@@world:
    lw      v0, C_ROW(s3)
    li      v1, WORLDS
    beq     v0, v1, @@servers
    li      v1, WORLD_PRIVATE       ; the code first
    beq     v0, v1, @@ask_code
    li      v0, 1
    sw      v0, C_LEVEL(s3)
    jal     CatBusiest
    nop
    b       @@sound
    li      a2, SOUND_OK
@@ask_code:
    li      v0, CAT_CODE
    sw      v0, C_LEVEL(s3)
    li      v1, Net
    li      v0, 1
    sw      v0, N_CODE(v1)
    sw      zero, N_LETTER(v1)
    b       @@sound
    li      a2, SOUND_OK
    ; The online screen's own way to change it. Circle leaves it as it is now
@@code:
    sw      v0, 0x14(sp)
    sw      s2, 0x10(sp)
    li      s2, Net
    li      v1, NetWorld            ; that world only while it is asked for
    lbu     v0, 0(v1)
    sw      v0, 0x0C(sp)
    jal     NetInput
    move    a0, s1
    lw      v0, 0x0C(sp)
    li      v1, NetWorld
    sb      v0, 0(v1)
    lw      v0, N_CODE(s2)
    lw      s2, 0x10(sp)
    bnez    v0, @@return
    nop
    jal     CatView                 ; done: its halls are asked for with the new code
    nop
    lw      v0, 0x14(sp)
    sltiu   v0, v0, 1
    sw      v0, C_LEVEL(s3)
    sw      zero, C_HALL(s3)
    b       @@return
    nop
@@servers:
    sw      v0, C_LEADS(s3)
    li      v1, Net
    sw      zero, N_VIEW(v1)
    sw      zero, N_TAB(v1)
    li      v0, BOARD_HALLS
    sw      v0, B_OPEN(s2)
    b       @@sound
    li      a2, SOUND_OK
@@halls:
    lw      v0, C_ROW(s3)
    li      v1, WORLD_PRIVATE
    bne     v0, v1, @@open_halls
    andi    v0, s1, BUTTON_SQUARE
    bnez    v0, @@ask_code
    nop
@@open_halls:
    andi    v0, s1, BUTTON_X
    bnez    v0, @@go
    lw      t0, C_HALL(s3)
    andi    v0, s1, BUTTON_UP
    bnezl   v0, @@move
    addiu   t0, t0, 9
    andi    v0, s1, BUTTON_DOWN
    bnezl   v0, @@move
    addiu   t0, t0, 1
    andi    v0, s1, BUTTON_SIDES
    beqz    v0, @@return
    addiu   t0, t0, 5
@@move:
    li      v0, 10
    divu    t0, v0
    mfhi    t0
    sw      t0, C_HALL(s3)
    b       @@sound
    li      a2, SOUND_TAB
@@again:
    sw      s2, 0x10(sp)
    li      s2, Net
    jal     Refresh
    nop
    lw      s2, 0x10(sp)
    jal     CatView
    nop
    b       @@sound
    li      a2, SOUND_OK
@@back:
    lw      v0, C_LEVEL(s3)
    sw      zero, C_LEVEL(s3)
    bnez    v0, @@sound
    li      a2, SOUND_BACK
    jal     CatEnd
    nop
    li      v0, BOARD_CLOSES
    sw      v0, B_OPEN(s2)
    b       @@sound
    li      a2, SOUND_BACK
@@go:
    jal     CatIsHere
    nop
    li      v1, SayHere
    bnez    v0, @@refuse
    nop
    jal     CatCount
    lw      a0, C_HALL(s3)
    sltiu   v1, v0, FULL
    bnez    v1, @@room
    xori    v0, v0, ASK
    li      v1, SayFull
    bnez    v0, @@refuse
    nop
@@room:
    lui     v0, hi(NETWORK_PTR)     ; not while a quest waits for the hunter
    lw      v0, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE_(v0)
    xori    v0, v0, 2
    li      v1, SayBusy
    bnez    v0, @@refuse
    lw      v1, C_ROW(s3)
    li      v0, NetWorld
    sb      v1, 0(v0)
    sw      v1, B_WORLD(s2)
    lw      v0, C_HALL(s3)
    sw      v0, B_HALL(s2)
    li      v0, -1
    sw      v0, B_MARK(s2)
    sll     a1, v1, 1
    addu    a1, a1, v1
    sll     a1, a1, 1               ; PREFIX_SIZE
    li      v0, Prefixes
    addu    a1, a1, v0
    li      a0, BoardPrefix
    jal     CopyBytes
    li      a2, PREFIX_SIZE
    jal     WriteKeep
    nop
    jal     CatEnd
    nop
    sw      zero, B_OPEN(s2)
    jal     BoardLeave
    nop
    b       @@sound
    li      a2, SOUND_OK
@@refuse:
    sw      v1, C_NOTE(s3)
    li      a2, SOUND_NO
@@sound:
    jal     MenuSound
    nop
@@return:
    lw      s1, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The talk is over: nothing stays open, and the camera goes back
CatEnd:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    li      s2, Net
    jal     CloseAll
    nop
    li      v1, Cat
    lw      v0, C_TALK(v1)
    beqz    v0, @@return
    sw      zero, C_TALK(v1)
    lui     v1, hi(MENU_PTR)
    lw      v1, lo(MENU_PTR)(v1)
    li      v0, 0x14
    sb      v0, 0x21(v1)
    lui     v0, hi(CAMERA_PTR)
    lw      a0, lo(CAMERA_PTR)(v0)
    jal     CameraBack
    li      a1, 0
@@return:
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = hall): v0 = the hunters in it, in the world at the cursor, or ASK
CatCount:
    lw      v0, C_ROW(s3)
    sll     v1, v0, 3
    sll     v0, v0, 1
    addu    v0, v0, v1
    addu    v0, v0, a0
    li      v1, CatHalls
    addu    v0, v0, v1
    jr      ra
    lbu     v0, 0(v0)

; (a0 = world): v0 = the hunters in its halls
CatSum:
    sll     v1, a0, 3
    sll     v0, a0, 1
    addu    v0, v0, v1
    li      v1, CatHalls
    addu    t0, v0, v1
    li      t1, 10
    li      v0, 0
@@hall:
    lbu     v1, 0(t0)
    xori    t2, v1, ASK
    bnezl   t2, @@next
    addu    v0, v0, v1
@@next:
    addiu   t1, t1, -1
    bnez    t1, @@hall
    addiu   t0, t0, 1
    jr      ra
    nop

; v0 = 1: the world and hall at the cursor is the one we are in
CatIsHere:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     BoardHere
    nop
    lw      v1, C_ROW(s3)
    bne     v0, v1, @@no
    nop
    li      t0, HALL_GROUP
    lbu     v0, 7(t0)
    addiu   v0, v0, -0x30
    lw      v1, C_HALL(s3)
    xor     v0, v0, v1
    b       @@return
    sltiu   v0, v0, 1
@@no:
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The cursor of the halls goes to the one with the most hunters that has room
CatBusiest:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, 0
    li      t1, 0
    li      t2, 0
@@hall:
    jal     CatCount
    move    a0, t0
    sltiu   v1, v0, FULL
    beqz    v1, @@next
    sltu    v1, t2, v0
    beqz    v1, @@next
    nop
    move    t2, v0
    move    t1, t0
@@next:
    addiu   t0, t0, 1
    sltiu   v0, t0, 10
    bnez    v0, @@hall
    nop
    sw      t1, C_HALL(s3)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; ---- Drawing. s0 = hud, s1 = font, s2 = Board, s3 = Cat, s4 = row, s5 = y

CatDraw:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    jal     BoardDrawBegin
    nop
    li      a1, DROPS_X
    li      a2, DROPS_TABS_Y
    li      a3, CAT_W
    jal     BoardBox
    li      t0, CAT_SAYS_H
    li      a1, DROPS_X
    li      a2, CAT_LIST_Y
    li      a3, CAT_W
    jal     BoardBox
    li      t0, CAT_LIST_H
    li      a1, DROPS_X
    li      a2, DROPS_KEYS_Y
    li      a3, CAT_W
    jal     BoardBox
    li      t0, 26
    li      a0, 12
    jal     SetTextSize
    li      a1, 15
    jal     CatSays
    nop
    ; The title: the server, or the world
    lw      v0, C_LEVEL(s3)
    bnez    v0, @@world_title
    nop
    li      v0, Net
    lw      v0, N_MINE(v0)
    lw      t0, SV_HOST(v0)
    li      a3, FormatWorldsOn
    b       @@title
    nop
@@world_title:
    li      v1, CAT_CODE
    li      t0, TextYourCode
    li      a3, FormatText
    beq     v0, v1, @@title
    lw      v0, C_ROW(s3)
    li      v1, WORLD_PRIVATE       ; its code is what friends need
    li      t0, NetCode
    li      a3, FormatHallsCode
    beq     v0, v1, @@title
    nop
    sll     v0, v0, 2
    li      t0, CatNames
    addu    t0, t0, v0
    lw      t0, 0(t0)
    li      a3, FormatHallsOf
@@title:
    li      a1, DROPS_X + 14
    li      a2, CAT_LIST_Y + 10
    jal     BoardText
    li      t4, C_YELLOW
    li      a1, DROPS_X + 12
    li      a2, CAT_LIST_Y + 25
    li      a3, CAT_W - 24
    li      t0, 1
    li      t1, 96
    li      t2, 120
    li      t3, 72
    jal     FillRect
    move    a0, s0
    li      s4, 0
    li      s5, CAT_ROW_Y
    lw      v0, C_LEVEL(s3)
    li      v1, CAT_CODE
    beq     v0, v1, @@code
    nop
    bnez    v0, @@hall
    nop
@@row:
    lw      v0, C_ROW(s3)
    bne     v0, s4, @@name
    li      t4, C_LIGHT
    li      a1, DROPS_X + 7
    move    a2, s5
    li      a3, CAT_W - 14
    li      t0, CAT_STEP - 2
    li      t1, 0
    li      t2, 112
    li      t3, 58
    jal     FillRect
    move    a0, s0
    li      t4, C_WHITE
@@name:
    sll     v0, s4, 2
    li      t0, CatNames
    addu    t0, t0, v0
    lw      t0, 0(t0)
    li      a1, DROPS_X + 26
    addiu   a2, s5, 3
    li      a3, FormatText
    jal     BoardText
    nop
    li      v0, WORLDS
    beq     s4, v0, @@rows_done
    nop
    jal     BoardHere               ; the one we are in has a mark
    nop
    bne     v0, s4, @@count
    nop
    jal     CatMark
    li      a1, DROPS_X + 14
@@count:
    jal     CatSum
    move    a0, s4
    move    t0, v0
    li      a1, DROPS_X + CAT_W - 86
    addiu   a2, s5, 3
    li      t4, C_YELLOW
    li      a3, FormatHunter
    li      v1, 1
    beq     t0, v1, @@draw_count
    nop
    li      a3, FormatHunters
@@draw_count:
    bnez    t0, @@some
    nop
    li      a3, TextEmptyWorld
    li      t4, C_GREY
    li      v0, CatKnown
    lw      v0, 0(v0)
    beqzl   v0, @@some
    addiu   a3, a3, TextCounting - TextEmptyWorld
@@some:
    jal     BoardText
    nop
    addiu   s4, s4, 1
    b       @@row
    addiu   s5, s5, CAT_STEP
@@rows_done:
    li      a3, KeysWorlds
    b       @@keys
    nop

    ; The ten halls, in two columns
@@hall:
    li      a1, DROPS_X + 7
    sltiu   v0, s4, 5
    beqzl   v0, @@column
    li      a1, DROPS_X + 7 + 111
@@column:
    sw      a1, 0x10(sp)
    lw      v0, C_HALL(s3)
    bne     v0, s4, @@letter
    li      t4, C_LIGHT
    move    a2, s5
    li      a3, 109
    li      t0, CAT_STEP - 2
    li      t1, 0
    li      t2, 112
    li      t3, 58
    jal     FillRect
    move    a0, s0
    li      t4, C_WHITE
@@letter:
    lw      a1, 0x10(sp)
    addiu   a1, a1, 19
    addiu   a2, s5, 3
    li      a3, FormatHallLetter
    jal     BoardText
    addiu   t0, s4, 0x41
    lw      v0, C_HALL(s3)          ; is it ours?
    sw      v0, 0x14(sp)
    jal     CatIsHere
    sw      s4, C_HALL(s3)
    lw      v1, 0x14(sp)
    beqz    v0, @@number
    sw      v1, C_HALL(s3)
    lw      a1, 0x10(sp)
    jal     CatMark
    addiu   a1, a1, 7
@@number:
    jal     CatCount
    move    a0, s4
    move    t0, v0
    lw      a1, 0x10(sp)
    addiu   a1, a1, 68
    addiu   a2, s5, 3
    li      a3, FormatTen
    li      t4, C_YELLOW
    xori    v0, t0, ASK
    beqzl   v0, @@some_hall
    addiu   a3, a3, TextCounting - FormatTen
    beqzl   t0, @@some_hall
    li      t4, C_GREY
@@some_hall:
    jal     BoardText
    nop
    addiu   s4, s4, 1
    addiu   s5, s5, CAT_STEP
    li      v0, 5
    beql    s4, v0, @@next_hall
    li      s5, CAT_ROW_Y
@@next_hall:
    sltiu   v0, s4, 10
    bnez    v0, @@hall
    nop
    jal     CatWho
    nop
    lw      v0, C_ROW(s3)
    li      v1, WORLD_PRIVATE
    li      a3, KeysCatHalls
    bne     v0, v1, @@keys
    nop
    li      a3, KeysCatPrivate
    b       @@keys
    nop

    ; Five letters, the chosen one lit
@@code:
    li      a0, 24
    jal     SetTextSize
    li      a1, 24
@@code_letter:
    li      v0, 41
    mult    s4, v0
    mflo    a1
    addiu   a1, a1, DROPS_X + 17
    sw      a1, 0x10(sp)
    li      a2, CAT_ROW_Y + 14
    li      a3, 36
    li      t0, 42
    li      t1, 30
    li      t2, 44
    li      v0, Net
    lw      v0, N_LETTER(v0)
    bne     v0, s4, @@plate
    li      t3, 28
    li      t1, 0
    li      t2, 112
    li      t3, 58
@@plate:
    jal     FillRect
    move    a0, s0
    li      v0, NetCode
    addu    v0, v0, s4
    lbu     t0, 0(v0)
    lw      a1, 0x10(sp)
    addiu   a1, a1, 11
    li      a2, CAT_ROW_Y + 23
    li      a3, FormatLetter
    jal     BoardText
    li      t4, C_WHITE
    addiu   s4, s4, 1
    sltiu   v0, s4, CODE_SIZE
    bnez    v0, @@code_letter
    nop
    li      a0, 12
    jal     SetTextSize
    li      a1, 15
    li      a1, DROPS_X + 17
    li      a2, CAT_ROW_Y + 68
    li      a3, TextCodeKeys
    jal     BoardText
    li      t4, C_LIGHT
    li      a3, KeysCatCode
@@keys:
    li      a1, DROPS_X + 14
    li      a2, DROPS_KEYS_Y + 6
    jal     DrawColoured
    li      t4, C_WHITE
    jal     BoardDrawEnd
    nop
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a1 = x), s5 = the row's y: a small green mark, "here"
CatMark:
    addiu   a2, s5, 6
    li      a3, 7
    li      t0, 7
    li      t1, 120
    li      t2, 220
    li      t3, 90
    j       FillRect
    move    a0, s0

; Who is in the hall at the cursor
CatWho:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    lw      v0, C_ROW(s3)
    sll     v1, v0, 3
    sll     v0, v0, 1
    addu    v0, v0, v1
    lw      v1, C_HALL(s3)
    addu    t7, v0, v1              ; as in Names
    li      t0, CatHunters
    li      t1, NAMES_MOST
    li      t2, CatLine
    li      t3, CatLine + 34        ; the letters of a line
    li      t6, 0
@@name:
    lbu     v0, 1(t0)
    beqz    v0, @@done
    lbu     v0, 0(t0)
    bne     v0, t7, @@next
    addiu   t4, t0, 1
    beqz    t6, @@letter
    li      v0, 0x2C                ; ", "
    sb      v0, 0(t2)
    li      v0, 0x20
    sb      v0, 1(t2)
    addiu   t2, t2, 2
@@letter:
    li      t6, 1
    lbu     v0, 0(t4)
    beqz    v0, @@next
    addiu   t4, t4, 1
    sltu    v1, t2, t3
    beqz    v1, @@done
    sb      v0, 0(t2)
    b       @@letter
    addiu   t2, t2, 1
@@next:
    addiu   t1, t1, -1
    bnez    t1, @@name
    addiu   t0, t0, NAME_SIZE
@@done:
    sb      zero, 0(t2)
    beqz    t6, @@return
    li      a1, DROPS_X + 14
    li      a2, CAT_ROW_Y + 5*CAT_STEP + 5
    li      a3, FormatText
    li      t0, CatLine
    jal     BoardText
    li      t4, C_SKY
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; What the cat says, letter by letter
CatSays:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      a1, C_NOTE(s3)
    bnez    a1, @@text
    lw      v0, C_LEVEL(s3)
    li      v1, CAT_CODE
    li      a1, SayCode
    beq     v0, v1, @@text
    nop
    li      a1, SayHalls
    bnez    v0, @@text
    lw      v0, C_ROW(s3)
    sll     v0, v0, 2
    li      a1, CatTexts
    addu    a1, a1, v0
    lw      a1, 0(a1)
@@text:
    lw      v0, C_TEXT(s3)
    beq     v0, a1, @@same
    lw      v0, C_SHOWN(s3)
    sw      a1, C_TEXT(s3)
    li      v0, 0
@@same:
    addiu   v0, v0, 2
    sltiu   v1, v0, 400
    beqzl   v1, @@counted
    li      v0, 400
@@counted:
    sw      v0, C_SHOWN(s3)
    li      a0, CatLine
    li      a2, NetCode
    jal     Sprintf
    nop
    lw      v0, C_SHOWN(s3)
    srl     v0, v0, 1
    li      a0, CatLine
    addu    v0, v0, a0
@@letter:                               ; ends there, if it is not over before
    lbu     v1, 0(a0)
    beqz    v1, @@draw
    nop
    bne     a0, v0, @@letter
    addiu   a0, a0, 1
    sb      zero, -1(a0)
@@draw:
    li      a1, DROPS_X + 14
    li      a2, DROPS_TABS_Y + 10
    li      a3, FormatText
    li      t0, CatLine
    jal     BoardText
    li      t4, C_WHITE
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; ---- The online screen, opened by the cat or for a flare of another server. s2 = Board

HallsScreen:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s1, 0x18(sp)
    lui     v0, hi(MENU_PTR)
    lw      s1, lo(MENU_PTR)(v0)
    lw      v0, B_OPEN(s2)
    li      v1, BOARD_CLOSES
    beq     v0, v1, @@closes
    nop
    jal     NetFrame
    nop
    beqz    v0, @@return
    li      v1, NET_GO
    bne     v0, v1, @@back
    nop
    ; Chosen: the letters of the world are taken once the hall is left
    li      a0, BoardPrefix
    li      a1, HALL_PREFIX
    jal     CopyBytes
    li      a2, 6
    jal     HallsHere
    nop
    sw      v0, 0x14(sp)
    li      a0, HALL_PREFIX
    li      a1, BoardPrefixes
    jal     CopyBytes
    li      a2, 6
    jal     CatEnd
    nop
    lw      v0, 0x14(sp)
    bnez    v0, @@close             ; we are there already
    nop
    sw      zero, B_OPEN(s2)
    li      a0, BoardPrefix
    jal     BoardWorldOf
    nop
    sw      v0, B_WORLD(s2)
    li      v1, NetPicked
    lw      v0, 0(v1)
    sw      v0, B_HALL(s2)
    lw      v0, B_FAR(s2)           ; a flare, or only a hall
    bnez    v0, @@marked
    nop
    li      v0, -1
@@marked:
    sw      v0, B_MARK(s2)
    sw      zero, B_FAR(s2)
    jal     BoardLeave
    nop
    b       @@return
    nop
@@back:
    sw      zero, B_FAR(s2)
    li      v1, Cat
    lw      v0, C_LEADS(v1)
    beqz    v0, @@close
    sw      zero, C_LEADS(v1)
    jal     CatLoad                 ; the cat waits for us
    nop
    beqz    v0, @@close
    li      v0, BOARD_CAT
    b       @@return
    sw      v0, B_OPEN(s2)
@@close:
    li      v0, BOARD_CLOSES
    b       @@return
    sw      v0, B_OPEN(s2)
@@closes:                               ; the buttons also talk to people: they have to be up
    lui     v0, hi(PAD_HELD)
    lw      v0, lo(PAD_HELD)(v0)
    lui     t0, hi(PRESSED)
    lhu     t0, lo(PRESSED)(t0)
    or      v0, v0, t0
    andi    v0, v0, BUTTON_CIRCLE | BUTTON_X
    bnez    v0, @@return
    nop
    sw      zero, B_OPEN(s2)
    sb      zero, MENU_BUSY(s1)
    sw      zero, 0(s1)
@@return:
    lw      s1, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; v0 = 1: the chosen hall (BoardPrefix, NetPicked, HostMine) is the one we are in
HallsHere:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v1, Net
    lw      v0, N_ASKING(v1)        ; PPSSPP was set to another server just now
    bnez    v0, @@no
    nop
    li      v1, Report
    lw      a0, RP_SERVER(v1)
    blez    a0, @@same_server
    nop
.if TEST_SOS == 0
    li      a1, HostMine
    jal     SameText
    nop
    beqz    v0, @@no
    nop
.endif
@@same_server:
    li      a0, HALL_GROUP
    li      a1, BoardPrefix
    jal     CompareBytes
    li      a2, 6
    bnez    v0, @@no
    nop
    li      v1, HALL_GROUP
    lbu     v0, 7(v1)
    addiu   v0, v0, -0x30
    li      v1, NetPicked
    lw      v1, 0(v1)
    xor     v0, v0, v1
    b       @@return
    sltiu   v0, v0, 1
@@no:
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
CatKnown:       .word 0                 ; 1: all halls have been counted once
CatHalls:       .fill WORLD_HALLS
.align 4
CatHunters:     .fill NAMES_MOST*NAME_SIZE
.align 4
Cat:            .fill C_LEADS + 4
CatPeople:      .fill PEOPLE_MOST*PERSON_SIZE
                .halfword PERSON_CAT, 10, CAT_TURN, 0
                .float  CAT_X, CAT_Y, CAT_Z, CAT_SIZE, CAT_SIZE, CAT_SIZE, 1.0
                .word   0, CatPath
                .byte   2, 1
                .fill   22
CatPath:        .float  CAT_X, CAT_Y, CAT_Z
                .word   0, 0xFF, 0, 0, 0, -1, -1
CatNames:       .word TextPublic, TextLowRank, TextHighRank, TextEvents, TextPrivate, TextServers
CatTexts:       .word SayPublic, SayLow, SayHigh, SayEvents, SayPrivate, SayServers
CatLine:        .fill 128
SayPublic:      .ascii "The biggest world, meow! Open to", 10, "everybody, with or without MHF1X.", 0
SayLow:         .ascii "For new hunters: quests of 1 to 3", 10, "stars. Bring Potions, meow!", 0
SayHigh:        .ascii "For veterans: quests of 4 stars and", 10, "up. Mind your tail, meow!", 0
SayEvents:      .ascii "Rare quests with rare rewards.", 10, "Purr-fect for the curious!", 0
SayPrivate:     .ascii "Friends only, meow! They need your", 10, "secret code: %s", 0
SayCode:        .ascii "Choose your secret code, meow. All", 10, "your friends need the same one.", 0
SayServers:     .ascii "Friends on another server? I will", 10, "show you the way, meow!", 0
SayHalls:       .ascii "Which hall shall it be? Hold on", 10, "tight, we leave at once, meow!", 0
SayHere:        .ascii "Meow? You are already here!", 0
SayFull:        .ascii "This hall is full, meow.", 10, "Please choose another one.", 0
SayBusy:        .ascii "You already have a quest, meow.", 10, "Cancel it first, then we travel.", 0
TextServers:    .asciiz "Other Servers"
FormatWorldsOn: .asciiz "Worlds on %s"
FormatHallsOf:  .asciiz "Halls of %s"
FormatHunters:  .asciiz "%d hunters"
FormatHunter:   .asciiz "%d hunter"
FormatHallLetter: .asciiz "Hall %c"
FormatTen:      .asciiz "%d/10"
TextEmptyWorld: .asciiz "Empty"
TextCounting:   .asciiz "..."
KeysWorlds:     .asciiz "~B01 Halls  ~B02 Refresh  ~B00 Leave"
KeysCatPrivate: .asciiz "~B01 Join ~B03 Code ~B00 Back"
KeysCatCode:    .asciiz "~B01 Halls  ~B00 Back"
TextYourCode:   .asciiz "Your private code"
TextCodeKeys:   .ascii "Up, down: letter. Left, right:", 10, "place. Friends enter the same.", 0
FormatHallsCode: .asciiz "Private halls, code %s"
KeysCatHalls:   .asciiz "~B01 Join  ~B02 Refresh  ~B00 Back"
.align 4
