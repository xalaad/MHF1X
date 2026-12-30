; The item box and the equipment box: three pages of 100 places, and one more for each of the two
; books, where the game had one page and two more.
;
; In memory the equipment (6 bytes each) comes right before the items (4 bytes each), 300 of both. The
; items have moved to where the game kept its HUD object, and the HUD object is here now. So the
; equipment can grow over the old place of the items: 500 of both fit exactly.
;
; In the save file nothing moves, so the unmodded game still reads it: a character's first 300 places
; are where they always were, and the other 200 are in bytes that the game leaves empty after them.

; In place of the call that copies the character to the file: (a0 = file, a1 = save + SAVE_SLOT, a2 = size)
SaveBoxes:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    move    s0, a0
    jal     CopyBytes
    move    s1, a1
    lw      v0, SLOT_NAME(s1)
    li      v1, BOX_MARK
    xor     v0, v0, v1
    sw      v0, SLOT_MORE(s0)
    addiu   a0, s0, SLOT_MORE_GEAR
    addiu   a1, s1, SLOT_ITEMS      ; the equipment is there in memory
    jal     CopyBytes
    li      a2, MORE_PLACES*6
    addiu   a0, s0, SLOT_MORE_ITEMS
    addiu   a1, s1, BOX_FROM_SLOT + OLD_PLACES*4
    jal     CopyBytes
    li      a2, MORE_PLACES*4
    addiu   a0, s0, SLOT_ITEMS
    addiu   a1, s1, BOX_FROM_SLOT
    jal     CopyBytes
    li      a2, OLD_PLACES*4
    b       BoxesReturn
    nop

; In place of the call that copies it back: (a0 = save + SAVE_SLOT, a1 = file, a2 = size)
LoadBoxes:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    move    s0, a1
    jal     CopyBytes
    move    s1, a0
    addiu   a0, s1, BOX_FROM_SLOT
    addiu   a1, s0, SLOT_ITEMS
    jal     CopyBytes
    li      a2, OLD_PLACES*4
    lw      v0, SLOT_NAME(s0)
    li      v1, BOX_MARK
    xor     v0, v0, v1
    lw      v1, SLOT_MORE(s0)
    bne     v0, v1, @@none          ; saved without the mod, or of another character
    addiu   a0, s1, SLOT_ITEMS
    addiu   a1, s0, SLOT_MORE_GEAR
    jal     CopyBytes
    li      a2, MORE_PLACES*6
    addiu   a0, s1, BOX_FROM_SLOT + OLD_PLACES*4
    addiu   a1, s0, SLOT_MORE_ITEMS
    jal     CopyBytes
    li      a2, MORE_PLACES*4
    b       BoxesReturn
    nop
@@none:
    li      a1, 0
    jal     ClearBytes
    li      a2, MORE_PLACES*6
    addiu   a0, s1, BOX_FROM_SLOT + OLD_PLACES*4
    li      a1, 0
    jal     ClearBytes
    li      a2, MORE_PLACES*4
BoxesReturn:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; In place of the call that clears the character at the start: (a0 = save + SAVE_SLOT, a1 = 0, a2 = size)
ClearSave:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     ClearBytes
    sw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
    addiu   a0, a0, -SAVE_SLOT
; The end of the function that sets up a new character's cards: (a0 = save)
NewBoxes:
    addiu   a0, a0, SAVE_BOX
    li      a1, 0
    j       ClearBytes
    li      a2, BOX_MOST*4

; Rotate sorts in a list in the menu's object, with room for 300. In place of the call that clears it:
; s0 = where the list is, - SORT_LIST, for the rest of the function.
SortStart:
    li      v0, WeakShown           ; the drawing there has to be read again
    sw      zero, 0(v0)
    li      s0, WeakPicture - SORT_LIST
    addiu   a0, s0, SORT_LIST
    li      a1, 0
    j       ClearBytes
    li      a2, BOX_MOST*6

; As aligned as the game had it
.align 64
                .fill 8
HudObject:      .fill HUD_SIZE
.align 4
