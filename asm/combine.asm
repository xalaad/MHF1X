; Quick combine: R while the item bar is open changes it to what can be combined now, R again back to the items. Square and
; circle choose, and letting go of L combines. The bar is the game's own, with its slide and sounds: while it works or is
; drawn, the list of results stands in place of the hunter's pouch and is taken away again right after. Chances, amounts,
; books and skills are the game's.

CB_SLOTS        equ 20                  ; places of a pouch, and so of the bar
CB_NOTHING      equ 492                 ; the records of two items which nothing makes, borrowed for the
CB_UNKNOWN      equ 493                 ; first entry and for what was never made
CB_GARBAGE      equ 0x7C
CB_ICON_NONE    equ 0xFF
CB_ICON_ASK     equ 33                  ; the question mark
CB_MOST         equ 99                  ; combinations in one go
BAR_HEIGHTS     equ 13                  ; in BarHeights
CB_RISES        equ 6                   ; in CombineRises
HINT_X          equ 405
HINT_Y          equ 171
HINT_W          equ 74
HINT_H          equ 28
HINT_STEP       equ 16667               ; microseconds
HINT_STEPS      equ 12
HINT_DOWN       equ 6                   ; steps in which its button is down
HINT_GONE       equ 150000              ; not drawn for so long: the bar was closed
BUTTON_R_SPRITE equ 0x37                ; beside the game's L of the closed bar
; CombineHinted
HT_LAST         equ 0                   ; when it was drawn last,
HT_OPENED       equ 4                   ; opened,
HT_TURNED       equ 8                   ; and got another word
HT_WORD         equ 12
HT_BEFORE       equ 16
; Combine
CB_ON           equ 0                   ; 1: the bar shows results
CB_ASK          equ 4                   ; 1: R was pressed, the next step answers
CB_HOLD         equ 8                   ; 1: that press of R is not let go yet, and not the hunter's
CB_PLACE        equ 12                  ; the chosen entry
CB_COUNT        equ 16                  ; entries, with the first
CB_LAST         equ 20                  ; the two items combined last: u16, u16
CB_SAVED_PLACE  equ 24
CB_TOWN         equ 28                  ; 1: in a town, and no window is open
CB_RISE         equ 32                  ; frames left in which the bar rises from the edge of the screen
CB_KNOWS        equ 36                  ; 1: the bar was open in the last step, and CB_COUNT is right
CB_BYTES        equ 40
; CombineList: an entry for each place of the bar
CE_FIRST        equ 0                   ; u16 the two items
CE_SECOND       equ 2
CE_RESULT       equ 4                   ; u16
CE_KNOWN        equ 6                   ; u8, 0 = never made
CE_USABLE       equ 7                   ; u8 from the record of the result, while its place is taken
CE_CARRY        equ 8                   ; u8 the same
CE_SIZE         equ 12

; (a0 = hunter), after the game gave it the buttons of this step
CombineButtons:
    li      t0, Combine
    lw      v0, CB_HOLD(t0)
    beqz    v0, @@free
    lw      t1, HUNTER_HELD(a0)
    lui     v1, hi(PAD_HELD)
    lhu     v1, lo(PAD_HELD)(v1)
    li      t2, ~BUTTON_R
    and     t1, t1, t2
    sw      t1, HUNTER_HELD(a0)
    andi    v1, v1, BUTTON_R
    bnez    v1, @@free
    lw      t1, HUNTER_HELD+8(a0)       ; let go: the hunter does not hear of that either
    and     t1, t1, t2
    sw      t1, HUNTER_HELD+8(a0)
    sw      zero, CB_HOLD(t0)
@@free:
    lw      v0, CB_TOWN(t0)
    bnez    v0, CombineTown
    lw      v0, HUNTER_BARS(a0)
    andi    v0, v0, BAR_ITEMS
    beqz    v0, @@return
    lw      v1, HUNTER_RAW+4(a0)
    andi    v1, v1, BUTTON_R
    beqz    v1, @@return
    li      v0, 1
    sw      v0, CB_ASK(t0)
    sw      v0, CB_HOLD(t0)
    lw      t1, HUNTER_HELD(a0)
    li      t2, ~BUTTON_R
    and     t1, t1, t2
    sw      t1, HUNTER_HELD(a0)
@@return:
    jr      ra
    nop

; Towns have no item bar: L and then R open ours, which is the same one, and R again closes it. (a0 = hunter)
CombineTown:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    move    s0, a0
    li      s1, Combine
    lw      s2, HUNTER_RAW+4(s0)
    lw      v0, CB_ON(s1)
    bnez    v0, @@open
    lw      v1, HUNTER_RAW(s0)
    andi    v1, v1, BUTTON_L
    beqz    v1, @@return
    andi    v0, s2, BUTTON_R
    beqz    v0, @@return
    li      v0, 1
    sw      v0, CB_ON(s1)
    sw      v0, CB_HOLD(s1)
    jal     CombineFill
    move    a0, s0
    jal     CombineRise
    move    a0, s0
    b       @@sound
    li      a2, SOUND_TAB
@@open:
    lw      v0, HUNTER_RAW+8(s0)
    andi    v0, v0, BUTTON_L
    bnez    v0, @@let_go
    andi    v1, v1, BUTTON_L
    beqz    v1, @@close
    andi    v0, s2, BUTTON_R
    beqz    v0, @@move
    li      v0, 1
    sw      v0, CB_HOLD(s1)
@@close:
    sw      zero, CB_ON(s1)
    jal     MenuSound
    li      a2, SOUND_BACK
    b       @@mask
    nop
@@let_go:
    sw      zero, CB_ON(s1)
    jal     MenuSound
    li      a2, SOUND_BACK
    lw      a1, CB_PLACE(s1)
    beqz    a1, @@mask
    nop
    jal     CombineNow
    move    a0, s0
    b       @@mask
    nop
@@move:
    lw      v0, CB_PLACE(s1)
    lw      t1, CB_COUNT(s1)
    andi    v1, s2, BUTTON_CIRCLE
    beqz    v1, @@previous
    andi    v1, s2, BUTTON_SQUARE
    addiu   v0, v0, 1
    bne     v0, t1, @@moved
    nop
    b       @@moved
    li      v0, 0
@@previous:
    beqz    v1, @@mask
    nop
    bnez    v0, @@moved
    addiu   v0, v0, -1
    addiu   v0, t1, -1
@@moved:
    sw      v0, CB_PLACE(s1)
    li      a2, SOUND_BAR
    lui     v0, hi(HUD_PTR)
    lw      v0, lo(HUD_PTR)(v0)
    beqz    v0, @@sound
    li      v1, 2
    sb      v1, HUD_BAR_SLIDE(v0)
    andi    v1, s2, BUTTON_SQUARE
    beqz    v1, @@right
    li      a0, 1
    li      a0, -1
@@right:
    sb      a0, HUD_BAR_WAY(v0)
@@sound:
    jal     MenuSound
    nop
@@mask:
    li      v1, ~(BUTTON_R | BUTTON_X | BUTTON_SQUARE | BUTTON_CIRCLE | BUTTON_TRIANGLE)
    lw      v0, HUNTER_HELD(s0)
    and     v0, v0, v1
    sw      v0, HUNTER_HELD(s0)
    lw      v0, HUNTER_HELD+4(s0)
    and     v0, v0, v1
    sw      v0, HUNTER_HELD+4(s0)
@@return:
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; In towns, once a frame: (a0 = hud, a1 = 1 if no window is open)
CombineTownDraw:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, Combine
    sw      a1, CB_TOWN(t0)
    beqz    a1, @@return
    lw      v0, CB_ON(t0)
    beqz    v0, @@return
    lw      v1, HUD_HUNTER(a0)
    beqz    v1, @@return
    sw      v1, 0x08(sp)
    lw      v0, HUNTER_BARS(v1)
    sw      v0, 0x04(sp)
    ori     v0, v0, BAR_ITEMS           ; only as long as it is drawn
    jal     CombineDraw
    sw      v0, HUNTER_BARS(v1)
    lw      v1, 0x08(sp)
    lw      v0, 0x04(sp)
    sw      v0, HUNTER_BARS(v1)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = hunter): v0 = 1 if its bar shows results
CombineShown:
    li      t0, Combine
    lw      v0, CB_ON(t0)
    lw      v1, HUNTER_BARS(a0)
    jr      ra
    and     v0, v0, v1                  ; BAR_ITEMS is 1

; A step of the item bar: (a0 = hunter)
CombineStep:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    move    s0, a0
    li      s1, Combine
    sw      zero, CB_TOWN(s1)
    lw      v0, HUNTER_BARS(s0)
    andi    v0, v0, BAR_ITEMS
    bnez    v0, @@open
    lw      v1, CB_ASK(s1)
    sw      zero, CB_ON(s1)
    sw      zero, CB_ASK(s1)
    sw      zero, CB_KNOWS(s1)
    jal     BarStep
    move    a0, s0
    b       @@return
    nop
@@open:
    lw      v0, CB_KNOWS(s1)
    bnez    v0, @@known
    sw      v1, 0x10(sp)
    li      v0, 1                       ; just opened: is there anything to combine? For the hint
    sw      v0, CB_KNOWS(s1)
    jal     CombineFill
    move    a0, s0
@@known:
    lw      v1, 0x10(sp)
    beqz    v1, @@asked
    sw      zero, CB_ASK(s1)
    jal     MenuSound
    li      a2, SOUND_TAB
    lw      v0, CB_ON(s1)
    xori    v0, v0, 1
    beqz    v0, @@rise
    sw      v0, CB_ON(s1)
    jal     CombineFill
    move    a0, s0
@@rise:
    jal     CombineRise
    move    a0, s0
@@asked:
    lw      v0, CB_ON(s1)
    bnez    v0, @@results
    nop
    jal     BarStep
    move    a0, s0
    b       @@return
    nop
@@results:
    jal     CombineIn
    move    a0, s0
    jal     BarStep
    move    a0, s0
    lhu     v0, HUNTER_ITEM_PLACE(s0)
    sw      v0, CB_PLACE(s1)
    jal     CombineOut
    move    a0, s0
    lw      v0, HUNTER_BARS(s0)
    andi    v1, v0, BAR_ITEMS
    bnez    v1, @@return
    andi    v0, v0, BAR_FORCED          ; closed: by letting go of L, or by something that hit the hunter
    sw      zero, CB_ON(s1)
    bnez    v0, @@return
    lw      v1, HUNTER_RAW+8(s0)
    andi    v1, v1, BUTTON_L
    beqz    v1, @@return
    lw      a1, CB_PLACE(s1)
    beqz    a1, @@return
    lw      v0, CB_COUNT(s1)
    sltu    v0, a1, v0
    beqz    v0, @@return
    nop
    jal     CombineNow
    move    a0, s0
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = hunter): the bar rises with what it shows now, and does not slide to it
CombineRise:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     CombinePlace
    nop
    li      t0, Combine
    li      v1, CB_RISES
    sw      v1, CB_RISE(t0)
    lui     v1, hi(HUD_PTR)
    lw      v1, lo(HUD_PTR)(v1)
    beqz    v1, @@return
    nop
    sh      v0, HUD_BAR_PLACE(v1)
    sb      zero, HUD_BAR_SLIDE(v1)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = hunter, a1 = item): v0 = how many are in the pouch
CombineHas:
    li      t0, CB_SLOTS
    addiu   t1, a0, HUNTER_ITEMS
@@slot:
    lhu     v1, 0(t1)
    lh      v0, 2(t1)
    beq     v1, a1, @@return
    addiu   t0, t0, -1
    bnez    t0, @@slot
    addiu   t1, t1, 4
    li      v0, 0
@@return:
    jr      ra
    nop

; (a0 = hunter, a1, a2 = two items): v0 = their recipe, 0 if it cannot be made now: one is missing, the alchemy skill
; is, or there is no room for the result
CombineCan:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    move    s0, a0
    sw      a1, 0x0C(sp)
    jal     CombineHas
    sw      a2, 0x08(sp)
    blez    v0, @@no
    move    s1, v0
    move    a0, s0
    jal     CombineHas
    lw      a1, 0x08(sp)
    blez    v0, @@no
    move    s2, v0
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    lw      a1, 0x0C(sp)
    jal     FindCombination
    lw      a2, 0x08(sp)
    beqz    v0, @@no
    sw      v0, 0x0C(sp)
    lhu     a1, RECIPE_RESULT(v0)
    jal     RoomFor
    move    a0, s0
    bgtz    v0, @@yes
    nop
    beqz    v0, @@no                ; as many as one can carry
    li      v0, 1                   ; no free place, unless the last of an item leaves one
    beq     s1, v0, @@yes
    nop
    bne     s2, v0, @@no
    nop
@@yes:
    b       @@return
    lw      v0, 0x0C(sp)
@@no:
    li      v0, 0
@@return:
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = hunter): makes the list: "Nothing", what was combined last, then all in the order of the game's own list
CombineFill:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    sw      s3, 0x0C(sp)
    move    s0, a0
    li      s1, Combine
    sw      zero, CB_PLACE(s1)
    li      v0, 1
    sw      v0, CB_COUNT(s1)
    lhu     a1, CB_LAST(s1)
    beqz    a1, @@all
    lhu     a2, CB_LAST+2(s1)
    jal     CombineAdd
    move    a0, s0
    lw      v0, CB_COUNT(s1)            ; it is chosen right away, if it can be made again
    addiu   v0, v0, -1
    sw      v0, CB_PLACE(s1)
@@all:
    li      s2, RECIPE_ORDER
    li      s3, RECIPES
@@pair:
    lhu     a1, 0(s2)
    lhu     a2, 2(s2)
    lw      v0, CB_LAST(s1)
    lw      v1, 0(s2)
    beq     v0, v1, @@next
    nop
    jal     CombineAdd
    move    a0, s0
@@next:
    addiu   s3, s3, -1
    bnez    s3, @@pair
    addiu   s2, s2, 4
    lw      s3, 0x0C(sp)
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = hunter, a1, a2 = two items): an entry for them if they can be combined
CombineAdd:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    li      v1, Combine
    lw      v0, CB_COUNT(v1)
    sltiu   v1, v0, CB_SLOTS
    beqz    v1, @@return
    sh      a1, 0x10(sp)
    jal     CombineCan
    sh      a2, 0x12(sp)
    beqz    v0, @@return
    move    s0, v0
    li      v1, Combine
    lw      v0, CB_COUNT(v1)
    addiu   t0, v0, 1
    sw      t0, CB_COUNT(v1)
    li      t0, CE_SIZE
    mult    v0, t0
    mflo    v0
    li      s1, CombineList
    addu    s1, s1, v0
    lhu     v0, 0x10(sp)
    sh      v0, CE_FIRST(s1)
    lhu     v0, 0x12(sp)
    sh      v0, CE_SECOND(s1)
    lhu     v0, RECIPE_RESULT(s0)
    sh      v0, CE_RESULT(s1)
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    jal     IsRecipeKnown
    move    a1, s0
    andi    v0, v0, 0xFF
    sb      v0, CE_KNOWN(s1)
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = hunter): the list stands in the pouch until CombineOut. Nothing else may run between them. Keeps a0
CombineIn:
    li      t0, CombinePouch
    addiu   t1, a0, HUNTER_ITEMS
    li      t2, CB_SLOTS
@@keep:
    lhu     v0, 0(t1)
    lhu     v1, 2(t1)
    sh      v0, 0(t0)
    sh      v1, 2(t0)
    sh      zero, 0(t1)
    sh      zero, 2(t1)
    addiu   t0, t0, 4
    addiu   t2, t2, -1
    bnez    t2, @@keep
    addiu   t1, t1, 4
    li      t9, Combine
    lhu     v0, HUNTER_ITEM_PLACE(a0)
    sw      v0, CB_SAVED_PLACE(t9)
    lw      v0, CB_PLACE(t9)
    sh      v0, HUNTER_ITEM_PLACE(a0)

    ; The two borrowed records
    li      t0, ITEM_RECORDS + CB_NOTHING*ITEM_SIZE
    li      t1, CombineRecords
    li      t3, CombineLooks
    li      t2, 2*ITEM_SIZE/4
@@record:
    lw      v0, 0(t0)
    lw      v1, 0(t3)
    sw      v0, 0(t1)
    sw      v1, 0(t0)
    addiu   t0, t0, 4
    addiu   t3, t3, 4
    addiu   t2, t2, -1
    bnez    t2, @@record
    addiu   t1, t1, 4

    addiu   t1, a0, HUNTER_ITEMS
    li      v0, CB_NOTHING
    sh      v0, 0(t1)
    li      t5, 1
    sh      t5, 2(t1)
    li      t0, CombineList + CE_SIZE
    lw      t2, CB_COUNT(t9)
@@entry:
    addiu   t2, t2, -1
    blez    t2, @@return
    addiu   t1, t1, 4
    sh      t5, 2(t1)               ; the game skips what there is none of: the true number is drawn by CombineDraw
    lbu     v0, CE_KNOWN(t0)
    beqz    v0, @@next
    li      t3, CB_UNKNOWN
    lhu     t3, CE_RESULT(t0)
    li      v0, ITEM_SIZE
    mult    t3, v0
    mflo    v0
    li      t4, ITEM_RECORDS
    addu    t4, t4, v0
    lbu     v0, ITEM_USABLE(t4)     ; materials would be skipped too
    lbu     v1, ITEM_CARRY(t4)
    sb      v0, CE_USABLE(t0)
    sb      v1, CE_CARRY(t0)
    sb      t5, ITEM_USABLE(t4)
    sb      t5, ITEM_CARRY(t4)
@@next:
    sh      t3, 0(t1)
    b       @@entry
    addiu   t0, t0, CE_SIZE
@@return:
    jr      ra
    nop

; (a0 = hunter): everything as it was before CombineIn
CombineOut:
    li      t9, Combine
    lw      t2, CB_COUNT(t9)
    li      v0, CE_SIZE                 ; the last one first: two may make the same item
    mult    t2, v0
    mflo    v0
    li      t0, CombineList - CE_SIZE
    addu    t0, t0, v0
@@entry:
    addiu   t2, t2, -1
    blez    t2, @@records
    lbu     v0, CE_KNOWN(t0)
    beqz    v0, @@next
    lhu     t3, CE_RESULT(t0)
    li      v0, ITEM_SIZE
    mult    t3, v0
    mflo    v0
    li      t4, ITEM_RECORDS
    addu    t4, t4, v0
    lbu     v0, CE_USABLE(t0)
    lbu     v1, CE_CARRY(t0)
    sb      v0, ITEM_USABLE(t4)
    sb      v1, ITEM_CARRY(t4)
@@next:
    b       @@entry
    addiu   t0, t0, -CE_SIZE
@@records:
    li      t0, ITEM_RECORDS + CB_NOTHING*ITEM_SIZE
    li      t1, CombineRecords
    li      t2, 2*ITEM_SIZE/4
@@record:
    lw      v0, 0(t1)
    sw      v0, 0(t0)
    addiu   t0, t0, 4
    addiu   t2, t2, -1
    bnez    t2, @@record
    addiu   t1, t1, 4
    li      t0, CombinePouch
    addiu   t1, a0, HUNTER_ITEMS
    li      t2, CB_SLOTS
@@back:
    lhu     v0, 0(t0)
    lhu     v1, 2(t0)
    sh      v0, 0(t1)
    sh      v1, 2(t1)
    addiu   t0, t0, 4
    addiu   t2, t2, -1
    bnez    t2, @@back
    addiu   t1, t1, 4
    lw      v0, CB_SAVED_PLACE(t9)
    jr      ra
    sh      v0, HUNTER_ITEM_PLACE(a0)

; (a0 = hunter, a1 = entry): combines it, once or until the items are used up
CombineNow:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      s4, 0x28(sp)
    sw      s5, 0x24(sp)
    move    s0, a0
    li      v0, CE_SIZE
    mult    a1, v0
    mflo    v0
    li      s1, CombineList
    addu    s1, s1, v0
    lw      v0, CE_FIRST(s1)
    li      v1, Combine
    sw      v0, CB_LAST(v1)
    li      s2, 0                   ; how often it worked
    li      s3, 0                   ; and did not
    li      s4, CB_MOST
@@again:
    move    a0, s0
    lhu     a1, CE_FIRST(s1)
    jal     CombineCan
    lhu     a2, CE_SECOND(s1)
    beqz    v0, @@done
    move    s5, v0
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    addiu   a1, sp, 0x10
    move    a2, s0
    lhu     a3, CE_FIRST(s1)
    lhu     t0, CE_SECOND(s1)
    jal     CombineItems
    li      t1, 0                   ; from the pouch
    bltz    v0, @@failed
    nop
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    jal     LearnRecipe
    move    a1, s5
    addiu   s2, s2, 1
    move    a0, s0
    lhu     a1, CE_RESULT(s1)
    jal     ChangeItem
    lbu     a2, 0x10(sp)
    b       @@more
    nop
@@failed:
    addiu   s3, s3, 1
    move    a0, s0
    jal     RoomFor
    li      a1, CB_GARBAGE
    beqz    v0, @@more
    nop
    bltz    v0, @@more
    move    a0, s0
    li      a1, CB_GARBAGE
    jal     ChangeItem
    li      a2, 1
@@more:
    li      v0, SettingValues
    lbu     v0, OPT_COMBINE(v0)
    addiu   s4, s4, -1
    beqz    v0, @@done
    nop
    bnez    s4, @@again
    nop
@@done:
    beqz    s2, @@garbage
    nop
    lui     v0, hi(ITEM_SOUNDS_PTR)
    lw      a0, lo(ITEM_SOUNDS_PTR)(v0)
    jal     ItemSound
    lhu     a1, CE_RESULT(s1)
    jal     CombineTell
    lhu     a3, CE_RESULT(s1)
@@garbage:
    beqz    s3, @@return
    nop
    bnez    s2, @@told
    nop
    lui     v0, hi(ITEM_SOUNDS_PTR)
    lw      a0, lo(ITEM_SOUNDS_PTR)(v0)
    jal     WorldSound
    li      a1, SOUND_COMBINE_FAIL
@@told:
    jal     CombineTell
    li      a3, CB_GARBAGE
@@return:
    lw      s5, 0x24(sp)
    lw      s4, 0x28(sp)
    lw      s3, 0x2C(sp)
    lw      s2, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; (a3 = item): the game's own line, as for what was gathered
CombineTell:
    lui     v0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(v0)
    beqz    a0, @@none
    li      a1, 1
    j       AddMessage
    li      a2, 0
@@none:
    jr      ra
    nop

; (a0 = hunter): v0 = the chosen place, of the list if it is shown
CombinePlace:
    li      t0, Combine
    lw      v0, CB_ON(t0)
    lw      v1, HUNTER_BARS(a0)
    and     v0, v0, v1
    beqz    v0, @@items
    nop
    jr      ra
    lw      v0, CB_PLACE(t0)
@@items:
    jr      ra
    lhu     v0, HUNTER_ITEM_PLACE(a0)

; (a0 = hud, a1 = hunter, a2 = place): v0 = 1 if something stands there
CombineUsable:
    li      t0, Combine
    lw      v0, CB_ON(t0)
    lw      v1, HUNTER_BARS(a1)
    and     v0, v0, v1
    beqz    v0, @@items
    nop
    jr      ra
    nop
@@items:
    j       BarUsable
    nop

; (a0 = hud)
CombineDraw:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      s4, 0x28(sp)
    move    s0, a0
    li      s4, 0
    lw      s2, HUD_HUNTER(s0)
    beqz    s2, @@game
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)

    ; How far below its place it is in this frame
    li      t0, Combine
    lw      v0, CB_RISE(t0)
    beqz    v0, @@shown
    addiu   v0, v0, -1
    sw      v0, CB_RISE(t0)
    lw      v1, HUNTER_BARS(s2)
    andi    v1, v1, BAR_ITEMS
    beqz    v1, @@shown
    nop
    li      v1, CombineRises
    addu    v1, v1, v0
    lbu     s4, 0(v1)
    sb      zero, HUD_AMMO_SLIDE(s0)    ; the game keeps places from that, which would be wrong later
@@shown:
    jal     CombineHint
    nop
    jal     CombineShown
    move    a0, s2
    bnez    v0, @@results
    move    a0, s4
@@game:
    jal     BarShift
    move    a0, s4
    jal     BarDraw
    move    a0, s0
    jal     BarShift
    subu    a0, zero, s4
    b       @@return
    nop
@@results:
    jal     CombineIn
    move    a0, s2
    lbu     v0, HUNTER_KIND(s2)         ; bowguns have a higher bar with the ammunition: here it is as for the others
    sb      v0, 0x24(sp)
    sb      zero, HUNTER_KIND(s2)
    jal     BarShift
    move    a0, s4
    jal     BarDraw
    move    a0, s0
    jal     BarShift
    subu    a0, zero, s4
    lbu     v0, 0x24(sp)
    sb      v0, HUNTER_KIND(s2)
    jal     CombineOut
    move    a0, s2
    lw      v0, 4(s2)                   ; as in the game's function
    andi    v0, v0, 1
    beqz    v0, @@return
    lbu     v0, HUD_HIDDEN(s0)
    bnez    v0, @@return
    nop
    beqz    s1, @@return
    nop

    ; What it is made of, above the bar
    li      t0, Combine
    lw      v0, CB_PLACE(t0)
    beqz    v0, @@return
    li      v1, CE_SIZE
    mult    v0, v1
    mflo    v0
    li      v1, CombineList
    addu    v0, v1, v0
    sw      v0, 0x20(sp)
    move    a0, s0
    li      a1, CB_STRIP_X
    addiu   s3, s4, CB_STRIP_Y
    move    a2, s3
    li      a3, CB_STRIP_W
    li      t0, CB_STRIP_H
    jal     DrawHudBox
    li      t1, 0xFF
    lw      v0, 0x20(sp)
    lhu     a3, CE_FIRST(v0)
    move    a0, s0
    li      a1, CB_STRIP_X + CB_STRIP_EDGE
    jal     CombineSlot
    addiu   a2, s3, CB_STRIP_EDGE
    lw      v0, 0x20(sp)
    lhu     a3, CE_SECOND(v0)
    move    a0, s0
    li      a1, CB_STRIP_X + CB_STRIP_W - CB_STRIP_EDGE - CB_SLOT
    jal     CombineSlot
    addiu   a2, s3, CB_STRIP_EDGE
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      a1, CB_STRIP_X + CB_STRIP_W/2 - 3
    addiu   a2, s3, CB_STRIP_H/2 - 7
    li      a3, CombinePlus
    jal     DrawShadowed
    li      t4, C_WHITE

    ; How many of it there are already, where the game has the number of an item
    lw      v0, 0x20(sp)
    lbu     v1, CE_KNOWN(v0)
    beqz    v1, @@return
    lhu     a1, CE_RESULT(v0)
    jal     CombineHas
    move    a0, s2
    sw      v0, 0x24(sp)
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    move    a0, s1
    jal     SetFontColour
    li      a1, 0
    move    a0, s1
    lui     v0, hi(BAR_NUMBER_X)
    lh      a1, lo(BAR_NUMBER_X)(v0)
    lui     v0, hi(BAR_NUMBER_Y)
    lh      a2, lo(BAR_NUMBER_Y)(v0)
    addu    a2, a2, s4
    li      a3, BAR_NUMBER
    jal     DrawText
    lw      t0, 0x24(sp)
@@return:
    lw      s4, 0x28(sp)
    lw      s3, 0x2C(sp)
    lw      s2, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; What R does now, in a small box at the right end of the open bar: it comes up from behind the bar, and its word turns over when
; it changes. By the clock, so that it is the same at 30 and 60 pictures a second. s0 = hud, s1 = font, s2 = hunter
CombineHint:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    beqz    s1, @@return
    lui     v0, hi(PAD_HELD)            ; gone at once with L, also if the bar still closes
    lhu     v0, lo(PAD_HELD)(v0)
    andi    v0, v0, BUTTON_L
    beqz    v0, @@return
    lw      v0, HUNTER_BARS(s2)
    andi    v0, v0, BAR_ITEMS
    beqz    v0, @@return
    lw      v0, 4(s2)
    andi    v0, v0, 1
    beqz    v0, @@return
    lbu     v0, HUD_HIDDEN(s0)
    bnez    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    li      t0, Combine
    li      t1, CombineHinted
    lw      t2, CB_ON(t0)
    lw      v1, CB_TOWN(t0)
    beqz    t2, @@word
    nop
    beqz    v1, @@word
    nop
    li      t2, 2
@@word:                                 ; 0 Combo, 1 Items, 2 Close
    lw      v1, HT_LAST(t1)
    sw      v0, HT_LAST(t1)
    subu    v1, v0, v1
    li      t3, HINT_GONE
    sltu    v1, v1, t3
    bnez    v1, @@there
    lw      t4, HT_WORD(t1)
    sw      v0, HT_OPENED(t1)           ; it was closed until now
    subu    v1, v0, t3
    sw      v1, HT_TURNED(t1)
    sw      t2, HT_WORD(t1)
    sw      t2, HT_BEFORE(t1)
    b       @@same
    nop
@@there:
    beq     t2, t4, @@same
    nop
    sw      v0, HT_TURNED(t1)
    sw      t4, HT_BEFORE(t1)
    sw      t2, HT_WORD(t1)
@@same:
    ; Its height above the bar
    lw      a0, HT_OPENED(t1)
    subu    a0, v0, a0
    jal     HintStep
    sw      v0, 0x20(sp)
    li      v1, HintRises
    addu    v1, v1, v0
    lbu     v1, 0(v1)
    addiu   v1, v1, HINT_Y
    sw      v1, 0x1C(sp)
    move    a0, s0
    li      a1, HINT_X
    move    a2, v1
    li      a3, HINT_W
    li      t0, HINT_H
    jal     DrawHudBox
    li      t1, 0xFF
    li      t1, CombineHinted
    lw      a0, HT_TURNED(t1)
    lw      v0, 0x20(sp)
    jal     HintStep
    subu    a0, v0, a0
    sw      v0, 0x18(sp)
    ; The button, down for a moment
    sltiu   v0, v0, HINT_DOWN
    lw      a2, 0x1C(sp)
    addu    a2, a2, v0
    addiu   a2, a2, (HINT_H - 16)/2
    move    a0, s0
    li      a1, HINT_X + 9
    jal     DrawSprite
    li      a3, BUTTON_R_SPRITE
    ; The word: the old one closes, then the new one opens
    lw      v0, 0x18(sp)
    li      t1, CombineHinted
    sltiu   v1, v0, HINT_STEPS/2
    beqz    v1, @@opens
    lw      t2, HT_WORD(t1)
    lw      t2, HT_BEFORE(t1)
@@opens:
    li      v1, HintTurns
    addu    v1, v1, v0
    lbu     a1, 0(v1)
    beqz    a1, @@return
    sw      a1, 0x14(sp)
    sll     t2, t2, 3
    li      v1, HintWords
    addu    v1, v1, t2
    sw      v1, 0x10(sp)
    jal     SetTextSize
    li      a0, 12
    li      v0, CombineHinted
    lw      v0, HT_WORD(v0)
    li      a1, 0                       ; white
    bnez    v0, @@colour
    nop
    li      v0, Combine
    lw      v0, CB_COUNT(v0)
    addiu   v0, v0, -1
    bnez    v0, @@colour
    nop
    li      a1, 10                      ; gray: there is nothing to combine
@@colour:
    jal     SetFontColour
    move    a0, s1
    lw      a2, 0x1C(sp)
    lw      v1, 0x14(sp)
    srl     v1, v1, 1
    subu    a2, a2, v1
    addiu   a2, a2, HINT_H/2
    move    a0, s1
    li      a1, HINT_X + 36
    jal     DrawText
    lw      a3, 0x10(sp)
    move    a0, s1
    jal     SetFontColour
    li      a1, 0
@@return:
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = microseconds): v0 = the step of it, HINT_STEPS - 1 when it is over. Keeps t0 to t2
HintStep:
    li      v1, HINT_STEP
    divu    a0, v1
    mflo    v0
    sltiu   v1, v0, HINT_STEPS
    bnez    v1, @@return
    nop
    li      v0, HINT_STEPS - 1
@@return:
    jr      ra
    nop

.align 4
CombineHinted:  .word 0, 0, 0, 0, 0
HintWords:      .asciiz "Combo"
                .byte 0, 0
                .asciiz "Items"
                .byte 0, 0
                .asciiz "Close"
                .byte 0, 0
HintRises:      .byte 28, 21, 14, 10, 7, 5, 3, 2, 1, 1, 0, 0
HintTurns:      .byte 14, 13, 10, 7, 3, 0, 0, 5, 9, 13, 15, 14
.align 4

; (a0 = hud, a1 = x, a2 = y, a3 = item): a slot with it: the bar's own pictures, smaller. As the game's DrawItemIcon, which
; takes other ones for small icons
CombineSlot:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      a0, 0x24(sp)
    addiu   v0, a1, CB_SLOT_EDGE
    sw      v0, 0x20(sp)
    addiu   v0, a2, CB_SLOT_EDGE
    sw      v0, 0x1C(sp)
    li      v0, ITEM_SIZE
    mult    a3, v0
    mflo    v0
    li      s0, ITEM_RECORDS
    addu    s0, s0, v0
    li      a3, CB_SLOT
    li      t0, CB_SLOT
    jal     DrawTexture
    li      t1, BAR_SLOT_SPRITE
    lbu     v0, ITEM_ICON(s0)
    addiu   v0, v0, ICON_SPRITES
    sw      v0, 0(sp)
    lbu     v0, ITEM_TINT(s0)
    sll     v0, v0, 2
    li      v1, ICON_TINTS
    addu    v1, v1, v0
    lbu     t1, 0(v1)
    lbu     t2, 1(v1)
    lbu     t3, 2(v1)
    lw      a0, 0x24(sp)
    lw      a1, 0x20(sp)
    lw      a2, 0x1C(sp)
    li      a3, CB_ICON
    jal     DrawSpriteTint
    li      t0, CB_ICON
    lbu     v0, ITEM_FLAGS(s0)
    andi    v0, v0, 2                   ; the marks of what can be eaten raw
    beqz    v0, @@return
    lw      a0, 0x24(sp)
    lw      a1, 0x20(sp)
    lw      a2, 0x1C(sp)
    li      a3, CB_ICON
    li      t0, CB_ICON
    jal     DrawTexture
    li      t1, ICON_RAW_SPRITE
@@return:
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = pixels): the whole bar stands so much lower, by the game's tables of its places
BarShift:
    beqz    a0, @@return
    nop
    li      t0, BarHeights
    li      t1, BAR_HEIGHTS
@@height:
    lw      v1, 0(t0)
    lh      v0, 0(v1)
    addu    v0, v0, a0
    sh      v0, 0(v1)
    addiu   t1, t1, -1
    bnez    t1, @@height
    addiu   t0, t0, 4
@@return:
    jr      ra
    nop

; The name in the bar: (a0 = texts, a1 = item). Only in the time between CombineIn and CombineOut are the two borrowed
; items ours, and neither can otherwise be in the bar: they are not for use in quests
CombineName:
    li      v0, CB_NOTHING
    beq     a1, v0, @@nothing
    li      v0, CB_UNKNOWN
    beq     a1, v0, @@unknown
    nop
    j       GetItemName
    nop
@@nothing:
    li      v0, CombineNothing
    jr      ra
    nop
@@unknown:
    li      v0, CombineAsk
    jr      ra
    nop

CombineNothing: .asciiz "Nothing"
CombineAsk:     .asciiz "???"
CombinePlus:    .asciiz "+"
.align 4
CombineLooks:   .byte 0, 1, 0, 1, 8, CB_ICON_NONE, 0, 0
                .fill ITEM_SIZE - 8
                .byte 0, 1, 0, 1, 8, CB_ICON_ASK, 0, 0
                .fill ITEM_SIZE - 8
BarHeights:     .word BAR_PLACES + 2*1, BAR_PLACES + 2*5, BAR_PLACES + 2*10, BAR_PLACES + 2*14, BAR_PLACES + 2*16
                .word BAR_PLACES + 2*18, BAR_PLACES + 2*22, BAR_PLACES + 2*29, BAR_PLACES + 2*33, BAR_PLACES + 2*36
                .word BAR_PLACES + 2*37, BAR_NAME_Y, BAR_NUMBER_Y
CombineRises:   .byte 2, 7, 16, 30, 52, 88  ; the last is the first
.align 4
Combine:        .fill CB_BYTES
CombineRecords: .fill 2*ITEM_SIZE
CombinePouch:   .fill 4*CB_SLOTS
CombineList:    .fill CE_SIZE*CB_SLOTS
.align 4
