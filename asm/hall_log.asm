; The lines at the bottom left of a hall: who entered, left, went on a quest or came back. The game's window is 176 x 176 for
; five of them with two rows each. This one is a strip for each of the last three, in a frame that is as large as they need:
; it opens, grows with a new line, whose strip runs in from the left, and folds up at the end. The newest is bright, the others
; grey. The full list in the game's menu stays as it is.

LOG_X           equ 8
LOG_BOTTOM      equ 264
LOG_ROW         equ 15
LOG_MOST        equ 3
LOG_EDGE        equ 8                   ; of the frame
LOG_TEXT        equ 9                   ; in a strip, after its colour
LOG_RUN         equ 24                  ; a draw, by which a new strip gets longer
LOG_RUNS        equ 6                   ; then its text comes
LOG_FOLDS       equ 7                   ; draws at the end
LOG_LEAST       equ 24
LOG_STAYS       equ 3200000             ; the game's 150 draws are 2.5 s in a hall, short for three lines: it waits for so long
LOG_WAITS       equ 60                  ; at so many left
LOG_NEW         equ 200000              ; not drawn for so long: it opens again
HUD_LOG_TIME    equ 0x2CC               ; draws that are left, from 150
HUD_LOG         equ 0x2D4               ; five lines: the name, two bytes a letter,
HUD_LOG_KIND    equ 0x14                ; and 0 entered, 1 went on a quest, 2 came back, 3 left, -1 no line
HUD_LOG_SIZE    equ 0x18
HUD_LOG_LINES   equ 5
HL_LAST         equ 0                   ; when it was drawn last,
HL_W            equ 4                   ; and how large
HL_H            equ 8
HL_OPENS        equ 12                  ; 1: this line opened it, so the others do not move up
HL_SINCE        equ 16                  ; when the newest line came
HL_LINE         equ 20                  ; LOG_MOST times: text, length, kind
HL_SIZE         equ 40
HL_BYTES        equ HL_LINE + LOG_MOST*HL_SIZE

; (a0 = now, a1 = where to): v0 = a third of the way nearer
HallLogEase:
    subu    v0, a1, a0
    bgez    v0, @@up
    li      v1, 3
    addiu   v0, v0, -2
    b       @@step
    nop
@@up:
    addiu   v0, v0, 2
@@step:
    div     v0, v1
    mflo    v0
    jr      ra
    addu    v0, v0, a0

; (a0 = hud), in place of the game's window
HallLog:
    addiu   sp, sp, -0x50
    sw      ra, 0x4C(sp)
    sw      s0, 0x48(sp)
    sw      s1, 0x44(sp)
    sw      s2, 0x40(sp)
    sw      s3, 0x3C(sp)
    sw      s4, 0x38(sp)
    sw      s5, 0x34(sp)
    sw      s6, 0x30(sp)
    jal     BoardDrawBegin
    nop
    ; s3 = how many of them, s2 = the first
    li      t0, 0
    addiu   s2, s0, HUD_LOG
@@count:
    lw      v0, HUD_LOG_KIND(s2)
    bltz    v0, @@counted
    nop
    addiu   t0, t0, 1
    sltiu   v0, t0, HUD_LOG_LINES
    bnez    v0, @@count
    addiu   s2, s2, HUD_LOG_SIZE
@@counted:
    beqz    t0, @@end
    move    s3, t0
    sltiu   v0, t0, LOG_MOST + 1
    beqzl   v0, @@most
    li      s3, LOG_MOST
@@most:
    li      v0, HUD_LOG_SIZE
    mult    s3, v0
    mflo    v0
    subu    s2, s2, v0
    ; their texts, and s6 = the longest
    li      s4, HallLogNow + HL_LINE
    li      s6, 0
    move    s5, s3
@@text:
    move    t1, s4
    li      t2, 9
    move    t0, s2
@@letter:
    lhu     v0, 0(t0)
    beqz    v0, @@named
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
@@named:
    sb      zero, 0(t1)
    subu    v0, t1, s4
    sb      v0, 12(s4)
    lw      v1, HUD_LOG_KIND(s2)
    andi    v1, v1, 3
    sll     v1, v1, 3
    li      t0, HallLogKinds
    addu    v1, v1, t0
    sw      v1, 16(s4)
    lw      t0, 0(v1)
@@more:
    lbu     v1, 0(t0)
    addiu   t0, t0, 1
    bnez    v1, @@more
    addiu   v0, v0, 1               ; with the space between them
    sltu    v1, s6, v0
    bnezl   v1, @@longest
    move    s6, v0
@@longest:
    addiu   s2, s2, HUD_LOG_SIZE
    addiu   s5, s5, -1
    bnez    s5, @@text
    addiu   s4, s4, HL_SIZE
    sll     v0, s6, 2
    sll     v1, s6, 1
    addu    s6, v0, v1              ; 6 a letter
    addiu   s6, s6, LOG_TEXT + 6    ; s6 = a strip's width
    ; the frame
    li      s2, HallLogNow
    jal     SystemTimeLow
    nop
    lw      t3, HUD_LOG_TIME(s0)
    li      t0, 150
    beql    t3, t0, @@came
    sw      v0, HL_SINCE(s2)
@@came:
    sltiu   t0, t3, LOG_WAITS + 1
    beqz    t0, @@stays
    lw      t1, HL_SINCE(s2)
    subu    t1, v0, t1
    li      t2, LOG_STAYS
    sltu    t1, t1, t2
    beqz    t1, @@stays
    li      t0, LOG_WAITS + 1       ; the game takes one away
    sw      t0, HUD_LOG_TIME(s0)
@@stays:
    lw      v1, HL_LAST(s2)
    sw      v0, HL_LAST(s2)
    subu    v0, v0, v1
    li      v1, LOG_NEW
    sltu    v0, v0, v1
    bnez    v0, @@open
    li      v0, LOG_LEAST
    sw      v0, HL_W(s2)
    sw      v0, HL_H(s2)
    li      v0, 1
    b       @@opens
    sw      v0, HL_OPENS(s2)
@@open:
    lw      v0, HUD_LOG_TIME(s0)
    li      v1, 150                 ; a new line while it is open
    beql    v0, v1, @@opens
    sw      zero, HL_OPENS(s2)
@@opens:
    li      v0, LOG_ROW
    mult    s3, v0
    mflo    a1
    addiu   a1, a1, 2*LOG_EDGE - 1
    lw      v0, HUD_LOG_TIME(s0)
    sltiu   v0, v0, LOG_FOLDS + 1
    bnezl   v0, @@folds
    li      a1, LOG_LEAST
@@folds:
    jal     HallLogEase
    lw      a0, HL_H(s2)
    sw      v0, HL_H(s2)
    addiu   a1, s6, 2*LOG_EDGE
    jal     HallLogEase
    lw      a0, HL_W(s2)
    sw      v0, HL_W(s2)
    li      a1, LOG_X
    move    a3, v0
    lw      t0, HL_H(s2)
    li      a2, LOG_BOTTOM
    jal     BoardBox
    subu    a2, a2, t0
    li      a0, 12
    jal     SetTextSize
    li      a1, 12
    ; the strips, the newest first, at the bottom. s5 = draws since it came, s4 = its line, s1 = font, 0x10 = y, 0x14 = which
    li      v0, 150
    lw      s5, HUD_LOG_TIME(s0)
    subu    s5, v0, s5
    addiu   v0, s3, -1
    li      v1, HL_SIZE
    mult    v0, v1
    mflo    v0
    addiu   s4, s2, HL_LINE
    addu    s4, s4, v0
    li      v0, LOG_BOTTOM - LOG_EDGE - LOG_ROW + 1
    sw      v0, 0x10(sp)
    sw      zero, 0x14(sp)
@@line:
    lw      t8, 0x10(sp)
    lw      v0, 0x14(sp)
    beqz    v0, @@place
    nop
    ; the others move up when one is new
    lw      v0, HL_OPENS(s2)
    bnez    v0, @@place
    sll     v1, s5, 1
    addu    v1, v1, s5
    li      v0, LOG_ROW
    subu    v0, v0, v1
    bltzl   v0, @@place
    nop
    addu    t8, t8, v0
@@place:
    sw      t8, 0x18(sp)
    ; only what is inside of the frame
    li      v0, LOG_BOTTOM + LOG_EDGE - 1
    lw      v1, HL_H(s2)
    subu    v0, v0, v1
    slt     v0, t8, v0
    bnez    v0, @@end
    lw      v1, HL_W(s2)
    addiu   v1, v1, -2*LOG_EDGE
    move    a3, s6
    slt     v0, v1, a3
    bnezl   v0, @@width
    move    a3, v1
@@width:
    lw      v0, 0x14(sp)
    bnez    v0, @@long
    addiu   v1, s5, 1
    li      v0, LOG_RUN
    mult    v1, v0
    mflo    v1
    slt     v0, v1, a3
    bnezl   v0, @@long
    move    a3, v1
@@long:
    sw      a3, 0x1C(sp)
    blez    a3, @@next
    move    a0, s0
    li      a1, LOG_X + LOG_EDGE
    lw      a2, 0x18(sp)
    li      t0, LOG_ROW - 1
    li      t1, 14
    li      t2, 46
    jal     FillRect
    li      t3, 40
    lw      v1, 16(s4)
    lbu     t1, 4(v1)
    lbu     t2, 5(v1)
    lbu     t3, 6(v1)
    lw      v0, 0x14(sp)
    beqz    v0, @@bright
    nop
    srl     t1, t1, 1
    srl     t2, t2, 1
    srl     t3, t3, 1
@@bright:
    move    a0, s0
    li      a1, LOG_X + LOG_EDGE
    lw      a2, 0x18(sp)
    li      a3, 3
    jal     FillRect
    li      t0, LOG_ROW - 1
    ; the text, when there is room for it
    lw      v0, 0x1C(sp)
    bne     v0, s6, @@next
    sltiu   v0, s5, LOG_RUNS
    beqz    v0, @@write
    lw      v0, 0x14(sp)
    beqz    v0, @@next
    nop
@@write:
    li      a1, LOG_X + LOG_EDGE + LOG_TEXT
    lw      a2, 0x18(sp)
    addiu   a2, a2, 1
    li      a3, FormatText
    move    t0, s4
    lw      v0, 0x14(sp)
    li      t4, C_WHITE
    bnezl   v0, @@name
    li      t4, C_GREY
@@name:
    jal     BoardText
    nop
    lbu     v0, 12(s4)
    sll     v1, v0, 2
    sll     v0, v0, 1
    addu    a1, v0, v1
    addiu   a1, a1, LOG_X + LOG_EDGE + LOG_TEXT + 6
    lw      a2, 0x18(sp)
    addiu   a2, a2, 1
    li      a3, FormatText
    lw      v1, 16(s4)
    lw      t0, 0(v1)
    lbu     t4, 7(v1)
    lw      v0, 0x14(sp)
    bnezl   v0, @@did
    li      t4, C_GREY
@@did:
    jal     BoardText
    nop
@@next:
    lw      v0, 0x10(sp)
    addiu   v0, v0, -LOG_ROW
    sw      v0, 0x10(sp)
    lw      v0, 0x14(sp)
    addiu   v0, v0, 1
    sw      v0, 0x14(sp)
    bne     v0, s3, @@line
    addiu   s4, s4, -HL_SIZE
@@end:
    jal     BoardDrawEnd
    nop
    lw      s6, 0x30(sp)
    lw      s5, 0x34(sp)
    lw      s4, 0x38(sp)
    lw      s3, 0x3C(sp)
    lw      s2, 0x40(sp)
    lw      s1, 0x44(sp)
    lw      s0, 0x48(sp)
    lw      ra, 0x4C(sp)
    jr      ra
    addiu   sp, sp, 0x50

.align 4
HallLogNow:     .fill HL_BYTES
HallLogKinds:                           ; text, its colour for the strip, its colour for the letters
    .word HallLogIn
    .byte 120, 200, 90, C_GREEN
    .word HallLogQuest
    .byte 240, 150, 50, C_ORANGE
    .word HallLogBack
    .byte 120, 200, 90, C_GREEN
    .word HallLogOut
    .byte 240, 150, 50, C_ORANGE
HallLogIn:      .asciiz "entered the hall"
HallLogQuest:   .asciiz "departed on a quest"
HallLogBack:    .asciiz "is back"
HallLogOut:     .asciiz "left the hall"
.align 4
