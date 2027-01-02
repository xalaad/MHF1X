; The screen with a quest's rewards: a second row opens the same items as the first, and X sends the chosen one to the item box.
; Triangle sends all, in the menu and among the items. What does not fit stays. The same code runs alone and online: each hunter has an own list.

; The screen's state, in s4 of its input and s0 of its drawing
RW_PAGE         equ 0                   ; u8: 0 the menu, 1 the items, 2 over
RW_ROW          equ 1                   ; u8: 0 take. In the game 1 is the end, and any other number too
RW_STEP         equ 2                   ; u8, among the items: 0 chooses one, then what to give for it
RW_INFO         equ 3                   ; u8: not 0 while an item is explained
RW_TIME         equ 6                   ; s16 frames
RW_FIRST        equ 0xE0F               ; in its first frame
RW_ROW_SEND     equ 1
RW_ROW_END      equ 2
RW_ITEMS        equ 16                  ; on the screen
HUD_REWARDS     equ 0x2B4               ; of the HUD, bits: 4 = the items are open
RW_LINE         equ 16
RW_HINT_Y       equ 136
RW_HINT_H       equ 24
RW_CHOSEN       equ 4                   ; u8, among the items
HUD_REWARD_HELP equ 0x2C8               ; u16: which help the game shows
RW_ALL          equ -1
RW_NO_BOX       equ 5                   ; the first byte of ItemData: what the game never gives as an item

; In place of GetButtons: (save), s4 = state. What we did ourselves the game does not see
RewardButtons:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    jal     GetButtons
    nop
    andi    v0, v0, 0xFFFF
    sw      v0, 0x18(sp)
    lh      v1, RW_TIME(s4)
    li      t0, RW_FIRST
    beq     v1, t0, @@forget
    nop
    beqz    v0, @@look
    nop
@@forget:
    li      t0, RewardSay
    sw      zero, 0(t0)
@@look:
    lbu     t0, RW_PAGE(s4)
    beqz    t0, @@menu
    addiu   t0, t0, -1
    bnez    t0, @@return
    lbu     t0, RW_STEP(s4)
    bnez    t0, @@return
    lbu     t0, RW_ROW(s4)
    li      t1, RW_ROW_SEND
    bne     t0, t1, @@taking
    andi    v1, v0, BUTTON_X
    beqz    v1, @@taking
    nop
    jal     RewardSend
    lbu     a0, RW_CHOSEN(s4)
    b       @@done
    nop
@@taking:
    lbu     t1, RW_INFO(s4)
    bnez    t1, @@return
    andi    v1, v0, BUTTON_TRIANGLE
    bnez    v1, @@send
    nop
    b       @@return
    nop
@@menu:
    andi    v1, v0, BUTTON_TRIANGLE
    bnez    v1, @@send
    lbu     t0, RW_ROW(s4)
    andi    v1, v0, BUTTON_X
    beqz    v1, @@circle
    li      t1, RW_ROW_SEND
    bne     t0, t1, @@return
    lui     v0, hi(HUD_PTR)         ; as the game opens them for its first row
    lw      v0, lo(HUD_PTR)(v0)
    lw      v1, HUD_REWARDS(v0)
    ori     v1, v1, 4
    sw      v1, HUD_REWARDS(v0)
    sh      zero, HUD_REWARD_HELP(v0)
    li      v1, 1
    sb      v1, RW_PAGE(s4)
    sb      zero, RW_STEP(s4)
    sb      zero, RW_INFO(s4)
    jal     MenuSound
    li      a2, SOUND_OK
    b       @@done
    nop
@@circle:                           ; in the game it goes to the last row
    andi    v1, v0, BUTTON_CIRCLE
    beqz    v1, @@return
    li      t1, RW_ROW_END
    beq     t0, t1, @@done
    nop
    sb      t1, RW_ROW(s4)
    jal     MenuSound
    li      a2, 0x17
    b       @@done
    nop
@@send:
    jal     RewardSend
    li      a0, RW_ALL
@@done:
    sw      zero, 0x18(sp)
@@return:
    lw      v0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = which, or RW_ALL), s4 = state
RewardSend:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    sw      s5, 0x18(sp)
    sw      a0, 0x0C(sp)
    lui     v0, hi(SAVE_PTR)
    lw      s0, lo(SAVE_PTR)(v0)
    jal     BoxSlots
    move    a0, s0
    move    s1, v0
    li      v0, BOX_MOST
    sltu    v0, v0, s1
    bnez    v0, @@return
    addiu   s2, s0, SAVE_REWARDS
    lw      v1, 0x0C(sp)
    li      s3, RW_ITEMS
    bltz    v1, @@first
    sll     v0, v1, 2
    addu    s2, s2, v0
    li      s3, 1
@@first:
    li      s5, 0                   ; how many went
    sw      zero, 0x14(sp)          ; and how many did not
@@item:
    lhu     a2, 0(s2)
    beqz    a2, @@next
    lh      a3, 2(s2)
    blez    a3, @@next
    sw      a3, 0x10(sp)
    jal     RewardPut
    nop
    lw      v0, 0x10(sp)
    subu    v0, v0, a3
    lw      v1, 0x14(sp)
    addu    v1, v1, a3
    sw      v1, 0x14(sp)
    beqz    v0, @@next
    addu    s5, s5, v0
    lhu     a1, 0(s2)
    sh      a3, 2(s2)
    bnez    a3, @@known
    nop
    sh      zero, 0(s2)
@@known:
    lui     v0, hi(POUCH_PTR)       ; the game keeps which items the hunter has had
    jal     KnowItem
    lw      a0, lo(POUCH_PTR)(v0)
@@next:
    addiu   s3, s3, -1
    bnez    s3, @@item
    addiu   s2, s2, 4

    li      t0, RewardSay
    lw      v1, 0x14(sp)
    bnez    v1, @@full
    nop
    beqz    s5, @@nothing
    nop
    li      v0, TextRewardSent
    sw      v0, 0(t0)
    sw      s5, 4(t0)
    lw      v0, 0x0C(sp)
    bgez    v0, @@sound
    li      a2, SOUND_ITEM
    ; nothing is left: on to the last row
    li      v0, RW_ROW_END
    sb      v0, RW_ROW(s4)
    sb      zero, RW_PAGE(s4)
    lui     v0, hi(HUD_PTR)
    lw      v0, lo(HUD_PTR)(v0)
    lw      v1, HUD_REWARDS(v0)
    li      t1, -5
    and     v1, v1, t1
    sw      v1, HUD_REWARDS(v0)
    b       @@sound
    li      a2, SOUND_ITEM
@@full:
    li      v0, TextRewardFull
    sw      v0, 0(t0)
    sw      v1, 4(t0)
    bnez    s5, @@sound
    li      a2, SOUND_ITEM
    b       @@sound
    li      a2, SOUND_NO
@@nothing:
    lw      v1, 0x0C(sp)
    bgez    v1, @@sound             ; an empty place
    li      a2, SOUND_NO
    li      v0, TextRewardNone
    sw      v0, 0(t0)
    li      a2, SOUND_NO
@@sound:
    jal     MenuSound
    nop
@@return:
    lw      s5, 0x18(sp)
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a2 = item, a3 = how many), s0 = save, s1 = places in the box: a3 = how many did not fit. First to those that are there
RewardPut:
    sll     v0, a2, 2
    addu    v0, v0, a2
    sll     v0, v0, 2
    li      t0, ItemData
    addu    t0, t0, v0
    lbu     v0, 0(t0)
    li      v1, RW_NO_BOX
    beq     v0, v1, @@return
    lbu     t0, ITEM_STACK(t0)
    move    t3, a2
@@pass:
    addiu   a0, s0, SAVE_BOX
    move    t1, s1
@@place:
    lhu     v0, 0(a0)
    bne     v0, t3, @@next
    li      v1, 0
    beqz    v0, @@space
    nop
    lh      v1, 2(a0)
@@space:
    subu    t2, t0, v1
    blez    t2, @@next
    slt     v0, t2, a3
    bnez    v0, @@part
    nop
    move    t2, a3
@@part:
    addu    v1, v1, t2
    subu    a3, a3, t2
    sh      a2, 0(a0)
    sh      v1, 2(a0)
    blez    a3, @@return
    nop
@@next:
    addiu   t1, t1, -1
    bnez    t1, @@place
    addiu   a0, a0, 4
    bnez    t3, @@pass
    li      t3, 0
@@return:
    jr      ra
    nop

; In place of DrawHallWindow: (hud, window, 0, row, alpha, 4). The window is the caller's copy, of two rows
RewardWindow:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a0, 0x18(sp)
    sw      a1, 0x14(sp)
    sw      a3, 0x10(sp)
    sw      t0, 0x0C(sp)
    lhu     v0, 6(a1)
    addiu   v0, v0, RW_LINE
    sh      v0, 6(a1)
    li      v0, 3
    sh      v0, 0x12(a1)
    lw      v0, 0x14(a1)            ; the ids of its texts
    sw      v0, 0x08(sp)
    lui     v1, hi(QUEST_TEXTS)
    lw      a0, lo(QUEST_TEXTS)(v1)
    jal     GetQuestText
    lhu     a1, 0(v0)
    li      t0, RewardRows
    sw      v0, 0(t0)
    lw      v0, 0x08(sp)
    lui     v1, hi(QUEST_TEXTS)
    lw      a0, lo(QUEST_TEXTS)(v1)
    jal     GetQuestText
    lhu     a1, 2(v0)
    li      v1, RewardRows
    sw      v0, 8(v1)
    lw      a1, 0x14(sp)
    sw      v1, 0x14(a1)
    lw      a0, 0x18(sp)
    li      a2, 0
    lw      a3, 0x10(sp)
    lw      t0, 0x0C(sp)
    jal     DrawHallWindow
    li      t1, 3                   ; the texts themselves
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; In place of DrawBox, for the time that is left: (hud, box, text, alpha). One line lower, with our button and what was done
RewardTime:
    addiu   sp, sp, -0x60
    sw      ra, 0x5C(sp)
    sw      a0, 0x58(sp)
    li      a1, RewardTimeBox
    jal     DrawBox
    nop
    li      t0, RewardSay
    lw      v0, 0(t0)
    bnez    v0, @@box
    nop
    lui     v0, hi(SAVE_PTR)        ; the button only while there is something to send
    lw      v0, lo(SAVE_PTR)(v0)
    addiu   v0, v0, SAVE_REWARDS
    li      v1, RW_ITEMS
@@item:
    lhu     t1, 0(v0)
    bnez    t1, @@box
    addiu   v1, v1, -1
    bnez    v1, @@item
    addiu   v0, v0, 4
    b       @@return
    nop
@@box:
    lw      a0, 0x58(sp)
    li      a1, RewardHintBox
    li      a2, 0
    jal     DrawBox
    li      a3, 0xFF
    lui     v0, hi(FONT_PTR)
    lw      a0, lo(FONT_PTR)(v0)
    li      v0, 16
    sh      v0, FONT_X(a0)
    li      v0, RW_HINT_Y + 6
    sh      v0, FONT_Y(a0)
    li      t0, RewardSay
    lw      a1, 0(t0)
    lw      a2, 4(t0)
    li      v0, TextRewardKey
    movz    a1, v0, a1
    jal     DrawTextCodes
    nop
@@return:
    lw      ra, 0x5C(sp)
    jr      ra
    addiu   sp, sp, 0x60

; In place of the function that draws the items, to choose one: (hud, chosen, 0, a3 not below 0: the pouch has no room for it).
; That does not matter for the item box. s0 = state
RewardGrid:
    lbu     v0, RW_ROW(s0)
    addiu   v0, v0, -RW_ROW_SEND
    li      v1, -1
    j       DrawRewards
    movz    a3, v1, v0

; In place of the function that draws the help below the items: (hud, 6, which). s0 = state
RewardHelp:
    lbu     v0, RW_ROW(s0)
    addiu   v0, v0, -RW_ROW_SEND
    or      v0, v0, a2
    bnez    v0, @@game
    nop
    li      a1, HELP_BOX
    li      a2, TextRewardHelp
    j       DrawBox
    li      a3, 0xFF
@@game:
    lbu     a1, HUD_REWARD_HELP + 2(a0)
    j       DrawHelp
    nop

; In place of MoveRow in the menu: (hud, cursor, buttons)
RewardMove:
    j       MoveRow
    li      a3, 3

.align 4
RewardRows:     .word 0, TextRewardSend, 0
RewardSay:      .word 0, 0              ; what was done last, or 0, and its number
RewardTimeBox:  .halfword 8, 100, 208, 32
                .byte 14, 14, 0, 0
                .halfword 16, 109, 16, 0        ; the game's, 16 lower
RewardHintBox:  .halfword 8, RW_HINT_Y, 208, RW_HINT_H
                .byte 11, 12, 0, 0
                .halfword 16, RW_HINT_Y + 6, 16, 0
TextRewardSend: .asciiz "Send to Item Box"
TextRewardHelp: .ascii "Select an item to send."
                .byte 10, 10
                .asciiz "                            Info"
TextRewardKey:  .asciiz "~B02 Send all to Item Box"
TextRewardSent: .asciiz "Sent to Item Box: %d"
TextRewardFull: .asciiz "Item Box full. Left: %d"
TextRewardNone: .asciiz "Nothing left to send."
.align 4
