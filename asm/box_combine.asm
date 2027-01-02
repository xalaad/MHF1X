; Combine: a row in the menu of the item box. What can be made of the items in the box is made there, and what comes out goes
; back into it: the pouch is not touched. Recipes, chances, amounts, books and skills are the game's. What was never made
; before is shown as ???, as in quick combine.

BC_ROWS         equ 10                  ; shown at once
BC_MOST         equ 99                  ; combinations in one go
; BoxCombine
BC_ROW          equ 0                   ; MoveRow writes its first byte
BC_FIRST        equ 4                   ; the first row shown
BC_COUNT        equ 8
BC_TEXT         equ 12
; BoxList
BE_FIRST        equ 0                   ; u16 the two items
BE_SECOND       equ 2
BE_RESULT       equ 4                   ; u16
BE_MANY         equ 6                   ; u16, how often that can be done
BE_KNOWN        equ 8                   ; u8
BE_YIELD        equ 9                   ; u8, the most that comes out at once
BE_SIZE         equ 12

; Once a frame while its row is open. s2 = menu, s0 = buttons
BoxCombineInput:
    addiu   sp, sp, -0x20
    sw      s0, 0x1C(sp)
    sw      s1, 0x18(sp)
    sw      s2, 0x14(sp)
    lui     v0, hi(HUD_PTR)
    lw      s1, lo(HUD_PTR)(v0)
    lw      v0, HUD_FLAGS(s1)
    li      v1, ~HUD_SHOW_HELP
    and     v0, v0, v1
    sw      v0, HUD_FLAGS(s1)
    li      s2, BoxCombine
    li      v1, SetsOpen
    lw      v0, 0(v1)
    bnez    v0, @@open
    li      v0, 1
    sw      v0, 0(v1)
    sw      zero, BC_ROW(s2)
    sw      zero, BC_FIRST(s2)
    li      v0, TextBoxHelp
    jal     BoxFill
    sw      v0, BC_TEXT(s2)
    b       @@return
    li      v0, 0
@@open:
    lw      a3, BC_COUNT(s2)
    beqz    a3, @@return
    andi    v0, s0, BUTTON_CIRCLE   ; the game closes it
    lw      v0, BC_ROW(s2)
    sw      v0, 0(sp)
    move    a0, s1
    addiu   a1, s2, BC_ROW
    jal     MoveRow
    move    a2, s0
    andi    v0, s0, BUTTON_SIDES    ; a page on
    beqz    v0, @@moved
    lw      t0, BC_ROW(s2)
    lw      t1, BC_COUNT(s2)
    addiu   t1, t1, -1
    andi    v0, s0, BUTTON_LEFT
    bnez    v0, @@back
    addiu   t2, t0, -BC_ROWS
    addiu   t2, t0, BC_ROWS
    slt     v0, t1, t2
    beqz    v0, @@page
    nop
    b       @@page
    move    t2, t1
@@back:
    bgez    t2, @@page
    nop
    li      t2, 0
@@page:
    beq     t2, t0, @@moved
    sw      t2, BC_ROW(s2)
    jal     MenuSound
    li      a2, SOUND_CURSOR
@@moved:
    jal     BoxScroll
    nop
    lw      v0, BC_ROW(s2)
    lw      v1, 0(sp)
    beq     v0, v1, @@buttons
    nop
    li      v0, TextBoxHelp
    sw      v0, BC_TEXT(s2)
    b       @@return
    li      v0, 0
@@buttons:
    andi    v0, s0, BUTTON_CIRCLE
    bnez    v0, @@return
    nop
    li      a0, 1
    andi    v0, s0, BUTTON_X
    bnez    v0, @@make
    andi    v0, s0, BUTTON_SQUARE
    beqz    v0, @@return
    li      v0, 0
    li      a0, BC_MOST
@@make:
    jal     BoxMake
    nop
    li      v0, 0
@@return:
    lw      s2, 0x14(sp)
    lw      s1, 0x18(sp)
    lw      s0, 0x1C(sp)
    j       BOX_INPUT_DONE          ; v0 = the buttons left for the game
    addiu   sp, sp, 0x20

; The chosen row is one of those shown
BoxScroll:
    li      t0, BoxCombine
    lw      v0, BC_ROW(t0)
    lw      v1, BC_FIRST(t0)
    slt     t1, v0, v1
    bnez    t1, @@set
    move    t2, v0
    addiu   t2, v0, -(BC_ROWS - 1)
    slt     t1, v1, t2
    beqz    t1, @@return
    nop
@@set:
    sw      t2, BC_FIRST(t0)
@@return:
    jr      ra
    nop

; Makes the list, in the order of the game's own
BoxFill:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s1, 0x24(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    sw      s4, 0x18(sp)
    ; How many of each item are in the box
    li      t0, BoxCounts
    li      t1, ITEMS
@@zero:
    sh      zero, 0(t0)
    addiu   t1, t1, -1
    bnez    t1, @@zero
    addiu   t0, t0, 2
    lui     v0, hi(SAVE_PTR)
    lw      s0, lo(SAVE_PTR)(v0)
    jal     BoxSlots
    move    a0, s0
    addiu   t0, s0, SAVE_BOX
    li      t3, BoxCounts
@@count:
    blez    v0, @@counted
    addiu   v0, v0, -1
    lhu     t1, 0(t0)
    lh      t2, 2(t0)
    addiu   t0, t0, 4
    sltiu   v1, t1, ITEMS
    beqz    v1, @@count
    nop
    blez    t2, @@count
    sll     t1, t1, 1
    addu    t1, t1, t3
    lhu     v1, 0(t1)
    addu    v1, v1, t2
    b       @@count
    sh      v1, 0(t1)
@@counted:
    li      s0, RECIPE_ORDER
    li      s1, RECIPES
    li      s2, BoxList
    li      s3, 0
@@pair:
    lhu     a1, 0(s0)
    lhu     a2, 2(s0)
    li      t3, BoxCounts
    sll     v0, a1, 1
    addu    v0, v0, t3
    lhu     t0, 0(v0)
    sll     v0, a2, 1
    addu    v0, v0, t3
    lhu     t1, 0(v0)
    bne     a1, a2, @@two
    slt     v0, t1, t0
    srl     t0, t0, 1               ; two of the same
    move    t1, t0
    li      v0, 0
@@two:
    beqz    v0, @@least
    nop
    move    t0, t1
@@least:
    beqz    t0, @@next
    sh      a1, BE_FIRST(s2)
    sh      a2, BE_SECOND(s2)
    sh      t0, BE_MANY(s2)
    lui     v0, hi(POUCH_PTR)
    jal     FindCombination
    lw      a0, lo(POUCH_PTR)(v0)
    beqz    v0, @@next              ; the alchemy skill is missing
    move    s4, v0
    lhu     v0, RECIPE_RESULT(s4)
    sh      v0, BE_RESULT(s2)
    lbu     v0, RECIPE_AMOUNT(s4)
    li      v1, RECIPE_MOST
    addu    v1, v1, v0
    lbu     v1, 0(v1)
    sb      v1, BE_YIELD(s2)
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    jal     IsRecipeKnown
    move    a1, s4
    sb      v0, BE_KNOWN(s2)
    addiu   s2, s2, BE_SIZE
    addiu   s3, s3, 1
@@next:
    addiu   s1, s1, -1
    bnez    s1, @@pair
    addiu   s0, s0, 4
    li      t0, BoxCombine
    sw      s3, BC_COUNT(t0)
    lw      s4, 0x18(sp)
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      s1, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = how often at most): the chosen one. s0 = save, s1 = entry, s2 = left to do, s3 = failed, s4 = made, s5 = places in the
; box, s6 = recipe
BoxMake:
    addiu   sp, sp, -0x50
    sw      ra, 0x4C(sp)
    sw      s0, 0x48(sp)
    sw      s1, 0x44(sp)
    sw      s2, 0x40(sp)
    sw      s3, 0x3C(sp)
    sw      s4, 0x38(sp)
    sw      s5, 0x34(sp)
    sw      s6, 0x30(sp)
    move    s2, a0
    li      s3, 0
    li      s4, 0
    sw      zero, 0x14(sp)          ; 1: no room
    lui     v0, hi(SAVE_PTR)
    lw      s0, lo(SAVE_PTR)(v0)
    li      t0, BoxCombine
    lw      v0, BC_ROW(t0)
    li      v1, BE_SIZE
    mult    v0, v1
    mflo    v0
    li      s1, BoxList
    addu    s1, s1, v0
    lw      v0, BE_FIRST(s1)
    sw      v0, 0x1C(sp)            ; to find the row again
    jal     BoxSlots
    move    a0, s0
    move    s5, v0
    li      v0, BOX_MOST
    slt     v0, v0, s5
    bnez    v0, @@done
    nop
    li      v0, WeakShown           ; the drawing there has to be read again
    sw      zero, 0(v0)
@@again:
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    lhu     a1, BE_FIRST(s1)
    jal     FindCombination
    lhu     a2, BE_SECOND(s1)
    beqz    v0, @@done
    move    s6, v0

    ; On a copy first: are both there, and is there room for whatever comes out?
    jal     BoxCopyOut
    nop
    li      a0, BoxCopy
    move    a1, s5
    lhu     a2, BE_FIRST(s1)
    jal     TakeItems
    li      a3, 1
    bgtz    a3, @@done
    nop
    li      a0, BoxCopy
    move    a1, s5
    lhu     a2, BE_SECOND(s1)
    jal     TakeItems
    li      a3, 1
    bgtz    a3, @@done
    move    a1, s5
    lhu     a2, BE_RESULT(s1)
    jal     PutItems
    lbu     a3, BE_YIELD(s1)
    bgtz    a3, @@full
    move    a1, s5
    li      a2, CB_GARBAGE
    jal     PutItems
    li      a3, 1
    bgtz    a3, @@full
    nop

    ; The game takes from the pouch first, so that is empty for the moment. From the box it never fails: the chance is ours to ask
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    lhu     a1, BE_FIRST(s1)
    lhu     a2, BE_SECOND(s1)
    jal     CombineChance
    li      a3, 0
    sw      v0, 0x18(sp)
    lui     v0, hi(RANDOM_PTR)
    lw      a0, lo(RANDOM_PTR)(v0)
    jal     Random
    li      a1, 1
    andi    v0, v0, 0xFFFF
    li      v1, 100
    div     v0, v1
    mfhi    v0
    lw      v1, 0x18(sp)
    slt     v0, v0, v1
    sw      v0, 0x18(sp)            ; 1: it works
    li      a0, BoxPouch
    addiu   a1, s0, SAVE_POUCH
    jal     CopyBytes
    li      a2, SET_BYTES
    addiu   t0, s0, SAVE_POUCH
    li      t1, SET_ITEMS
@@empty:
    sw      zero, 0(t0)
    addiu   t1, t1, -1
    bnez    t1, @@empty
    addiu   t0, t0, 4
    lui     v0, hi(HUNTERS_PTR)
    lw      a0, lo(HUNTERS_PTR)(v0)
    jal     GetHunter
    lbu     a1, SAVE_OWN_PLACE(s0)
    move    a2, v0
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    addiu   a1, sp, 0x10
    lhu     a3, BE_FIRST(s1)
    lhu     t0, BE_SECOND(s1)
    jal     CombineItems
    li      t1, 1
    addiu   a0, s0, SAVE_POUCH
    li      a1, BoxPouch
    jal     CopyBytes
    li      a2, SET_BYTES

    jal     BoxCopyOut
    nop
    move    a1, s5
    lw      v0, 0x18(sp)
    beqz    v0, @@failed
    lhu     a2, BE_RESULT(s1)
    lbu     a3, 0x10(sp)
    jal     PutItems
    addu    s4, s4, a3
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    jal     LearnRecipe
    move    a1, s6
    b       @@keep
    nop
@@failed:
    addiu   s3, s3, 1
    li      a2, CB_GARBAGE
    jal     PutItems
    li      a3, 1
@@keep:
    addiu   a0, s0, SAVE_BOX
    li      a1, BoxCopy
    jal     CopyBytes
    sll     a2, s5, 2
    addiu   s2, s2, -1
    bnez    s2, @@again
    nop
    b       @@done
    nop
@@full:
    li      v0, 1
    sw      v0, 0x14(sp)
@@done:
    beqz    s4, @@sound_failed
    lui     v0, hi(ITEM_SOUNDS_PTR)
    lw      a0, lo(ITEM_SOUNDS_PTR)(v0)
    jal     ItemSound
    lhu     a1, BE_RESULT(s1)
    b       @@tell
    nop
@@sound_failed:
    beqz    s3, @@sound_no
    lw      a0, lo(ITEM_SOUNDS_PTR)(v0)
    jal     WorldSound
    li      a1, SOUND_COMBINE_FAIL
    b       @@tell
    nop
@@sound_no:
    jal     MenuSound
    li      a2, SOUND_NO
@@tell:
    addu    v0, s3, s4
    bnez    v0, @@made
    lw      v1, 0x14(sp)
    li      v0, TextBoxFull
    bnez    v1, @@text
    nop
    li      v0, TextBoxHelp
    b       @@text
    nop
@@made:
    li      a0, BoxSays
    li      a1, FormatMade
    beqz    s3, @@print
    move    a2, s4
    li      a1, FormatMadeFailed
    move    a3, s3
@@print:
    jal     Sprintf
    nop
    li      v0, BoxSays
@@text:
    li      t0, BoxCombine
    jal     BoxFill
    sw      v0, BC_TEXT(t0)
    ; The same two items, or what is at that place now
    li      t0, BoxCombine
    lw      t1, BC_COUNT(t0)
    li      t2, BoxList
    lw      t3, 0x1C(sp)
    li      t4, 0
@@find:
    beq     t4, t1, @@gone
    lw      v0, BE_FIRST(t2)
    beq     v0, t3, @@found
    addiu   t2, t2, BE_SIZE
    b       @@find
    addiu   t4, t4, 1
@@gone:
    lw      t4, BC_ROW(t0)
    slt     v0, t4, t1
    bnez    v0, @@found
    nop
    addiu   t4, t1, -1
    bgez    t4, @@found
    nop
    li      t4, 0
@@found:
    sw      t4, BC_ROW(t0)
    addiu   t1, t1, -BC_ROWS        ; no empty rows at the end
    bgez    t1, @@last
    lw      v1, BC_FIRST(t0)
    li      t1, 0
@@last:
    slt     v0, t1, v1
    beqz    v0, @@scroll
    nop
    sw      t1, BC_FIRST(t0)
@@scroll:
    jal     BoxScroll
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

; s0 = save, s5 = places in the box
BoxCopyOut:
    li      a0, BoxCopy
    addiu   a1, s0, SAVE_BOX
    j       CopyBytes
    sll     a2, s5, 2

; Once a frame, in the place of the box's own pages
; s0 = hud, s1 = font, s2 = entry, s3 = line, s4 = the first line's y
BoxCombineDraw:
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

    ; What can be made
    li      t2, BoxCombine
    lw      v0, BC_ROW(t2)
    lw      v1, BC_FIRST(t2)
    subu    a3, v0, v1
    lw      v0, BC_COUNT(t2)
    bnez    v0, @@window
    nop
    li      a3, -1
@@window:
    li      a1, BoxWindow
    li      a2, TextBoxCombine
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    li      t2, BoxCombine
    lw      v0, BC_COUNT(t2)
    bnez    v0, @@list
    li      v0, C_GREY
    sb      v0, FONT_STYLE+2(s1)
    li      a1, BC_X
    li      a2, BC_Y
    li      a3, TextBoxNothing
    jal     DrawText
    move    a0, s1
    b       @@help
    nop
@@list:
    lw      v0, BC_FIRST(t2)
    li      v1, BE_SIZE
    mult    v0, v1
    mflo    v0
    li      s2, BoxList
    addu    s2, s2, v0
    li      s3, 0
@@row:
    li      t2, BoxCombine
    lw      v0, BC_FIRST(t2)
    addu    v0, v0, s3
    lw      v1, BC_COUNT(t2)
    slt     v0, v0, v1
    beqz    v0, @@chosen
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    li      v0, BC_STEP
    mult    v0, s3
    mflo    v0
    jal     BoxName
    addiu   s5, v0, BC_Y
    move    t0, v0
    li      a3, FormatText
    li      a1, BC_X
    move    a2, s5
    jal     DrawText
    move    a0, s1
    li      a3, FormatTimes
    li      a1, BC_X + BC_MANY_DX
    move    a2, s5
    lhu     t0, BE_MANY(s2)
    jal     DrawText
    move    a0, s1
    addiu   s2, s2, BE_SIZE
    addiu   s3, s3, 1
    slti    v0, s3, BC_ROWS
    bnez    v0, @@row
    nop

    ; The chosen one
@@chosen:
    li      t2, BoxCombine
    lw      v0, BC_ROW(t2)
    li      v1, BE_SIZE
    mult    v0, v1
    mflo    v0
    li      s2, BoxList
    jal     BoxName
    addu    s2, s2, v0
    li      a1, BoxItemWindow
    move    a2, v0
    li      a3, -1
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    lhu     s3, BE_FIRST(s2)
    jal     BoxPart
    li      s4, BC_Y
    lhu     s3, BE_SECOND(s2)
    jal     BoxPart
    li      s4, BC_Y + BC_PART_STEP
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    lhu     a1, BE_FIRST(s2)
    lhu     a2, BE_SECOND(s2)
    jal     CombineChance
    li      a3, 0
    sw      v0, 0x10(sp)
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    li      a1, BC_PART_X
    li      a2, BC_Y + 2*BC_PART_STEP + 6
    li      a3, FormatBoxChance
    lw      t0, 0x10(sp)
    jal     DrawText
    move    a0, s1
    lbu     v0, BE_KNOWN(s2)
    beqz    v0, @@help
    lhu     v0, BE_RESULT(s2)
    sll     v0, v0, 1
    li      v1, BoxCounts
    addu    v0, v0, v1
    lhu     t0, 0(v0)
    li      a1, BC_PART_X
    li      a2, BC_Y + 2*BC_PART_STEP + 24
    li      a3, FormatInBox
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
    li      v0, BoxCombine
    lw      a3, BC_TEXT(v0)
    jal     DrawColoured
    li      t4, C_WHITE
    li      a1, SETS_HELP_X + 10
    li      a2, SETS_HELP_Y + 26
    li      a3, TextBoxKeys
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

; s2 = entry: v0 = the name of what comes out, or ???
BoxName:
    lbu     v0, BE_KNOWN(s2)
    beqz    v0, @@unknown
    lui     v0, hi(SAVE_PTR)
    lw      a0, lo(SAVE_PTR)(v0)
    j       GetItemName
    lhu     a1, BE_RESULT(s2)
@@unknown:
    li      v0, CombineAsk
    jr      ra
    nop

; s3 = item, s4 = y, s0 = hud, s1 = font: its picture, its name and how many are in the box
BoxPart:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    move    a0, s0
    li      a1, BC_PART_X
    move    a2, s4
    jal     CombineSlot
    move    a3, s3
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    lui     v0, hi(SAVE_PTR)
    lw      a0, lo(SAVE_PTR)(v0)
    jal     GetItemName
    move    a1, s3
    move    t0, v0
    li      a3, FormatText
    li      a1, BC_PART_X + CB_SLOT + 8
    addiu   a2, s4, CB_SLOT/2 - 7
    jal     DrawText
    move    a0, s1
    sll     v0, s3, 1
    li      v1, BoxCounts
    addu    v0, v0, v1
    lhu     t0, 0(v0)
    li      a3, FormatTimes
    li      a1, BC_PART_X + BC_COUNT_DX
    addiu   a2, s4, CB_SLOT/2 - 7
    jal     DrawText
    move    a0, s1
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 4
BoxCombine:     .word 0, 0, 0, 0
BoxPouch:       .fill SET_BYTES
BoxSays:        .fill 48

; As OptionsWindow in settings.asm
BoxWindow:
    .halfword 16, 24, 176, 180
    .byte 14, 14, C_WHITE, 3
    .halfword BC_X, BC_Y, BC_STEP, 1
    .word 0, 0x8000C040
    .halfword 22, BC_Y - 1, 164, BC_STEP, BC_X, 34
BoxItemWindow:
    .halfword 196, 24, 268, 180
    .byte 14, 14, C_WHITE, 3
    .halfword BC_PART_X, BC_Y, BC_STEP, 1
    .word 0, 0x8000C040
    .halfword 202, BC_Y, 256, 14, BC_PART_X, 34

FormatTimes:    .asciiz "%4d"
FormatBoxChance:   .asciiz "Success rate %d%%"
FormatInBox:    .asciiz "In the box %d"
FormatMade:     .asciiz "Made %d. It is in the box."
FormatMadeFailed: .asciiz "Made %d, and %d failed."
TextBoxNothing: .asciiz "Nothing to combine."
TextBoxFull:    .asciiz "The box is too full."
TextBoxHelp:    .asciiz "Combine what is in the box."
TextBoxKeys:    .asciiz "~B01 Combine   ~B03 All   ~B00 Back"
.align 4
