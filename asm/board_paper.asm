; The quest paper beside the list of the quest board: the game's own, with the game's texts, as at the counter. Its board has the
; function that draws it; that only needs a board with the quest's file, which is read from the disc, and ten texts.

PaperTexts      equ 0x099343C0          ; 10 of them: s16 x, y, then the text
PAPER_TEXT      equ 0x104
PaperType       equ 0x098EF258          ; (0, the quest's header): v0 = its kind
PaperWords      equ 0x098F53B8          ; (board, n): v0 = the quest's own texts: its name, goal, ...
PaperHeader     equ 0x098F5378          ; (board): v0
DrawGameBoard   equ 0x098F5AF8          ; (board)
CopyText        equ 0x088112E8          ; (to, from)
AddText         equ 0x088110C8          ; (to, from)
PAPER_TYPES     equ 0x09935508          ; u16 numbers of texts
PAPER_ZENNY     equ 0x099350E4
PAPER_MINUTES   equ 0x09935104
PAPER_FORMAT_N  equ 0x09934E90
PAPER_FORMAT_T  equ 0x09934E98
PAPER_PLACES    equ 0x089166F4
PAPER_SPECIAL   equ 0x08916820
PAPER_FOOT_1    equ 0x09935434          ; the "1/3" and so on at the bottom
PAPER_FOOT_2    equ 0x0993543A
PAPER_FOOT_3    equ 0x09935448
PAPER_FOOT_X    equ 0x09934E0C
GB_PAGE         equ 7                   ; s8: 0 the poster's conditions, 1 the hunters, 2 the quest; 3 none: only name and frame
GB_FILE         equ 0x0C                ; and 0x10 for quests from others; 0x14 and 0x18: what their addresses count from
PAPER_X         equ 246
PAPER_Y         equ 97
PAPER_VALUE_X   equ 322
PAPER_STEP      equ 17
PAPER_NAME      equ 15
PAPER_PLAIN     equ 0x10000             ; in B_PAPER: a quest without a file
PAPER_STILL     equ 6                   ; frames the cursor rests before the disc is read
C_PAPER         equ 6                   ; the colour of the names on it

; s2 = Board. Before the rest is drawn
BoardPaper:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    lw      v0, B_COUNT(s2)
    beqz    v0, @@return
    nop
    jal     BoardChosen
    nop
    lbu     v1, BR_STAGE(v0)
    li      t0, BOARD_UNKNOWN
    beq     v1, t0, @@plain
    lhu     a0, BR_QUEST(v0)
    beqz    a0, @@plain
    nop
    lw      v1, B_WANT(s2)
    beq     v1, a0, @@same
    sw      a0, B_WANT(s2)
    sw      zero, B_STILL(s2)
@@same:
    lw      v0, B_PAPER(s2)
    bne     v0, a0, @@other
    nop
    li      v1, EventLoaded
    lw      v1, 0(v1)
    beq     v0, v1, @@draw
    nop
@@other:
    lw      v1, B_STILL(s2)
    addiu   v1, v1, 1
    sw      v1, B_STILL(s2)
    sltiu   v1, v1, PAPER_STILL
    beqz    v1, @@read
    nop
    beqz    v0, @@return            ; the last one stays until then
    nop
    li      v1, EventLoaded
    lw      v1, 0(v1)
    beq     v0, v1, @@draw
    nop
    b       @@return
    nop
@@read:
    sw      zero, B_PAPER(s2)
    jal     BoardFile
    nop
    beqz    v0, @@return
    lw      v1, B_WANT(s2)
    sw      v1, B_PAPER(s2)
    jal     PaperFill
    move    a0, v0
    b       @@draw
    nop
@@plain:                                ; no file: its name is all there is
    sw      zero, B_WANT(s2)
    lw      s0, BR_INFO(v0)
    li      a0, PaperTexts + 4
    li      a1, PaperAnyKind
    jal     CopyText
    nop
    move    t0, s0
    jal     BoardInfo
    li      a0, BQ_NAME
    li      a0, PaperTexts + PAPER_TEXT + 4
    jal     CopyText
    move    a1, v0
    li      v0, PAPER_PLAIN
    sw      v0, B_PAPER(s2)
@@draw:
    li      a0, PaperBoard
    li      v0, 8
    sb      v0, 0(a0)
    lw      v1, B_PAGE(s2)
    li      v0, 3
    beqzl   v1, @@page
    li      v0, 2
@@page:
    lw      v1, B_PAPER(s2)
    li      t0, PAPER_PLAIN
    beql    v1, t0, @@plain_page
    li      v0, 3
@@plain_page:
    sb      v0, GB_PAGE(a0)
    lui     t0, hi(PAPER_FOOT_3)    ; the game has this page last
    lhu     v0, lo(PAPER_FOOT_3)(t0)
    sw      v0, 0x0C(sp)
    lui     v1, hi(PAPER_FOOT_1)
    lhu     v1, lo(PAPER_FOOT_1)(v1)
    sh      v1, lo(PAPER_FOOT_3)(t0)
    li      s0, 0                   ; the function goes on with these for a page that it does not know
    li      s1, 0
    sw      s2, 0x10(sp)
    jal     DrawGameBoard
    li      s2, 0
    lw      s2, 0x10(sp)
    lw      v0, 0x0C(sp)
    lui     t0, hi(PAPER_FOOT_3)
    sh      v0, lo(PAPER_FOOT_3)(t0)
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = the quest's file): the texts of the page, as the game's board makes them
PaperFill:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    li      s0, PaperBoard
    sw      a0, GB_FILE(s0)
    sw      a0, GB_FILE+4(s0)
    sw      a0, GB_FILE+8(s0)
    sw      a0, GB_FILE+12(s0)
    lw      v0, B_PAPER(s2)
    sh      v0, GB_QUEST(s0)
    jal     PaperHeader
    move    a0, s0
    move    s1, v0
    jal     PaperType
    move    a1, s1
    seb     v0, v0
    sll     v0, v0, 1
    li      a0, PAPER_TYPES
    jal     PaperWord
    addu    a0, a0, v0
    li      a0, PaperTexts + 4
    jal     CopyText
    move    a1, v0
    move    a0, s0
    jal     PaperWords
    li      a1, 0
    li      a0, PaperTexts + PAPER_TEXT + 4
    jal     CopyText
    move    a1, v0
    li      a0, PaperTexts + 5*PAPER_TEXT + 4
    jal     PaperZenny
    lw      a2, 8(s1)
    li      a0, PaperTexts + 6*PAPER_TEXT + 4
    jal     PaperZenny
    lw      a2, 4(s1)
    li      a0, PAPER_MINUTES
    jal     PaperWord
    nop
    move    a3, v0
    lw      a2, 0x10(s1)
    li      v1, 1800
    div     a2, v1
    mflo    a2
    li      a0, PaperTexts + 7*PAPER_TEXT + 4
    li      a1, PAPER_FORMAT_T
    jal     Sprintf
    nop
    lw      v0, 0x14(s1)
    sll     v0, v0, 1
    li      a0, PAPER_PLACES
    addu    a0, a0, v0
    li      a1, PaperTexts + 8*PAPER_TEXT + 4
    jal     PaperName
    nop
    lbu     v0, 0x1C(s1)
    sltiu   v1, v0, 0x3D
    beqz    v1, @@return
    sll     v0, v0, 1
    li      a0, PAPER_SPECIAL
    addu    a0, a0, v0
    li      a1, PaperTexts + 9*PAPER_TEXT + 4
    jal     PaperName
    nop
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = where the number of a text is): v0 = that text
PaperWord:
    lhu     a1, 0(a0)
    lui     v0, hi(MENU_PTR)
    j       GetLobbyText
    lw      a0, lo(MENU_PTR)(v0)

; (a0 = where the number is, a1 = to)
PaperName:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a1, 0x08(sp)
    lhu     a1, 0(a0)
    lui     v0, hi(SAVE_PTR)
    jal     GetText
    lw      a0, lo(SAVE_PTR)(v0)
    lw      a0, 0x08(sp)
    jal     CopyText
    move    a1, v0
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = to, a2 = how many zenny)
PaperZenny:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    li      a1, PAPER_FORMAT_N
    jal     Sprintf
    nop
    li      a0, PAPER_ZENNY
    jal     PaperWord
    nop
    lw      a0, 0x08(sp)
    jal     AddText
    move    a1, v0
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; What our two pages say. s0 = hud, s1 = font, s2 = Board, s4 = quest, s6 = its texts
PaperPage:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s0, 0x14(sp)
    lw      v0, B_PAPER(s2)
    beqz    v0, @@return
    nop
    li      v1, PAPER_PLAIN
    beq     v0, v1, @@plain
    lw      v0, B_PAGE(s2)
    beqz    v0, @@return
    nop
    li      a0, 16
    jal     SetTextSize
    li      a1, 16
    lw      v0, B_PAGE(s2)
    li      a0, PAPER_FOOT_2
    li      v1, 1
    bne     v0, v1, @@foot
    nop
    b       @@footed
    nop
@@foot:
    li      a0, PAPER_FOOT_3
@@footed:
    jal     PaperWord
    nop
    move    a3, v0
    li      v0, PAPER_FOOT_X
    lhu     a1, 0(v0)
    lhu     a2, 2(v0)
    jal     DrawShadowed
    li      t4, C_PAPER
    li      a0, 13
    jal     SetTextSize
    li      a1, 15
    lw      v0, B_PAGE(s2)
    li      v1, 1
    bne     v0, v1, @@hunt
    nop
    ; The goal and the monsters
    li      a1, PAPER_X
    li      a2, PAPER_Y
    li      a3, PaperGoal
    jal     DrawShadowed
    li      t4, C_PAPER
    move    t0, s6
    jal     BoardInfo
    li      a0, BQ_GOAL
    move    a3, v0
    li      a1, PAPER_X
    li      a2, PAPER_Y + 17
    jal     DrawShadowed
    li      t4, C_WHITE
    li      a1, PAPER_X
    li      a2, PAPER_Y + 56
    li      a3, PaperPrey
    jal     DrawShadowed
    li      t4, C_PAPER
    move    t0, s6
    jal     BoardInfo
    li      a0, BQ_PREY
    lbu     v1, 0(v0)
    bnez    v1, @@prey
    move    a3, v0
    li      a3, PaperNone
@@prey:
    li      a1, PAPER_X
    li      a2, PAPER_Y + 73
    jal     DrawShadowed
    li      t4, C_WHITE
    b       @@return
    nop
@@plain:
    li      a0, 13
    jal     SetTextSize
    li      a1, 15
    ; Where they are, how long, and who
@@hunt:
    li      a3, PaperIn
    jal     PaperLabel
    li      a2, PAPER_Y
    lbu     v0, BR_WORLD(s4)
    sll     v0, v0, 2
    li      t0, BoardWorlds
    addu    t0, t0, v0
    lw      t0, 0(t0)
    lbu     t1, BR_HALL(s4)
    addiu   t1, t1, 0x41
    li      a3, FormatWhere
    jal     PaperValue
    li      a2, PAPER_Y
    li      a3, PaperServer
    jal     PaperLabel
    li      a2, PAPER_Y + PAPER_STEP
    lbu     v0, BR_SOS(s4)
    bnez    v0, @@host
    addiu   a3, s4, BR_HOST
    li      v1, Report
    lw      a3, RP_SERVER(v1)
    bgtz    a3, @@host
    nop
    li      a3, PaperOwn
@@host:
    jal     PaperValue
    li      a2, PAPER_Y + PAPER_STEP
    li      a3, PaperState
    jal     PaperLabel
    li      a2, PAPER_Y + 2*PAPER_STEP
    lbu     v0, BR_STAGE(s4)
    li      v1, 1
    li      a3, PaperWaits
    bne     v0, v1, @@stage
    lhu     v0, BR_LEFT(s4)
    li      a3, PaperHunts
    li      v1, NO_TIME
    beq     v0, v1, @@stage
    li      v1, 60
    divu    v0, v1
    mflo    t0
    mfhi    t1
    li      a3, PaperRuns
@@stage:
    jal     PaperValue
    li      a2, PAPER_Y + 2*PAPER_STEP
    li      s3, PAPER_Y + 3*PAPER_STEP
    lbu     v0, BR_SOS(s4)
    beqz    v0, @@who
    nop
    li      a3, PaperFired
    jal     PaperLabel
    move    a2, s3
    lhu     v0, BR_AGE(s4)
    li      v1, 60
    divu    v0, v1
    mflo    t0
    li      a3, PaperAgo
    jal     PaperValue
    move    a2, s3
    addiu   s3, s3, PAPER_STEP
    ; The hunters, the host first. Who calls for help is orange
@@who:
    li      a3, PaperWho
    jal     PaperLabel
    move    a2, s3
    addiu   s0, s4, BR_NAMES
    lbu     v0, 0(s0)
    bnez    v0, @@hunter
    nop
    lbu     v0, BR_SOS(s4)
    beqz    v0, @@number
    li      t4, C_ORANGE
    addiu   a3, s4, BR_NAME         ; a flare of the website or of MHX: one name
    li      a1, PAPER_VALUE_X
    jal     DrawShadowed
    move    a2, s3
    b       @@return
    nop
@@number:
    lbu     t0, BR_HUNTERS(s4)
    lbu     t1, BR_PLACES(s4)
    li      a3, PaperHunters
    jal     PaperValue
    move    a2, s3
    b       @@return
    nop
@@hunter:
    li      t4, C_WHITE
    lbu     v0, BR_SOS(s4)
    beqz    v0, @@coloured
    move    t1, s0
    addiu   t2, s4, BR_NAME
@@same:
    lbu     v0, 0(t1)
    lbu     v1, 0(t2)
    bne     v0, v1, @@coloured
    addiu   t1, t1, 1
    bnez    v0, @@same
    addiu   t2, t2, 1
    li      t4, C_ORANGE
@@coloured:
    li      a1, PAPER_VALUE_X
    move    a2, s3
    addiu   v0, s4, BR_NAMES
    li      a3, FormatText
    bne     s0, v0, @@write
    move    t0, s0
    li      a3, PaperHost
@@write:
    jal     DrawShadowed
    nop
    addiu   s3, s3, PAPER_NAME
    addiu   s0, s0, BR_HUNTER
    addiu   v0, s4, BR_NAMES + 4*BR_HUNTER
    beq     s0, v0, @@return
    nop
    lbu     v0, 0(s0)
    bnez    v0, @@hunter
    nop
@@return:
    lw      s0, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

PaperLabel:
    li      a1, PAPER_X
    j       DrawShadowed
    li      t4, C_PAPER
PaperValue:
    li      a1, PAPER_VALUE_X
    j       DrawShadowed
    li      t4, C_WHITE

.align 4
PaperBoard:     .fill 0x160
PaperGoal:      .asciiz "Goal:"
PaperPrey:      .asciiz "Large Monsters:"
PaperNone:      .asciiz "None"
PaperIn:        .asciiz "Hall:"
PaperServer:    .asciiz "Server:"
PaperWho:       .asciiz "Hunters:"
PaperState:     .asciiz "Time left:"
PaperHost:      .asciiz "%s (Host)"
PaperFired:     .asciiz "Fired:"
PaperOwn:       .asciiz "Yours"
PaperHunters:   .asciiz "%d of %d"
PaperWaits:     .asciiz "Not started"
PaperHunts:     .asciiz "On the hunt"
PaperRuns:      .asciiz "%02d:%02d"
PaperAgo:       .asciiz "%d min ago"
PaperAnyKind:   .asciiz "Quest"
.align 4
