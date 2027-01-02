; The confirm button (OPT_CONFIRM), see confirm_gate.asm

; In place of PadSamples: (a0 = room for one sample): v0 as before. PAD_HELD keeps what the menus see, PadSamples wants what
; the pad says. The setting counts from the moment that X and O are both free, or the press that changed it would be one of the other.
ConfirmPad:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     @@held
    sw      a0, 0x08(sp)
    jal     PadSamples
    lw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    blez    v0, @@done
    lui     t0, hi(PAD_HELD)
    lw      t0, lo(PAD_HELD)(t0)
    lw      v1, 4(a0)
    or      t0, t0, v1
    andi    t0, t0, BUTTON_X | BUTTON_CIRCLE
    li      t1, ConfirmOn
    bnez    t0, @@sample
    nop
    li      t2, SettingValues
    lbu     t2, OPT_CONFIRM(t2)
    sltu    t2, zero, t2
    sw      t2, 0(t1)
@@sample:
    lw      t1, 0(t1)
    beqz    t1, @@done
    nop
    jal     SwapButtons
    nop
    sw      v1, 4(a0)
@@done:
    jal     @@held
    nop
    sw      v0, 0x08(sp)
    jal     ConfirmPlaces
    nop
    lw      v0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

@@held:
    lui     t1, hi(ConfirmOn)
    lw      t1, lo(ConfirmOn)(t1)
    beqz    t1, @@return
    lui     t0, hi(PAD_HELD)
    move    t2, ra
    jal     SwapButtons
    lw      v1, lo(PAD_HELD)(t0)
    sw      v1, lo(PAD_HELD)(t0)
    move    ra, t2
@@return:
    jr      ra
    nop

; The places where the Japanese game asks the hunter for the other button than this one, or where its menus do not differ:
; the number in the instruction changes with the setting. Their code comes and goes with towns, hunts and the title, so it is
; looked at in each frame, and nothing is touched unless the very instruction is there.
ConfirmPlaces:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lui     t0, hi(ConfirmOn)
    lw      t0, lo(ConfirmOn)(t0)
    ; The pictures of X and O that are no text, such as on signs and windows: their two places in the game's table
    li      t1, PicturesOn
    lw      v0, 0(t1)
    beq     v0, t0, @@places
    sw      t0, 0(t1)
    li      t1, BUTTON_SPRITES
    addiu   t2, t1, 12
@@record:
    lw      t3, 0(t1)
    lw      t4, 12(t1)
    sw      t4, 0(t1)
    sw      t3, 12(t1)
    addiu   t1, t1, 4
    bne     t1, t2, @@record
    nop
@@places:
    li      t1, ConfirmChecks
    li      t4, 0                       ; 1 = something was changed
@@place:
    lw      t2, 0(t1)
    beqz    t2, @@ended
    lw      t5, 4(t1)                   ; t5 = as it was, v1 = as in the Japanese game
    lw      v1, 8(t1)
    bnez    t0, @@wanted
    lw      t3, 0(t2)
    move    t6, t5
    move    t5, v1
    move    v1, t6
@@wanted:
    bne     t3, t5, @@place
    addiu   t1, t1, 12
    sw      v1, 0(t2)
    b       @@place
    li      t4, 1
@@ended:
    beqz    t4, @@return
    nop
    jal     DcacheWritebackAll
    nop
    jal     IcacheInvalidateAll
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
PicturesOn:     .word 0                 ; 1 = the two pictures have changed places
ConfirmChecks:                          ; where, the instruction there, and the one that it gets
    .word 0x09908744, 0x30634000, 0x30632000    ; talking to somebody in a town
    .word 0x099094CC, 0x3063A000, 0x3063C000    ; its places, such as doors: O or square, in Japan X or square
    .word 0x099061F8, 0x30632000, 0x30634000    ; lowering the binoculars there
    .word 0x098F870C, 0x30422000, 0x30424000    ; the same in a hunt, and one more look that O ends
    .word 0x098F8824, 0x30632000, 0x30634000
    .word 0x09907D28, 0x30634000, 0x30632000    ; taking the meat from the fire, in a town and in a hunt
    .word 0x098F76B8, 0x30634000, 0x30632000
    .word 0x0990DB34, 0x30634000, 0x30632000    ; pulling the fishing rod, at the farm and in a hunt
    .word 0x098FBEA4, 0x30634000, 0x30632000
    .word 0x0990E020, 0x30634000, 0x30632000    ; two more of the hunter's in towns
    .word 0x0990E86C, 0x30624000, 0x30622000
    .word 0x098D5668, 0x30424000, 0x30422000    ; the title's Connect: X stops, O goes back, in Japan too
    .word 0x098D5898, 0x30422000, 0x30424000
    .word 0x098D5920, 0x30422000, 0x30424000
    .word 0x0881E5B4, 0x24070032, 0x24070033    ; pictures that are the same in Japan, so they have to ask for the other one here
    .word 0x0881EF20, 0x24070033, 0x24070032
    .word 0x098D5B10, 0x24070033, 0x24070032
    .word 0x098D5BE4, 0x24070033, 0x24070032
    .word 0x098D5CB8, 0x24070033, 0x24070032
    .word 0x098D613C, 0x24070033, 0x24070032
    .word 0x098D6C44, 0x24070032, 0x24070033
    .word 0

; The picture of X or O in a text, while they have changed places: t1 = 1 or 0. In a list of keys ("~B01 Yes") it changes too. In a sentence
; ("press the ~B00 button to") or before a colon it is mostly about what the hunter does, and stays, but for those in MenuWords,
; whose Japanese texts have the other one.
ConfirmPicture:
    lbu     v0, 0(s3)
    li      v1, 0x3A                    ; colon
    beq     v0, v1, @@stays
    li      v1, 0x20
    bne     v0, v1, @@changes
    lbu     v0, 1(s3)
    addiu   v0, v0, -0x61               ; a small letter
    sltiu   v0, v0, 26
    beqz    v0, @@changes
    nop
    li      t2, MenuWords
@@entry:
    lbu     t3, 0(t2)
    li      v0, 0xFF
    beq     t3, v0, @@stays
    lbu     t4, 1(t2)
    addiu   t2, t2, 2
    li      t6, 0                       ; 0 = the same so far
    bne     t3, t1, @@other
    nop
    beqz    t4, @@compare
    lbu     t5, -1(fp)
    beq     t4, t5, @@compare
    nop
@@other:
    li      t6, 1
@@compare:
    move    t7, s3
@@letter:
    lbu     t3, 0(t2)
    beqz    t3, @@ended
    addiu   t2, t2, 1
    bnez    t6, @@letter
    lbu     t4, 0(t7)
    addiu   t7, t7, 1
    beqzl   t4, @@same
    li      t4, 1                       ; the end of the text
@@same:
    beq     t3, t4, @@letter
    nop
    b       @@letter
    li      t6, 1
@@ended:
    bnez    t6, @@entry
    nop
@@changes:
    xori    t1, t1, 1
@@stays:
    j       AddPicture
    nop

; Sentences that change: 1 = X or 0 = O, the letter before the picture or 0, the text behind it, where 1 is its end
MenuWords:
    .byte 1, 0
    .ascii " button", 1, 0              ; Press the X button
    .byte 1, 0
    .asciiz " button w"                 ; when ready
    .byte 1, 0
    .asciiz " button to r"              ; remove items from the Supply Box
    .byte 1, 0
    .ascii " button", 10, "at", 0      ; take the meat from the fire at the right time
    .byte 1, 0
    .asciiz " button the"               ; moment the bobber sinks
    .byte 0, 0
    .asciiz " button. "                 ; You can enter with the [square] button or the O button.
    .byte 0, 0
    .asciiz " button, y"                ; When you enter with the O button, you will
    .byte 0, 0x20
    .ascii " button.", 1, 0             ; To tackle a Guild Quest with others, use the O button.
    .byte 0xFF
.align 4
