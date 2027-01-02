; The confirm button (OPT_CONFIRM): the ways to confirm.asm, and what has to be near. With O as the confirm button, X and O
; change places where the pad is read, so every menu follows, the game's and ours. The hunter gets them back in their
; places: attacks, rolls and gathering stay. All of it is as in the Japanese game, which has other numbers in each of its
; menus and in the few places of ConfirmChecks.

.org GAPS + 76*512
.area GAP_SIZE
; (v1 = buttons): v1 with X and O in each other's place. Only t8 and t9 are lost
SwapButtons:
    andi    t8, v1, BUTTON_CIRCLE
    sll     t8, t8, 1
    andi    t9, v1, BUTTON_X
    srl     t9, t9, 1
    or      t8, t8, t9
    li      t9, ~(BUTTON_X | BUTTON_CIRCLE)
    and     v1, v1, t9
    jr      ra
    or      v1, v1, t8
ConfirmOn:      .word 0                 ; 1 = they have changed places. Only set by ConfirmPad
.endarea

.org GAPS + 77*512
.area GAP_SIZE
; GiveButtons, with X and O as they are on the pad: (a0 = hunter)
GiveActions:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     GiveButtons
    sw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    lui     v0, hi(ConfirmOn)
    lw      v0, lo(ConfirmOn)(v0)
    beqz    v0, @@return
    li      t0, 6                       ; held, pressed and let go, and the same again as HUNTER_RAW
@@word:
    jal     SwapButtons
    lw      v1, HUNTER_HELD(a0)
    sw      v1, HUNTER_HELD(a0)
    addiu   t0, t0, -1
    bnez    t0, @@word
    addiu   a0, a0, 4
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
.endarea

.org GAPS + 78*512
.area GAP_SIZE
; In place of the call that keeps a button's picture in a text: t1 = which, s3 = the text behind it, fp = its own place there
PictureGate:
    lui     t9, hi(ConfirmOn)
    lw      t9, lo(ConfirmOn)(t9)
    beqz    t9, @@game
    sltiu   t9, t1, 2                   ; 0 = O, 1 = X
    beqz    t9, @@game
    nop
    j       ConfirmPicture
    nop
@@game:
    j       AddPicture
    nop

; In place of the calls that open the PSP's own windows: (a0 = what it shall be)
SaveOpens:
    b       WindowOpens
    ori     t0, zero, StartSaveWindow & 0xFFFF
MessageOpens:
    b       WindowOpens
    ori     t0, zero, StartMessageWindow & 0xFFFF
KeyboardOpens:
    b       WindowOpens
    ori     t0, zero, StartKeyboardWindow & 0xFFFF
NetOpens:
    ori     t0, zero, StartNetWindow & 0xFFFF
WindowOpens:
    lui     v1, hi(ConfirmOn)
    lw      v1, lo(ConfirmOn)(v1)
    sltiu   v1, v1, 1
    sw      v1, 8(a0)                   ; 1 = X confirms
    lui     t1, StartSaveWindow >> 16
    or      t0, t0, t1
    jr      t0
    nop
.endarea
