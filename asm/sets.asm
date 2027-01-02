; Item sets: a row in the menu of the item box, after Combine (box_combine.asm). A set remembers what is in the pouch. Loading
; it puts everything else into the box and takes out what is missing. The sets are in a file of
; their own, so the game's save stays as it is.

SET_TOTAL       equ 5
SET_ITEMS       equ 20              ; as in the pouch: u16 item, s16 how many
SET_BYTES       equ SET_ITEMS*4
SETS_ROW_AT     equ 4               ; from SetsOpen
SETS_MODE_AT    equ 8
SETS_TEXT_AT    equ 12
SETS_CHOOSE     equ 0
SETS_ASK        equ 1
LOAD_DONE       equ 0
LOAD_SHORT      equ 1
LOAD_FULL       equ 2
LOAD_WRONG      equ 3

; In place of the call that moves the cursor of the box's menu: (a0 = hud, a1 = u8 *row, a2 = buttons)
BoxMenuHook:
    li      v0, SetsOpen
    sw      zero, 0(v0)
    li      v0, BoxRowAt
    sw      a1, 0(v0)
    li      t0, BOX_MENU_ROWS + 2*5
    li      a3, 5
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@combine           ; box_combine.asm is not there
    li      v0, TEXT_BOX_COMBINE
    sh      v0, 0(t0)
    addiu   t0, t0, 2
    addiu   a3, a3, 1
@@combine:
    li      v0, SettingValues
    lbu     v0, OPT_SETS(v0)
    beqz    v0, @@sets
    li      v0, TEXT_SETS
    sh      v0, 0(t0)
    addiu   a3, a3, 1
@@sets:
    addiu   v0, a3, -5
    li      v1, BOX_MENU
    sh      a3, 0x12(v1)            ; rows, and the window's height
    sll     v0, v0, 4
    addiu   a3, v0, 122             ; the strip under it moves along
    sh      a3, BOX_KEYS_Y(v1)
    lhu     a3, 0x12(v1)
    addiu   v0, v0, 96
    j       MoveRow
    sh      v0, 6(v1)

; (a0 = texts, a1 = id): the texts of the rows of a window in a town
BoxTextHook:
    li      v0, TEXT_SETS
    beq     a1, v0, @@sets
    li      v0, TEXT_BOX_COMBINE
    bne     a1, v0, @@game
    nop
    li      v0, TextBoxCombine
    jr      ra
    nop
@@sets:
    li      v0, TextSets
    jr      ra
    nop
@@game:
    j       GetLobbyText
    nop

; v0 = 1 if the open row is Combine. Uses only v0 and v1
BoxIsCombine:
    lui     v0, hi(BoxRowAt)
    lw      v0, lo(BoxRowAt)(v0)
    lbu     v0, 0(v0)
    sll     v0, v0, 1
    li      v1, BOX_MENU_ROWS
    addu    v0, v0, v1
    lhu     v0, 0(v0)
    xori    v0, v0, TEXT_BOX_COMBINE
    jr      ra
    sltiu   v0, v0, 1

; Once a frame while a row of ours is open. s2 = menu, s0 = buttons
SetsInput:
    jal     BoxIsCombine
    nop
    beqz    v0, @@sets
    nop
    j       BoxCombineInput
    nop
@@sets:
    addiu   sp, sp, -0x20
    sw      s0, 0x1C(sp)
    sw      s1, 0x18(sp)
    sw      s2, 0x14(sp)
    sw      s3, 0x10(sp)
    lui     v0, hi(HUD_PTR)
    lw      s1, lo(HUD_PTR)(v0)
    lw      v0, HUD_FLAGS(s1)
    li      v1, ~HUD_SHOW_HELP
    and     v0, v0, v1
    sw      v0, HUD_FLAGS(s1)
    li      s2, SetsOpen
    lw      v0, 0(s2)
    bnez    v0, @@open
    li      v0, 1
    sw      v0, 0(s2)
    jal     ReadSets
    sw      zero, SETS_MODE_AT(s2)
    li      v0, TextSetsHelp
    sw      v0, SETS_TEXT_AT(s2)
    b       @@return
    li      v0, 0
@@open:
    lw      v0, SETS_ROW_AT(s2)
    li      v1, SET_BYTES
    mult    v0, v1
    mflo    v0
    li      s3, Sets
    addu    s3, s3, v0              ; the chosen set
    lw      v0, SETS_MODE_AT(s2)
    bnez    v0, @@asked
    nop

    lw      v0, SETS_ROW_AT(s2)
    sw      v0, 0(sp)
    move    a0, s1
    addiu   a1, s2, SETS_ROW_AT
    move    a2, s0
    jal     MoveRow
    li      a3, SET_TOTAL
    lw      v0, SETS_ROW_AT(s2)
    lw      v1, 0(sp)
    beq     v0, v1, @@buttons
    nop
    li      v0, TextSetsHelp
    sw      v0, SETS_TEXT_AT(s2)
    b       @@return
    li      v0, 0
@@buttons:
    andi    v0, s0, BUTTON_CIRCLE
    bnez    v0, @@return            ; the game closes it
    nop
    andi    v0, s0, BUTTON_X
    bnez    v0, @@load
    andi    v0, s0, BUTTON_SQUARE
    beqz    v0, @@return
    li      v0, 0
    lhu     v0, 0(s3)
    beqz    v0, @@register
    li      v0, SETS_ASK
    sw      v0, SETS_MODE_AT(s2)
    li      v0, TextSetsReplace
    li      a2, SOUND_OK
    b       @@say
    nop

@@load:
    lhu     v0, 0(s3)
    li      a2, SOUND_NO
    beqz    v0, @@empty
    nop
    jal     LoadSet
    move    a0, s3
    li      v1, LoadTexts
    sll     t0, v0, 2
    addu    v1, v1, t0
    li      a2, SOUND_ITEM
    slti    t0, v0, LOAD_FULL
    bnezl   t0, @@loaded
    nop
    li      a2, SOUND_NO
@@loaded:
    b       @@say
    lw      v0, 0(v1)
@@empty:
    li      v0, TextSetsEmpty
    b       @@say
    nop

@@asked:
    andi    v0, s0, BUTTON_X
    bnez    v0, @@register
    andi    v0, s0, BUTTON_CIRCLE
    beqz    v0, @@return
    li      v0, 0
    sw      zero, SETS_MODE_AT(s2)
    li      v0, TextSetsHelp
    li      a2, SOUND_BACK
    b       @@say
    nop

@@register:
    sw      zero, SETS_MODE_AT(s2)
    lui     v0, hi(SAVE_PTR)
    lw      t0, lo(SAVE_PTR)(v0)
    addiu   t0, t0, SAVE_POUCH
    move    t1, s3
    li      t2, SET_ITEMS
@@copy:
    lhu     v0, 0(t0)
    lh      v1, 2(t0)
    addiu   t0, t0, 4
    beqz    v0, @@no_item
    addiu   t2, t2, -1
    blez    v1, @@no_item
    nop
    sh      v0, 0(t1)
    sh      v1, 2(t1)
    addiu   t1, t1, 4
@@no_item:
    bnez    t2, @@copy
    addiu   v1, s3, SET_BYTES
@@clear:
    beq     t1, v1, @@write
    nop
    sw      zero, 0(t1)
    b       @@clear
    addiu   t1, t1, 4
@@write:
    jal     WriteSets
    nop
    li      a2, SOUND_ITEM
    beqz    v0, @@say
    nop
    li      v0, TextSetsNoFile
    b       @@say_it
    li      a2, SOUND_NO
@@say:
    bnez    v0, @@say_it
    nop
    li      v0, TextSetsSaved
@@say_it:
    jal     MenuSound
    sw      v0, SETS_TEXT_AT(s2)
    li      v0, 0
@@return:
    lw      s3, 0x10(sp)
    lw      s2, 0x14(sp)
    lw      s1, 0x18(sp)
    lw      s0, 0x1C(sp)
    j       BOX_INPUT_DONE          ; v0 = the buttons left for the game
    addiu   sp, sp, 0x20

; (a0 = set): v0 = LOAD_. Works on copies, and changes the save only if everything has its place.
LoadSet:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    sw      s4, 0x18(sp)
    sw      s5, 0x14(sp)
    sw      s6, 0x10(sp)
    move    s2, a0
    lui     v0, hi(SAVE_PTR)
    lw      s0, lo(SAVE_PTR)(v0)
    jal     BoxSlots
    move    a0, s0
    move    s1, v0
    li      v0, BOX_MOST
    slt     v0, v0, s1
    bnez    v0, @@return
    li      v0, LOAD_WRONG
    li      a0, WeakShown           ; the drawing there has to be read again
    sw      zero, 0(a0)
    li      a0, BoxCopy
    addiu   a1, s0, SAVE_BOX
    jal     CopyBytes
    sll     a2, s1, 2
    li      a0, PouchLeft
    addiu   a1, s0, SAVE_POUCH
    jal     CopyBytes
    li      a2, SET_BYTES
    li      v0, PouchNew
    li      v1, SET_ITEMS
@@clear:
    sw      zero, 0(v0)
    addiu   v1, v1, -1
    bnez    v1, @@clear
    addiu   v0, v0, 4

    ; What the set needs: from the pouch first, then from the box
    li      s3, 0                   ; something is short
    li      s4, PouchNew
    li      s5, SET_ITEMS
@@need:
    lhu     a2, 0(s2)
    beqz    a2, @@next_need
    lh      a3, 2(s2)
    li      a0, PouchLeft
    jal     TakeItems
    li      a1, SET_ITEMS
    move    s6, a3                  ; still needed
    li      a0, BoxCopy
    jal     TakeItems
    move    a1, s1
    lh      v0, 2(s2)
    subu    v0, v0, a3
    blez    v0, @@none
    nop
    sh      a2, 0(s4)
    sh      v0, 2(s4)
    addiu   s4, s4, 4
@@none:
    blez    a3, @@next_need
    nop
    li      s3, LOAD_SHORT
@@next_need:
    addiu   s5, s5, -1
    bnez    s5, @@need
    addiu   s2, s2, 4

    ; The rest of the pouch goes into the box: onto stacks of the same, then into free places
    li      s4, PouchLeft
    li      s5, SET_ITEMS
@@put:
    lhu     a2, 0(s4)
    beqz    a2, @@next_put
    lh      a3, 2(s4)
    blez    a3, @@next_put
    nop
    jal     PutItems
    move    a1, s1
    bgtz    a3, @@return
    li      v0, LOAD_FULL
@@next_put:
    addiu   s5, s5, -1
    bnez    s5, @@put
    addiu   s4, s4, 4

    ; Nothing lost, nothing gained
    addiu   a0, s0, SAVE_POUCH
    li      a1, SET_ITEMS
    li      v0, 0
    jal     SumItems
    li      v1, 0
    addiu   a0, s0, SAVE_BOX
    jal     SumItems
    move    a1, s1
    move    s5, v0
    move    s6, v1
    li      a0, PouchNew
    li      a1, SET_ITEMS
    li      v0, 0
    jal     SumItems
    li      v1, 0
    li      a0, BoxCopy
    jal     SumItems
    move    a1, s1
    bne     v0, s5, @@return
    li      v0, LOAD_WRONG
    bne     v1, s6, @@return
    nop

    addiu   a0, s0, SAVE_POUCH
    li      a1, PouchNew
    jal     CopyBytes
    li      a2, SET_BYTES
    addiu   a0, s0, SAVE_BOX
    li      a1, BoxCopy
    jal     CopyBytes
    sll     a2, s1, 2
    lui     v0, hi(HUNTERS_PTR)
    lw      a0, lo(HUNTERS_PTR)(v0)
    jal     GetHunter
    lbu     a1, SAVE_OWN_PLACE(s0)
    beqz    v0, @@done
    move    s4, v0
    jal     PouchToHunter
    move    a0, s4
    jal     CountHunterItems
    move    a0, s4
@@done:
    move    v0, s3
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

; (a0 = list, a1 = places, a2 = item, a3 = how many): a3 = how many are still needed
TakeItems:
    blez    a1, @@return
    addiu   a1, a1, -1
    blez    a3, @@return
    lhu     v0, 0(a0)
    bne     v0, a2, @@next
    lh      v1, 2(a0)
    blez    v1, @@next
    slt     v0, a3, v1
    beqz    v0, @@all
    subu    v1, v1, a3
    sh      v1, 2(a0)
    jr      ra
    li      a3, 0
@@all:
    lh      v1, 2(a0)
    sw      zero, 0(a0)
    subu    a3, a3, v1
@@next:
    b       TakeItems
    addiu   a0, a0, 4
@@return:
    jr      ra
    nop

; (a1 = places in the box, a2 = item, a3 = how many): a3 = how many did not fit
PutItems:
    sll     v0, a2, 2
    addu    v0, v0, a2
    sll     v0, v0, 2
    li      t0, ItemData
    addu    t0, t0, v0
    lbu     t0, ITEM_STACK(t0)      ; the most in one place
    move    t3, a2                  ; first the places that have some, then the free ones
@@pass:
    li      a0, BoxCopy
    move    t1, a1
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

; (a0 = list, a1 = places, v0, v1 = sums so far): how many, and how many times their number
SumItems:
    lhu     t0, 0(a0)
    lh      t1, 2(a0)
    beqz    t0, @@next
    addiu   a1, a1, -1
    addu    v0, v0, t1
    mult    t0, t0
    mflo    t0
    mult    t0, t1
    mflo    t0
    addu    v1, v1, t0
@@next:
    bnez    a1, SumItems
    addiu   a0, a0, 4
    jr      ra
    nop

; The first time only. Anything the game would not have in one place is left out.
ReadSets:
    li      v1, SetsRead
    lw      v0, 0(v1)
    bnez    v0, @@quick
    li      v0, 1
    sw      v0, 0(v1)
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    li      v0, WeakShown           ; SetsIn is in its place
    sw      zero, 0(v0)
    li      a0, SetsPath
    li      a1, 1
    jal     IoOpen
    li      a2, 0
    bltz    v0, @@return
    move    s0, v0
    move    a0, s0
    li      a1, SetsIn
    jal     IoRead
    li      a2, 4 + SET_TOTAL*SET_BYTES
    sw      v0, 0x10(sp)
    jal     IoClose
    move    a0, s0
    lw      v0, 0x10(sp)
    li      v1, 4 + SET_TOTAL*SET_BYTES
    bne     v0, v1, @@return
    nop
    li      t0, SetsIn
    li      t1, SetsFile
    lw      v0, 0(t0)
    lw      v1, 0(t1)
    bne     v0, v1, @@return
    li      t2, SET_TOTAL
@@set:
    li      t3, SET_ITEMS
    move    t4, t1
@@item:
    lhu     v0, 4(t0)
    lh      v1, 6(t0)
    addiu   t0, t0, 4
    addiu   t5, v0, -1
    sltiu   t5, t5, ITEMS - 1
    beqz    t5, @@skip
    sll     t5, v0, 2
    addu    t5, t5, v0
    sll     t5, t5, 2
    li      t6, ItemData
    addu    t5, t5, t6
    lbu     t5, ITEM_STACK(t5)
    blez    v1, @@skip
    slt     t5, t5, v1
    bnez    t5, @@skip
    nop
    sh      v0, 4(t4)
    sh      v1, 6(t4)
    addiu   t4, t4, 4
@@skip:
    addiu   t3, t3, -1
    bnez    t3, @@item
    nop
    addiu   t2, t2, -1
    bnez    t2, @@set
    addiu   t1, t1, SET_BYTES
@@return:
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    addiu   sp, sp, 0x20
@@quick:
    jr      ra
    nop

; v0 = 0, or something else if the file could not be written
WriteSets:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    li      a0, SetsPath
    li      a1, 0x602               ; write, create, truncate
    jal     IoOpen
    li      a2, 0x1FF
    bltz    v0, @@return
    move    s0, v0
    move    a0, s0
    li      a1, SetsFile
    jal     IoWrite
    li      a2, 4 + SET_TOTAL*SET_BYTES
    addiu   v0, v0, -(4 + SET_TOTAL*SET_BYTES)
    sw      v0, 0x10(sp)
    jal     IoClose
    move    a0, s0
    lw      v0, 0x10(sp)
@@return:
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Once a frame, in the place of the box's own pages
; In the function: s0 = hud, s1 = font, s2 = item of the set, s3 = line, s4 = the set
SetsDraw:
    jal     BoxIsCombine
    nop
    beqz    v0, @@sets
    nop
    j       BoxCombineDraw
    nop
@@sets:
    addiu   sp, sp, -0x40
    sw      s0, 0x3C(sp)
    sw      s1, 0x38(sp)
    sw      s2, 0x34(sp)
    sw      s3, 0x30(sp)
    sw      s4, 0x2C(sp)
    sw      s5, 0x28(sp)
    lui     v0, hi(HUD_PTR)
    lw      s0, lo(HUD_PTR)(v0)
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x20(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x24(sp)

    ; The sets
    li      a1, SetsWindow
    li      a2, TextSets
    li      v0, SetsOpen
    lw      a3, SETS_ROW_AT(v0)
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      s3, 0
    li      s4, Sets
@@row:
    li      v0, SETS_STEP
    mult    v0, s3
    mflo    v0
    addiu   s5, v0, SETS_Y          ; y
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    li      a1, SETS_X
    move    a2, s5
    li      a3, FormatSet
    addiu   t0, s3, 1
    jal     DrawText
    move    a0, s1
    move    v1, s4                  ; its number of items
    li      t0, 0
@@count:
    lhu     v0, 0(v1)
    beqz    v0, @@counted
    addiu   v1, v1, 4
    addiu   t0, t0, 1
    sltiu   v0, t0, SET_ITEMS
    bnez    v0, @@count
    nop
@@counted:
    li      a3, FormatSetItems
    li      v0, C_YELLOW
    bnez    t0, @@filled
    nop
    li      a3, TextNoItems
    li      v0, C_GREY
@@filled:
    sb      v0, FONT_STYLE+2(s1)
    li      a1, SETS_X + 56
    move    a2, s5
    jal     DrawText
    move    a0, s1
    addiu   s4, s4, SET_BYTES
    addiu   s3, s3, 1
    slti    v0, s3, SET_TOTAL
    bnez    v0, @@row
    nop

    ; What is in the chosen one
    li      v0, SetsOpen
    lw      v0, SETS_ROW_AT(v0)
    addiu   a2, v0, 1
    li      v1, SET_BYTES
    mult    v0, v1
    mflo    v0
    li      s4, Sets
    addu    s4, s4, v0
    li      a1, FormatSet
    jal     Sprintf
    addiu   a0, sp, 0x10
    li      a1, SetItemsWindow
    addiu   a2, sp, 0x10
    li      a3, -1
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    li      s3, 0
    move    s2, s4
@@item:
    lhu     v0, 0(s2)
    beqz    v0, @@items_done
    nop
    jal     HowManyHere
    nop
    move    s5, v0                  ; of these are here
    lh      v1, 2(s2)
    slt     v0, s5, v1
    li      v1, C_WHITE
    beqz    v0, @@colour
    nop
    li      v1, C_RED
@@colour:
    sb      v1, FONT_STYLE+2(s1)
    lui     v0, hi(SAVE_PTR)
    lw      a0, lo(SAVE_PTR)(v0)
    jal     GetItemName
    lhu     a1, 0(s2)
    move    t0, v0
    li      a3, FormatText
    jal     SetItemPlace
    nop
    jal     DrawText
    move    a0, s1
    lh      t0, 2(s2)
    move    t1, t0
    li      a3, FormatSetMany
    slt     v0, s5, t0
    beqz    v0, @@many
    nop
    move    t0, s5
    li      a3, FormatSetShort
@@many:
    jal     SetItemPlace
    nop
    addiu   a1, a1, SET_MANY_DX
    jal     DrawText
    move    a0, s1
    addiu   s3, s3, 1
    slti    v0, s3, SET_ITEMS
    bnez    v0, @@item
    addiu   s2, s2, 4
@@items_done:
    bnez    s3, @@help
    li      v0, C_GREY
    sb      v0, FONT_STYLE+2(s1)
    li      a1, SET_ITEMS_X
    li      a2, SET_ITEMS_Y
    li      a3, TextSetNothing
    jal     DrawText
    move    a0, s1

@@help:
    li      a1, SETS_HELP_X
    li      a2, SETS_HELP_Y
    li      a3, SETS_HELP_W
    li      t0, SETS_HELP_H
    li      t1, 0xFF
    jal     DrawCardBox
    move    a0, s0
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      a1, SETS_HELP_X + 10
    li      a2, SETS_HELP_Y + 8
    li      v0, SetsOpen
    lw      a3, SETS_TEXT_AT(v0)
    jal     DrawColoured
    li      t4, C_WHITE
    li      a1, SETS_HELP_X + 10
    li      a2, SETS_HELP_Y + 26
    li      v0, SetsOpen
    lw      v0, SETS_MODE_AT(v0)
    li      a3, TextSetsKeys
    beqz    v0, @@keys
    nop
    li      a3, TextSetsAskKeys
@@keys:
    jal     DrawColoured
    li      t4, C_WHITE

    lw      v0, 0x20(sp)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 0x24(sp)
    sb      v0, FONT_LINE(s1)
    lw      s5, 0x28(sp)
    lw      s4, 0x2C(sp)
    lw      s3, 0x30(sp)
    lw      s2, 0x34(sp)
    lw      s1, 0x38(sp)
    lw      s0, 0x3C(sp)
    j       BOX_DRAW_DONE
    addiu   sp, sp, 0x40

; s3 = number of the item: a1 = x, a2 = y, in two columns of ten
SetItemPlace:
    li      a1, SET_ITEMS_X
    slti    v0, s3, 10
    bnez    v0, @@row
    move    v1, s3
    addiu   v1, v1, -10
    li      a1, SET_ITEMS_X + SET_COLUMN
@@row:
    li      a2, SET_ITEMS_STEP
    mult    v1, a2
    mflo    a2
    jr      ra
    addiu   a2, a2, SET_ITEMS_Y

; s2 = item of the set, s4 = the set: v0 = how many the pouch and the box have for it, after the
; items before it
HowManyHere:
    addiu   sp, sp, -0x10
    sw      ra, 0xC(sp)
    lui     v0, hi(SAVE_PTR)
    lw      t8, lo(SAVE_PTR)(v0)
    jal     BoxSlots
    move    a0, t8
    lui     v1, hi(SAVE_PTR)
    lw      t8, lo(SAVE_PTR)(v1)
    lhu     t0, 0(s2)
    li      t1, 0
    addiu   t2, t8, SAVE_BOX
    addiu   t3, t8, SAVE_POUCH
    li      t4, SET_ITEMS
@@box:
    lhu     v1, 0(t2)
    bne     v1, t0, @@box_next
    addiu   v0, v0, -1
    lh      v1, 2(t2)
    addu    t1, t1, v1
@@box_next:
    bnez    v0, @@box
    addiu   t2, t2, 4
@@pouch:
    lhu     v1, 0(t3)
    bne     v1, t0, @@pouch_next
    addiu   t4, t4, -1
    lh      v1, 2(t3)
    addu    t1, t1, v1
@@pouch_next:
    bnez    t4, @@pouch
    addiu   t3, t3, 4
    move    t2, s4
@@before:
    beq     t2, s2, @@counted
    lhu     v1, 0(t2)
    bne     v1, t0, @@before_next
    lh      v1, 2(t2)
    subu    t1, t1, v1
@@before_next:
    b       @@before
    addiu   t2, t2, 4
@@counted:
    slt     v0, t1, zero
    bnezl   v0, @@return
    li      t1, 0
@@return:
    move    v0, t1
    lw      ra, 0xC(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
SetsOpen:       .word 0
                .word 0             ; SETS_ROW_AT; the game writes its first byte
                .word 0             ; SETS_MODE_AT
                .word TextSetsHelp  ; SETS_TEXT_AT
SetsRead:       .word 0
BoxRowAt:       .word 0             ; where the game has the row of the box's menu
SetsFile:       .ascii "MH1S"
Sets:           .fill SET_TOTAL*SET_BYTES
LoadTexts:      .word TextSetsLoaded, TextSetsShort, TextSetsFull, TextSetsWrong

; As OptionsWindow in settings.asm
SetsWindow:
    .halfword 16, 24, 134, 136
    .byte 14, 14, C_WHITE, 3
    .halfword SETS_X, SETS_Y, SETS_STEP, 1
    .word 0, 0x8000C040
    .halfword 22, SETS_Y - 2, 122, SETS_STEP, SETS_X, 34
SetItemsWindow:
    .halfword 154, 24, 310, 180
    .byte 14, 14, C_WHITE, 3
    .halfword SET_ITEMS_X, SET_ITEMS_Y, SET_ITEMS_STEP, 1
    .word 0, 0x8000C040
    .halfword 160, SET_ITEMS_Y, 298, 14, SET_ITEMS_X, 34

TextSets:       .asciiz "Item Sets"
TextBoxCombine: .asciiz "Combine"
FormatSet:      .asciiz "Set %d"
FormatSetItems: .asciiz "%2d items"
TextNoItems:    .asciiz "Empty"
FormatSetMany:  .asciiz "%5d"
FormatSetShort: .asciiz "%2d/%2d"
TextSetNothing: .asciiz "Nothing is registered here."
TextSetsHelp:   .asciiz "Sets of items for your pouch."
TextSetsReplace: .asciiz "Replace this set with your pouch?"
TextSetsSaved:  .asciiz "Your pouch was registered."
TextSetsEmpty:  .asciiz "This set is empty."
TextSetsLoaded: .asciiz "Loaded. The rest is in the box."
TextSetsShort:  .asciiz "Loaded, but some items ran out."
TextSetsFull:   .asciiz "The box is too full. Nothing moved."
TextSetsWrong:  .asciiz "That didn't work. Nothing moved."
TextSetsNoFile: .asciiz "Could not write to the memory stick."
TextSetsKeys:   .asciiz "~B01 Load   ~B03 Register   ~B00 Back"
TextSetsAskKeys: .asciiz "~B01 Yes   ~B00 No"
SetsPath:       .asciiz "ms0:/PSP/SAVEDATA/MHF1XSET.BIN"
.align 4
