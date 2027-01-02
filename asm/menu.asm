; The START menu with eight rows a page. The game draws its own six and knows which are grey; ours stand below them, on the first
; page: the SOS flares, and the wishlist. The other new rows are free: a row is a number in MenuSlots, and what it says and does is in
; MenuRow and at the end of MenuSteps. The game's cursor stays on one of its rows, on the same page. Who has posted a quest or is in
; one can fire a flare here (report.asm tells the service); in towns it leads to the flares of the others, which are also told there.

; Menu
M_ROW           equ 0                   ; 0 to 7
M_ITEM          equ 4                   ; the game's row when we last looked: it may have been set anew
M_SLOT          equ 8                   ; which of ours is at the cursor, or 0
M_TIME          equ 12                  ; so many frames that is still true
M_HELP          equ 16
M_NEXT          equ 20                  ; to be opened once the menu is closed
M_NEWS          equ 28                  ; 1: a flare that was not told yet, which is heard once it can be seen
M_WAIT          equ 32                  ; frames that M_NEXT still waits
M_PLACE         equ 36                  ; how many are in MenuSeen
M_TOLD          equ 40                  ; flares nobody has looked at yet: those in MenuFlares
M_TURN          equ 44                  ; the one shown now,
M_SINCE         equ 48                  ; and since when
M_BYTES         equ 52
MENU_LINES      equ 8
SLOT_SOS        equ 1
SLOT_WISHES     equ 2
IN_TOWN         equ 3                   ; ScreensOpen: from this menu
SEEN_MOST       equ 32                  ; flares we know. The lowest bit: the hunter has looked at it
NOTICE_TURN     equ 4                   ; seconds for each of several
NOTICE_MOST     equ 12
NL_QUEST        equ 0                   ; in MenuFlares
NL_NAME         equ 4
NL_SIZE         equ (4 + BR_TEXT)
NOTICE_X        equ 8
NOTICE_Y        equ 38                  ; the game's own hint is above, and the board's sign below
NOTICE_LOW      equ 14                  ; the village has two hints at the door of the hall
NOTICE_W        equ 244

; In place of the game's: (a0 = hud, a1 = its row, a2 = buttons). The caller has the buttons in s2 or s1 and looks at them after this
TownMenuMove:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     MenuSteps
    li      a3, 1
    beqz    v0, @@return
    lw      ra, 0x0C(sp)
    move    s2, v1
@@return:
    jr      ra
    addiu   sp, sp, 0x10
QuestMenuMove:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     MenuSteps
    li      a3, 0
    beqz    v0, @@return
    lw      ra, 0x0C(sp)
    move    s1, v1
@@return:
    jr      ra
    addiu   sp, sp, 0x10

; (a0 to a2 as above, a3 = 1 in towns): v0 = 1 if the caller's buttons are to be v1
MenuSteps:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    sw      s4, 0x18(sp)
    sw      s5, 0x14(sp)
    sw      s6, 0x10(sp)
    move    s0, a0
    move    s1, a1
    move    s2, a2
    move    s4, a3
    li      s3, Menu
    lbu     t0, 0(s1)
    li      v0, 6
    divu    t0, v0
    mflo    s5                      ; the page
    mfhi    t1
    lw      s6, M_ROW(s3)
    lw      v0, M_ITEM(s3)
    bne     v0, t0, @@anew
    nop
    jal     MenuSlot
    nop
    bnez    v0, @@known
    nop
@@anew:
    lbu     t0, 0(s1)
    li      v0, 6
    divu    t0, v0
    mfhi    s6
@@known:
    andi    v0, s2, BUTTON_SIDES
    beqz    v0, @@rows
    andi    v0, s2, BUTTON_UP | BUTTON_DOWN
    xori    s5, s5, 1
@@fits:                                 ; the other page may have fewer rows
    jal     MenuThere
    nop
    bnez    v0, @@turned
    li      a2, SOUND_TAB
    b       @@fits
    addiu   s6, s6, -1
@@rows:
    beqz    v0, @@placed
    nop
@@step:
    andi    v0, s2, BUTTON_UP
    li      v1, 1
    bnezl   v0, @@stepped
    li      v1, MENU_LINES - 1
@@stepped:
    addu    s6, s6, v1
    jal     MenuThere
    andi    s6, s6, MENU_LINES - 1
    beqz    v0, @@step
    nop
    li      a2, SOUND_CURSOR
@@turned:
    jal     MenuSound
    nop
@@placed:
    sw      s6, M_ROW(s3)
    ; The game's row: the same one, or its last on this page
    sll     t0, s5, 1
    addu    t0, t0, s5
    sll     t0, t0, 1
    sltiu   v1, s6, 6
    beqzl   v1, @@item
    addiu   t0, t0, 5
    addu    t0, t0, s6
@@item:
    sb      t0, 0(s1)
    sw      t0, M_ITEM(s3)
    jal     MenuSlot
    nop
    sw      v0, M_SLOT(s3)
    li      v1, 3
    sw      v1, M_TIME(s3)
    beqz    v0, @@none
    move    a0, v0
    jal     MenuRow
    move    a1, s4
    sw      t9, M_HELP(s3)
    andi    v0, s2, BUTTON_X
    beqz    v0, @@none
    li      v0, C_GREY
    beq     v1, v0, @@refuse
    lw      v0, M_SLOT(s3)
    li      v1, SLOT_SOS
    bne     v0, v1, @@opens
    nop
    li      v0, Report
    lw      v0, RP_SOS_MODE(v0)
    ; The flare: fire it or take it back
    beqz    v0, @@opens
    nop
    li      v1, Report
    lw      v0, RP_SOS(v1)
    xori    v0, v0, 1
    sw      v0, RP_SOS(v1)
    sw      zero, RP_SOS_FAILED(v1)
    sw      zero, RP_SOS_AT(v1)
    li      v1, BUTTON_CIRCLE       ; the menu closes, a pop-up tells the rest (toast.asm)
    b       @@return
    li      v0, 1
@@opens:
    beqz    s4, @@quest
    lw      v0, M_SLOT(s3)
    sw      v0, M_NEXT(s3)          ; the menu closes first, as with circle
    li      v1, 60
    sw      v1, M_WAIT(s3)
    li      v1, BUTTON_CIRCLE
    b       @@return
    li      v0, 1
@@quest:
    lw      v0, M_SLOT(s3)
    li      v1, SLOT_SOS
    bne     v0, v1, @@lists
    nop
    jal     RejoinGo
    nop
    li      v1, BUTTON_CIRCLE
    b       @@return
    li      v0, 1
@@lists:
    li      a0, 0
    jal     OpenScreens
    li      a1, IN_QUEST
    jal     MenuTab
    nop
    b       @@swallow
    nop
@@refuse:
    li      a2, SOUND_NO
@@sound:
    jal     MenuSound
    nop
@@swallow:
    li      v1, 0
    b       @@return
    li      v0, 1
@@none:
    li      v0, 0
@@return:
    lw      s6, 0x10(sp)
    lw      s5, 0x14(sp)
    lw      s4, 0x18(sp)
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; The wishlist's page of the lists, once they are open
MenuTab:
    li      v0, ScreensOpen
    lw      v0, 0(v0)
    beqz    v0, @@return            ; they could not be read
    nop
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    li      s2, Screens
    jal     SetTab
    li      a0, TAB_WISHES
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
@@return:
    jr      ra
    nop

; s4 = 1 in towns, s5 = page, s6 = row: v0 = which of ours it is, or 0
MenuSlot:
    sll     v0, s4, 1
    addu    v0, v0, s5
    sll     v0, v0, 3
    addu    v0, v0, s6
    li      v1, MenuSlots
    addu    v0, v0, v1
    jr      ra
    lbu     v0, 0(v0)

; The same: v0 = 1 if there is something in that row
MenuThere:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     MenuSlot
    nop
    bnez    v0, @@ours
    move    a0, v0
    ; The game's, all but the empty one in quests
    sltiu   v0, s6, 5
    or      v0, v0, s4
    xori    v1, s5, 1
    or      v0, v0, v1
    sltiu   v1, s6, 6
    b       @@return
    and     v0, v0, v1
@@ours:
    jal     MenuRow
    move    a1, s4
    sltu    v0, zero, v0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = one of ours, a1 = 1 in towns): v0 = its text, 0 = it is not there now; v1 = colour, t9 = the help
MenuRow:
    li      v0, SLOT_SOS
    beq     a0, v0, MenuSos
    li      v1, C_WHITE
    li      v0, RowWishes
    li      t9, HelpWishes
@@return:
    jr      ra
    nop

; The row of the SOS, as MenuRow. RP_SOS_MODE = 1: it fires a flare for our own quest
MenuSos:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    sw      a1, 0x0C(sp)
    li      s0, Report
    sw      zero, RP_SOS_MODE(s0)
    bnez    a1, @@flare
    nop
    li      v1, Rejoin
    lw      v0, RJ_FOUND(v1)
    beqz    v0, @@flare
    li      v1, C_ORANGE
    li      t9, HelpRejoin
    li      v0, TextRejoin
    b       @@return
    nop
@@flare:
    lui     v0, hi(SAVE_PTR)
    lw      s2, lo(SAVE_PTR)(v0)
    li      v1, PingGate
    lw      v0, PG_NETWORK(v1)
    beqz    v0, @@board
    lui     v0, hi(NETWORK_PTR)
    lw      s1, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE_(s1)
    li      v1, 5
    beq     v0, v1, @@inside
    addiu   v0, v0, -3
    sltiu   v0, v0, 2
    beqz    v0, @@board
    nop
    li      v0, RpNow
    lbu     t0, RN_HUNTERS(v0)
    b       @@ours
    lw      t1, RP_PLACES(s0)
@@inside:
    lw      v0, 0x0C(sp)
    bnez    v0, @@board             ; back in town already
    nop
    jal     ReportPresent
    nop
    move    t0, v0
    lw      t1, RP_PLACES(s0)
    beqzl   t1, @@ours
    li      t1, 4
@@ours:
    li      v0, 1
    sw      v0, RP_SOS_MODE(s0)
    li      v1, C_GREY
    lui     v0, hi(HALL_GROUP)
    lbu     v0, lo(HALL_GROUP)(v0)
    li      t2, 0x4D
    li      t9, HelpSosPrivate
    bne     v0, t2, @@fire
    lw      v0, RP_SERVER(s0)
    li      t9, HelpSosServer
    bltz    v0, @@fire
    lw      v0, RP_SECRET(s0)
    li      t9, HelpSosPassword
    bnez    v0, @@fire
    lw      v0, 0x0C(sp)
    bnez    v0, @@in_time
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    beqz    v0, @@in_time
    nop
    lw      v0, QUEST_TIMER(v0)
    li      t2, LATE_CLOSED
    slt     v0, v0, t2
    li      t9, HelpSosLate
    bnez    v0, @@fire
    nop
@@in_time:
    lw      v0, RP_SOS(s0)
    bnez    v0, @@burns
    sltu    v0, t0, t1
    li      t9, HelpSosFull
    beqz    v0, @@fire
    nop
    li      t9, HelpSosFire
    li      v1, C_WHITE
@@fire:
    li      v0, TextSosFire
    b       @@return
    nop
@@burns:
    li      v1, C_ORANGE
    li      t9, HelpSosFailed
    lw      v0, RP_SOS_FAILED(s0)
    bnez    v0, @@end
    lw      v0, RP_SOS_TOLD(s0)
    li      t9, HelpSosBurns
    bnez    v0, @@end
    nop
    li      t9, HelpSosSends
@@end:
    li      v0, TextSosEnd
    b       @@return
    nop
@@board:
    lw      v0, 0x0C(sp)
    bnez    v0, @@town
    li      v1, C_GREY              ; a quest that is not online
    li      t9, HelpSosOffline
    li      v0, TextSosBoard
    b       @@return
    nop
@@town:
    li      v1, C_WHITE
    li      t9, HelpSosBoard
    li      t0, Menu
    lw      a2, M_FLARES(t0)
    li      v0, TextSosBoard
    beqz    a2, @@return
    nop
    li      a0, MenuLine
    li      a1, FormatSosBoard
    jal     Sprintf
    nop
    li      v0, MenuLine
    li      t9, HelpSosBoard
    li      v1, C_ORANGE
@@return:
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; In place of the call that draws the window: (a0 = hud, a1 = window, a2 = title, a3 = row, t0, t1 = 1 in towns). Its rows follow
MenuBox:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s1, 0x28(sp)
    sw      s3, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    sw      s6, 0x18(sp)
    move    s1, a1
    move    s4, t1
    li      s3, Menu
    beqz    s4, @@quest
    lbu     v0, HUD_QUEST_ROW(a0)
    lbu     v0, HUD_TOWN_ROW(a0)
@@quest:
    sltiu   v1, v0, 6
    xori    s5, v1, 1
    lw      v1, M_ITEM(s3)
    bne     v0, v1, @@row           ; the menu has just been opened
    lw      v1, M_SLOT(s3)
    bnezl   v1, @@row
    lw      a3, M_ROW(s3)
@@row:
    li      v0, MENU_LINES
    jal     DrawMenuBox
    sh      v0, MW_ROWS(s1)
    li      v0, 6
    sh      v0, MW_ROWS(s1)
    li      s6, 5
@@line:
    jal     MenuSlot
    nop
    beqz    v0, @@next
    move    a0, v0
    jal     MenuRow
    move    a1, s4
    beqz    v0, @@next
    sw      v0, 0x14(sp)
    lui     v0, hi(FONT_PTR)
    lw      a0, lo(FONT_PTR)(v0)
    jal     SetFontColour
    move    a1, v1
    lui     v0, hi(FONT_PTR)
    lw      a0, lo(FONT_PTR)(v0)
    lh      a1, MW_TEXT_X(s1)
    lhu     v0, MW_STEP(s1)
    mult    v0, s6
    mflo    v0
    lhu     a2, MW_TEXT_Y(s1)
    addu    a2, a2, v0
    li      a3, FormatText
    jal     DrawFontText
    lw      t0, 0x14(sp)
@@next:
    addiu   s6, s6, 1
    sltiu   v0, s6, MENU_LINES
    bnez    v0, @@line
    nop
    lw      s6, 0x18(sp)
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s3, 0x24(sp)
    lw      s1, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; The help below: ours while the cursor is on one of our rows
QuestMenuHelp:
    lui     t0, hi(HUD_PTR)
    lw      t0, lo(HUD_PTR)(t0)
    lbu     v0, HUD_MENU_DEPTH(t0)
    li      v1, REJOIN_DEPTH
    bne     v0, v1, @@list
    li      v0, 400                 ; only the question is to be seen: the caller's window goes below the screen, without a text
    sh      v0, 0x1E(sp)
    li      v0, TextRejoinNone
    jr      ra
    nop
@@list:
    li      t0, Menu
    lw      v0, M_SLOT(t0)
    lw      v1, M_TIME(t0)
    beqz    v0, @@game
    nop
    beqz    v1, @@game
    nop
    jr      ra
    lw      v0, M_HELP(t0)
@@game:
    j       QuestTextHook
    nop
TownMenuHelp:
    li      t0, Menu
    lw      v0, M_SLOT(t0)
    lw      v1, M_TIME(t0)
    beqz    v0, @@game
    nop
    beqz    v1, @@game
    nop
    jr      ra
    lw      v0, M_HELP(t0)
@@game:
    j       TownTextHook
    nop

; Once a frame: opens what was chosen, once the menu is closed. s1 = the menu of the town, s2 = Board
MenuFrame:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, Menu
    lw      v0, M_TIME(t0)
    addiu   v1, v0, -1
    bnezl   v0, @@counted
    sw      v1, M_TIME(t0)
@@counted:
    lw      v1, M_NEXT(t0)
    beqz    v1, @@return
    sw      v1, 0x08(sp)
    lw      v0, M_WAIT(t0)          ; it takes some frames until the hunter is free again
    addiu   v0, v0, -1
    sw      v0, M_WAIT(t0)
    bltzl   v0, @@return
    sw      zero, M_NEXT(t0)
    lui     v0, hi(HUD_PTR)
    lw      v0, lo(HUD_PTR)(v0)
    lbu     v0, HUD_START(v0)
    bnez    v0, @@return
    lw      v0, 0(s1)
    bnez    v0, @@return
    lbu     v0, MENU_BUSY(s1)
    bnez    v0, @@return
    lw      v0, B_PHASE(s2)
    sltiu   v0, v0, 3
    beqz    v0, @@free              ; it only looks for a quest: that can wait no longer
    lw      v0, B_PHASE(s2)
    bnez    v0, @@return
    nop
@@free:
    li      v0, Late
    sw      zero, LT_WANT(v0)
    sw      zero, B_PHASE(s2)
    sw      zero, M_NEXT(t0)
    li      v0, SLOT_SOS
    beq     v1, v0, @@flares
    nop
    li      v0, 1
    sb      v0, MENU_BUSY(s1)
    li      v0, MENU_BOARD          ; so that BoardRun is called
    sw      v0, 0(s1)
    li      v0, BOARD_LISTS
    sw      v0, B_OPEN(s2)
    li      a0, 0
    jal     OpenScreens
    li      a1, IN_TOWN
    jal     MenuTab
    nop
    b       @@return
    nop
@@flares:
    jal     BoardStart
    nop
    jal     BoardStartGame
    nop
    li      v0, TAB_SOS
    sw      v0, B_TAB(s2)
    jal     MenuSound
    li      a2, SOUND_OK
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Our lists in a town, once a frame while they are open. s2 = Board
ListsScreen:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, ScreensOpen
    lw      v0, 0(v0)
    beqz    v0, @@over
    lui     v0, hi(SAVE_PTR)
    jal     GetButtons
    lw      a0, lo(SAVE_PTR)(v0)
    move    a1, v0
    lui     v0, hi(HUD_PTR)
    jal     ScreensInput
    lw      a0, lo(HUD_PTR)(v0)
    li      v0, ScreensOpen
    lw      v0, 0(v0)
    beqz    v0, @@over
    lui     v0, hi(HUD_PTR)
    jal     DrawScreens
    lw      a0, lo(HUD_PTR)(v0)
    b       @@return
    nop
@@over:
    li      v0, BOARD_CLOSES
    sw      v0, B_OPEN(s2)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The screens in the quest's room are over once the hunter is in another place, also if the game took their menu away,
; as when the connection is lost: what they ran may be overwritten by then. s2 = Board
ScreensForget:
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    beqz    v0, @@return
    nop
    li      t0, ScreensRoom
    lbu     v0, SAVE_ROOM(v0)
    lw      v1, 0(t0)
    bne     v0, v1, ScreensClose
    sw      v0, 0(t0)
@@return:
    jr      ra
    nop
ScreensClose:
    sw      zero, B_OPEN(s2)
    sw      zero, B_AUTO(s2)
    sw      zero, B_ASK(s2)
    sw      zero, B_KEYS(s2)
    li      t0, ScreensOpen
    lw      v0, 0(t0)
    li      v1, IN_QUEST            ; quests look after theirs by themselves
    bnel    v0, v1, @@drops
    sw      zero, 0(t0)
@@drops:
    li      t0, DropsOpen
    lw      v0, D_OPEN(t0)
    li      v1, AT_COUNTER
    beql    v0, v1, @@net
    sw      zero, D_OPEN(t0)
@@net:
    li      t0, NetOpen
    sw      zero, 0(t0)
    li      t0, Menu
    sw      zero, M_NEXT(t0)
@@return:
    jr      ra
    nop

; ---- The notice

; A new list from the service: which flares were not there before? They are counted too
MenuNews:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    li      s1, Menu
    sw      zero, M_FLARES(s1)
    sw      zero, M_TOLD(s1)
    sw      zero, M_PLACE(s1)
    li      s0, BoardKept
@@line:
    lbu     v0, 0(s0)
    li      v1, 0x53                ; S. They come first
    bne     v0, v1, @@all
    nop
    ; "S id server hall quest h free 1 seconds name"
    addiu   a0, s0, 2
    li      t0, 0
    li      t1, 8
@@digit:                                ; half of the number is enough
    lbu     v0, 0(a0)
    addiu   v1, v0, -0x57
    sltiu   t2, v0, 0x3A
    bnezl   t2, @@add
    addiu   v1, v0, -0x30
@@add:
    sll     t0, t0, 4
    addu    t0, t0, v1
    addiu   t1, t1, -1
    bnez    t1, @@digit
    addiu   a0, a0, 1
    srl     t0, t0, 1
    sll     t0, t0, 1
    jal     MenuWord
    nop
    jal     MenuWord
    nop
    ; Our own?
    li      v0, Report
    lw      v0, RP_SOS(v0)
    beqz    v0, @@other
    nop
    li      t1, HALL_GROUP
    li      t2, 0
@@hall:
    addu    v0, a0, t2
    lbu     v0, 0(v0)
    addu    v1, t1, t2
    lbu     v1, 0(v1)
    bne     v0, v1, @@other
    addiu   t2, t2, 1
    sltiu   v0, t2, 8
    bnez    v0, @@hall
    nop
    b       @@next
    nop
@@other:
    li      t1, MenuSeen            ; is it known, and was it read?
    li      t2, SEEN_MOST
@@seen:
    lw      v0, 0(t1)
    srl     v1, v0, 1
    sll     v1, v1, 1
    beq     v1, t0, @@count
    andi    v0, v0, 1
    addiu   t2, t2, -1
    bnez    t2, @@seen
    addiu   t1, t1, 4
    li      v0, 1
    sw      v0, M_NEWS(s1)
    lw      v0, M_TOLD(s1)          ; a new one is shown at once
    sw      v0, M_TURN(s1)
    li      v0, 0
@@count:
    lw      v1, M_PLACE(s1)
    sltiu   t1, v1, SEEN_MOST
    beqz    t1, @@next
    nop                             ; one that has ended is forgotten, so it is told again when it goes up again
    sll     t1, v1, 2
    li      t2, MenuSeenNew
    addu    t1, t1, t2
    or      t2, t0, v0
    sw      t2, 0(t1)
    addiu   v1, v1, 1
    sw      v1, M_PLACE(s1)
    lw      v1, M_FLARES(s1)
    addiu   v1, v1, 1
    sw      v1, M_FLARES(s1)
    bnez    v0, @@next
    lw      v0, M_TOLD(s1)
    sltiu   v1, v0, NOTICE_MOST
    beqz    v1, @@next
    addiu   v1, v0, 1
    sw      v1, M_TOLD(s1)
    li      v1, NL_SIZE
    mult    v0, v1
    mflo    v0
    li      t3, MenuFlares
    addu    t3, t3, v0
    jal     MenuWord
    nop
    addiu   a0, a0, -1
    jal     BoardNumber
    li      a1, 10
    sw      v0, NL_QUEST(t3)
    addiu   a0, a0, 1
    jal     MenuWord                ; behind stage, free, counted and seconds
    nop
    jal     MenuWord
    nop
    jal     MenuWord
    nop
    jal     MenuWord
    nop
    jal     BoardCopyName
    addiu   a1, t3, NL_NAME
@@next:
    lbu     v0, 0(s0)
    beqz    v0, @@all
    xori    v0, v0, 0x0A
    bnez    v0, @@next
    addiu   s0, s0, 1
    b       @@line
    nop
@@all:
    li      a0, MenuSeen
    li      a1, MenuSeenNew
    lw      v0, M_PLACE(s1)
    sll     v0, v0, 2
    addu    v1, a1, v0
    sw      zero, 0(v1)
    li      t0, SEEN_MOST
@@keep:
    lw      v0, 0(a1)
    sw      v0, 0(a0)
    beqz    v0, @@kept
    nop
    addiu   a1, a1, 4
@@kept:
    addiu   t0, t0, -1
    bnez    t0, @@keep
    addiu   a0, a0, 4
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The list of flares is on the screen: all of them were looked at. Keeps a0 and a1
MenuRead:
    li      t0, Menu
    sw      zero, M_TOLD(t0)
    sw      zero, M_NEWS(t0)
    li      t0, MenuSeen
    li      t1, SEEN_MOST
@@one:
    lw      v0, 0(t0)
    beqz    v0, @@next
    ori     v0, v0, 1
    sw      v0, 0(t0)
@@next:
    addiu   t1, t1, -1
    bnez    t1, @@one
    addiu   t0, t0, 4
    jr      ra
    nop

; (a0 = in a word of a line): a0 = the next one
MenuWord:
    lbu     v0, 0(a0)
    beqz    v0, @@return
    xori    v0, v0, 0x20
    bnez    v0, MenuWord
    addiu   a0, a0, 1
@@return:
    jr      ra
    nop

; v0 = how many flares are to be told now: none while the hunter has a quest, or does not want it
MenuTold:
    li      v0, SettingValues
    lbu     v0, OPT_NOTICE(v0)
    beqz    v0, @@return
    nop
    li      v1, PingGate
    lw      v1, PG_NETWORK(v1)
    beqz    v1, @@count
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE_(v0)
    sltiu   v0, v0, 3
    beqz    v0, @@return
    nop
@@count:
    li      v0, Menu
    lw      v0, M_FLARES(v0)
@@return:
    jr      ra
    nop

; In place of a call that draws a town's HUD: (a0 = hud). While a flare burns it is told here, one after the other
TownHud:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    jal     DrawTownHud
    move    s0, a0
    lui     v0, hi(MENU_PTR)        ; not over a window
    lw      v0, lo(MENU_PTR)(v0)
    lw      v1, 0(v0)
    lbu     v0, MENU_BUSY(v0)
    or      v0, v0, v1
    lbu     v1, HUD_START(s0)
    or      v0, v0, v1
    sltiu   s3, v0, 1
    li      t0, Board                   ; nor while the quest board is used
    lw      v1, B_PHASE(t0)
    sltiu   v1, v1, 1
    move    a0, s0
    jal     CombineTownDraw
    and     a1, s3, v1
    beqz    s3, @@return
    nop
    jal     ToastDraw
    move    a0, s0
    bnez    v0, @@return
    nop
    li      t0, Board
    lw      v0, B_PHASE(t0)
    bnez    v0, @@return
    nop
    jal     MenuTold
    nop
    li      s2, Menu
    beqz    v0, @@return
    lw      v0, M_TOLD(s2)          ; until the hunter has looked at it in the list
    beqz    v0, @@return
    sw      v0, 0x14(sp)
    lui     v1, hi(FONT_PTR)
    lw      v1, lo(FONT_PTR)(v1)
    beqz    v1, @@return
    nop
    jal     SystemTimeLow
    nop
    lw      v1, M_NEWS(s2)
    beqz    v1, @@turn
    sw      zero, M_NEWS(s2)
    sw      v0, M_SINCE(s2)
    jal     MenuSound
    li      a2, SOUND_ITEM
    b       @@draw
    nop
@@turn:
    lw      v1, M_SINCE(s2)
    subu    v1, v0, v1
    li      t0, NOTICE_TURN*1000000
    sltu    v1, v1, t0
    bnez    v1, @@draw
    lw      v1, M_TURN(s2)
    sw      v0, M_SINCE(s2)
    addiu   v1, v1, 1
    sw      v1, M_TURN(s2)
@@draw:
    lw      v0, M_TURN(s2)
    lw      v1, 0x14(sp)
    sltu    v1, v0, v1
    beqzl   v1, @@first
    li      v0, 0
@@first:
    sw      v0, M_TURN(s2)
    sw      v0, 0x10(sp)
    li      v1, NL_SIZE
    mult    v0, v1
    mflo    v0
    li      s3, MenuFlares
    addu    s3, s3, v0
    jal     BoardDrawBegin
    move    a0, s0
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_ROOM(v0)
    li      s2, NOTICE_Y
    xori    v0, v0, ROOM_VILLAGE
    beqzl   v0, @@place
    addiu   s2, s2, NOTICE_LOW
@@place:
    li      a1, NOTICE_X
    move    a2, s2
    li      a3, NOTICE_W
    jal     BoardBox
    li      t0, 46
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    jal     MenuQuestName
    lw      a0, NL_QUEST(s3)
    move    t0, v0
    lw      v1, 0x14(sp)
    li      a3, FormatNotice
    sltiu   v1, v1, 2
    bnez    v1, @@title
    nop
    lw      a3, 0x14(sp)            ; several: "2/5" before the quest
    li      a0, MenuLine
    li      a1, FormatNoticeOf
    lw      a2, 0x10(sp)
    jal     Sprintf
    addiu   a2, a2, 1
    li      t0, MenuLine
    li      a3, FormatText
@@title:
    li      a1, NOTICE_X + 12
    addiu   a2, s2, 8
    jal     BoardText
    li      t4, C_ORANGE
    li      a1, NOTICE_X + 12
    addiu   a2, s2, 24
    li      a3, FormatNoticeWho
    addiu   t0, s3, NL_NAME
    jal     BoardText
    li      t4, C_LIGHT
    jal     BoardDrawEnd
    nop
@@return:
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = number): v0 = the quest's name
MenuQuestName:
    li      t0, BoardQuests
    lw      t1, 0(t0)
    addiu   t0, t0, 4
@@quest:
    beqz    t1, @@any
    lhu     v0, 0(t0)
    beq     v0, a0, @@found
    addiu   t1, t1, -1
    b       @@quest
    addiu   t0, t0, BQ_SIZE
@@found:
    lw      v0, BQ_NAME(t0)
    li      v1, BoardQuests
    jr      ra
    addu    v0, v0, v1
@@any:
    li      v0, TextAnyQuest
    jr      ra
    nop

.align 4
Menu:           .fill M_BYTES
MenuSeen:       .fill SEEN_MOST*4
MenuSeenNew:    .fill (SEEN_MOST + 1)*4
MenuSlots:                              ; per page and row
    .byte 0, 0, 0, 0, 0, 0, SLOT_SOS, SLOT_WISHES                       ; in quests
    .byte 0, 0, 0, 0, 0, 0, 0, 0
    .byte 0, 0, 0, 0, 0, 0, SLOT_SOS, SLOT_WISHES                       ; in towns
    .byte 0, 0, 0, 0, 0, 0, 0, 0
.align 4
MenuFlares:     .fill NOTICE_MOST*NL_SIZE
MenuLine:       .fill 64
RowWishes:      .asciiz "Wishlist"
HelpWishes:     .ascii "The gear you dream of, and the", 10, "materials you still need.", 0
TextSosBoard:   .asciiz "SOS Flares"
FormatSosBoard: .asciiz "SOS Flares (%d)"
TextSosFire:    .asciiz "Fire SOS Flare"
TextSosEnd:     .asciiz "End SOS Flare"
HelpSosBoard:   .ascii "Hunters in need on every server.", 10, "Answer their call!", 0
HelpSosOffline: .ascii "Only in quests played online,", 10, "from the Gathering Hall.", 0
HelpSosFire:    .ascii "Call hunters from every world", 10, "to your side.", 0
HelpSosSends:   .ascii "Lighting the flare...", 0
HelpSosBurns:   .ascii "Your flare lights up the sky.", 10, "Help may arrive at any moment.", 0
HelpSosFailed:  .ascii "The wind blew out the flare.", 10, "Lighting another one...", 0
HelpSosPrivate: .ascii "A private hall: only friends", 10, "with its code can come.", 0
HelpSosServer:  .ascii "Flares reach public servers only.", 10, "Change your server to use them.", 0
HelpSosPassword: .ascii "This quest has a password,", 10, "so nobody could answer.", 0
HelpSosLate:    .ascii "Under 10 minutes left: too late", 10, "for help to arrive.", 0
HelpSosFull:    .ascii "Your party is full.", 10, "Good hunting!", 0
FormatNotice:   .asciiz "SOS: %s"
FormatNoticeOf: .asciiz "SOS %d/%d: %s"
FormatNoticeWho: .ascii "%s needs help! START: SOS Flares", 0
.align 4
