; Kokoto Farm, from the box by the entrance (farm_menu.asm): collects everything that is ready, into the
; item box, plants and fertilizes. The items are the game's own: those it keeps ready after a quest, and what its own functions
; draw for the crops, the fish and the three machines. Costs are taken from the box first, then
; from the pouch. All of it happens on a copy of the box, as with the item sets.

; (a0 = step). The window is over everything, on a dark ground: it lets the farm shine through.
; In the drawing functions: s0 = hud, s1 = font
DrawFarm:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      s4, 0x28(sp)
    sw      s5, 0x24(sp)
    sw      a0, 0x20(sp)
    lui     v0, hi(HUD_PTR)
    lw      s0, lo(HUD_PTR)(v0)
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x1C(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x18(sp)
    lbu     v0, HUD_LAYER(s0)
    sw      v0, 0x14(sp)
    li      v0, LAYER_HUD + DROPS_LAYER
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER
    sb      v0, FONT_LAYER(s1)
    li      a1, 12
    li      a2, 20
    li      a3, 456
    li      t0, 234
    li      t1, DROPS_BACK_R
    li      t2, DROPS_BACK_G
    li      t3, DROPS_BACK_B
    jal     FillRect
    move    a0, s0
    li      s2, FarmRow
    lw      a3, 0(s2)
    li      a2, TextFarmMenu
    lw      v0, 0x20(sp)
    addiu   s5, v0, -FARM_SHOW      ; 0 for what it brought
    bnez    s5, @@window
    li      t0, 0xFF
    li      a3, -1
    li      a2, TextFarmTitle
@@window:
    li      a1, FarmWindow
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    beqz    s5, @@report
    lui     v0, hi(SAVE_PTR)
    lw      s2, lo(SAVE_PTR)(v0)
    jal     DrawFarmRows
    nop
    b       @@restore
    nop
@@report:
    jal     DrawFarmReport
    nop
@@restore:
    lw      v0, 0x14(sp)
    sb      v0, HUD_LAYER(s0)
    lw      v0, 0x18(sp)
    sb      v0, FONT_LINE(s1)
    lw      v0, 0x1C(sp)
    sw      v0, FONT_STYLE(s1)
    lw      s5, 0x24(sp)
    lw      s4, 0x28(sp)
    lw      s3, 0x2C(sp)
    lw      s2, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; (a1 = x, a3 = format, t0, t1 = its values, v1 = colour), s4 = y
FarmText:
    sb      v1, FONT_STYLE+2(s1)
    move    a2, s4
    j       DrawText
    move    a0, s1

; Jumped to for circle at the box. s1 = menu
FarmSpot:
    jal     MenuSound
    li      a2, SOUND_OK
    li      v0, FarmSay
    sw      zero, 0(v0)
    li      v0, HallMealStep
    li      v1, FARM_NEW
    sw      v1, 0(v0)
    li      v0, STATE_HALL_MEAL
    sw      v0, 0(s1)
    li      v0, 1
    sb      v0, 8(s1)
    j       SPOT_DONE
    nop

; In place of the calls that name a seat at the top of the screen: (a0 = texts, a1 = id)
SeatHint:
    li      v0, FarmHere
    lw      v0, 0(v0)
    beqz    v0, @@game
    nop
    li      v0, TextFarmMenu
    jr      ra
    nop
@@game:
    j       GetLobbyText
    nop

; (a0 = field, a1 = function): does it on the copy of the box, which then takes the box's place, with
; a sound. The function has s0 = save, s1 = places in the box, and returns v0 = what to say or 0, v1 = 0
; if nothing was done.
FarmDo:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      a0, 0x10(sp)
    sw      a1, 0x0C(sp)
    lui     v0, hi(SAVE_PTR)
    lw      s0, lo(SAVE_PTR)(v0)
    jal     BoxSlots
    move    a0, s0
    move    s1, v0
    li      v0, BOX_MOST
    slt     v0, v0, s1
    bnez    v0, @@return
    nop
    li      v0, WeakShown           ; the drawing there has to be read again
    sw      zero, 0(v0)
    li      a0, BoxCopy
    addiu   a1, s0, SAVE_BOX
    jal     CopyBytes
    sll     a2, s1, 2
    lw      v0, 0x0C(sp)
    jalr    v0
    lw      a0, 0x10(sp)
    sw      v1, 0x10(sp)
    li      v1, FarmSay
    sw      v0, 0(v1)
    addiu   a0, s0, SAVE_BOX
    li      a1, BoxCopy
    jal     CopyBytes
    sll     a2, s1, 2
    lw      v0, 0x10(sp)
    bnez    v0, @@sound
    li      a2, SOUND_ITEM
    li      a2, SOUND_NO
@@sound:
    jal     MenuSound
    nop
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = field): v0 = its crops, v1 = 1 if there is one yet
FindField:
    li      v0, CROPS_SIZE
    mult    a0, v0
    lbu     v1, SAVE_FARM(s0)
    slt     v1, v1, a0
    xori    v1, v1, 1
    mflo    v0
    addu    v0, v0, s0
    jr      ra
    addiu   v0, v0, SAVE_CROPS

; For FarmDo: plants the chosen seed, as the game does
FarmPlant:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    jal     FindField
    nop
    move    s2, v0
    li      v0, TextLocked
    beqz    v1, @@return
    lhu     v1, 0(s2)
    li      v0, TextTaken
    bnezl   v1, @@return
    li      v1, 0
    li      v0, FarmSeed
    lw      a2, 0(v0)
    beqz    a2, @@none
    nop
    jal     FarmPay
    li      a3, 1
    beqz    v0, @@none
    nop
    li      v0, FarmSeed
    lw      v0, 0(v0)
    sh      v0, 0(s2)
    addiu   a0, s2, CROPS_GROWN
    li      a1, 0
    jal     ClearBytes
    li      a2, CROPS_SIZE - CROPS_GROWN
    li      v0, TextPlanted
    b       @@return
    li      v1, 1
@@none:
    li      v0, TextNoSeed
    li      v1, 0
@@return:
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; For FarmDo: Wyvern Droppings count 2, Dung 1, and 2 is the most
FarmFeed:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    sw      s3, 0x04(sp)
    jal     FindField
    nop
    move    s2, v0
    li      v0, TextLocked
    beqz    v1, @@return
    lhu     s3, 2(s2)
    slti    v1, s3, FED_MOST
    li      v0, TextFedAll
    beqz    v1, @@return
    nop
    li      v0, ITEM_DROPPINGS
    subu    s3, v0, s3              ; Dung if 1 is missing
    move    a2, s3
    jal     FarmPay
    li      a3, 1
    bnez    v0, @@paid
    li      v0, ITEM_DUNG + ITEM_DROPPINGS
    subu    s3, v0, s3              ; or the other
    move    a2, s3
    jal     FarmPay
    li      a3, 1
    move    v1, v0
    li      v0, TextNoDung
    beqz    v1, @@return
    nop
@@paid:
    lhu     v0, 2(s2)
    addu    v0, v0, s3
    addiu   v0, v0, 1 - ITEM_DUNG
    slti    v1, v0, FED_MOST
    beqzl   v1, @@fed
    li      v0, FED_MOST
@@fed:
    sh      v0, 2(s2)
    li      v0, TextFed
    li      v1, 1
@@return:
    lw      s3, 0x04(sp)
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; For FarmDo: both, for every field
FarmAll:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    sw      s3, 0x04(sp)
    li      s2, 2
    li      s3, 0
@@field:
    jal     FarmPlant
    move    a0, s2
    addu    s3, s3, v1
    jal     FarmFeed
    move    a0, s2
    addu    s3, s3, v1
    jal     FarmFeed
    move    a0, s2
    addu    s3, s3, v1
    bnez    s2, @@field
    addiu   s2, s2, -1
    li      v0, TextAllDone
    bnez    s3, @@return
    move    v1, s3
    li      v0, TextAllNone
@@return:
    lw      s3, 0x04(sp)
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = how many further): the next seed in the box or the pouch, or none
NextSeed:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      a0, 0x10(sp)
    li      s0, FarmSeedAt
    li      s1, FARM_SEEDS
@@next:
    beqz    s1, @@return
    sw      zero, 4(s0)             ; FarmSeed
    lw      v0, 0(s0)
    lw      v1, 0x10(sp)
    addu    v0, v0, v1
    li      v1, FARM_SEEDS
    divu    v0, v1
    mfhi    v0
    sw      v0, 0(s0)
    li      v1, FarmSeeds
    addu    v0, v0, v1
    lbu     a2, 0(v0)
    jal     FarmHave
    sw      a2, 0x0C(sp)
    beqz    v0, @@next
    addiu   s1, s1, -1
    lw      v0, 0x0C(sp)
    sw      v0, 4(s0)
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a2 = item): v0 = how many are in the box and the pouch
FarmHave:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a2, 0x08(sp)
    lui     v0, hi(SAVE_PTR)
    lw      a0, lo(SAVE_PTR)(v0)
    jal     BoxSlots
    sw      a0, 0x04(sp)
    lw      t0, 0x04(sp)
    lw      a1, 0x08(sp)
    addiu   t0, t0, SAVE_BOX
    li      t1, 0
@@place:
    lhu     v1, 0(t0)
    bne     v1, a1, @@next
    addiu   v0, v0, -1
    lh      v1, 2(t0)
    addu    t1, t1, v1
@@next:
    bnez    v0, @@place
    addiu   t0, t0, 4
    sw      t1, 0x04(sp)
    lui     v0, hi(POUCH_PTR)
    jal     CountPouch
    lw      a0, lo(POUCH_PTR)(v0)
    lw      v1, 0x04(sp)
    lw      ra, 0x0C(sp)
    addu    v0, v0, v1
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = entry of FarmLists, a1 = save): v0 = the list, or 0 if the farm is not that far yet
OpenList:
    lbu     v0, 2(a0)
    addu    v0, a1, v0
    lbu     v0, SAVE_FARM(v0)
    lbu     v1, 3(a0)
    sltu    v1, v0, v1
    bnez    v1, @@return
    lbu     v1, 4(a0)               ; never 0
    sltu    v1, v1, v0
@@return:
    lhu     v0, 0(a0)
    addu    v0, v0, a1
    jr      ra
    movn    v0, zero, v1

; s2 = save: v0 = how many items wait, with one for each cast, but without the machines
FarmReady:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lbu     t2, SAVE_CASTS(s2)
    li      a0, FarmLists
    move    a1, s2
@@list:
    lhu     v0, 0(a0)
    beqz    v0, @@crops
    nop
    jal     OpenList
    lbu     t1, 5(a0)
    beqz    v0, @@next
    nop
    jal     @@count
    nop
@@next:
    b       @@list
    addiu   a0, a0, FARM_LIST
@@crops:
    li      a0, 3
    addiu   v0, s2, SAVE_CROPS + CROPS_GROWN
@@field:
    jal     @@count
    li      t1, 12
    addiu   a0, a0, -1
    bnez    a0, @@field
    addiu   v0, v0, CROPS_GROWN     ; behind the 12 items, to the next field's
    lw      ra, 0x0C(sp)
    move    v0, t2
    jr      ra
    addiu   sp, sp, 0x10
@@count:
    lhu     v1, 0(v0)
    sltu    v1, zero, v1
    addu    t2, t2, v1
    addiu   t1, t1, -1
    bnez    t1, @@count
    addiu   v0, v0, 2
    jr      ra
    nop

; For FarmDo: everything that is ready
FarmHarvest:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x20(sp)
    sw      s3, 0x1C(sp)
    sw      s4, 0x18(sp)
    li      a0, FarmGot
    li      a1, 0
    jal     ClearBytes
    li      a2, FARM_BYTES

    ; Ore, insects, mushrooms and honey: ready since the last quest
    li      s2, FarmLists
@@list:
    lhu     v0, 0(s2)
    beqz    v0, @@crops
    move    a0, s2
    jal     OpenList
    move    a1, s0
    beqz    v0, @@next_list
    move    s3, v0
    lhu     v0, 0(s3)
    beqz    v0, @@next_list
    nop
    jal     FarmRoom
    lbu     s4, 5(s2)
    beqz    v0, @@next_list
    nop
    jal     FarmTake
    li      a3, 2
@@next_list:
    b       @@list
    addiu   s2, s2, FARM_LIST

@@crops:
    li      s2, 0
@@ridge:
    li      v0, CROPS_SIZE
    mult    s2, v0
    mflo    v0
    addu    v0, v0, s0
    lhu     v0, SAVE_CROPS + CROPS_GROWN(v0)
    beqz    v0, @@next_ridge
    nop
    jal     FarmRoom
    nop
    beqz    v0, @@next_ridge
    addiu   a0, sp, 0x10
    jal     HarvestCrops            ; it also clears the seed
    sw      s2, 0(a0)
    jal     FarmTakeDrawn
    nop
@@next_ridge:
    addiu   s2, s2, 1
    slti    v0, s2, 3
    bnez    v0, @@ridge
    nop

    ; Fish: three casts from each place of the pier, and which fish swim there is up to the game
    lbu     v0, SAVE_CASTS(s0)
    beqz    v0, @@machines
    nop
    jal     FarmRoom
    nop
    beqz    v0, @@machines
    nop
@@cast:
    lbu     v0, SAVE_CASTS(s0)
    beqz    v0, @@machines
    addiu   v0, v0, -1
    sb      v0, SAVE_CASTS(s0)
    lbu     v1, SAVE_FARM + 1(s0)
    addiu   v1, v1, 1
    divu    v0, v1
    mfhi    v0
    addiu   a0, sp, 0x14 - FISH_PLACE
    jal     DrawFish
    sb      v0, FISH_PLACE(a0)
    sll     v1, v0, 2
    addu    v1, v1, v0
    sll     v1, v1, 2
    li      v0, FishData
    addu    v0, v0, v1
    jal     FarmPut
    lhu     a2, 0(v0)
    b       @@cast
    nop

    ; The machines, once after each quest
@@machines:
    li      s2, FarmMachines
@@machine:
    lbu     v0, SAVE_FARM + 5(s0)
    lhu     v1, 0(s2)
    and     v0, v0, v1
    beqz    v0, @@next_machine
    nop
    li      v0, FarmSkip
    lw      v0, 0(v0)
    and     v0, v0, v1
    bnez    v0, @@next_machine
    move    a0, s0
    jal     TestFlag
    lhu     a1, 2(s2)
    bnez    v0, @@next_machine
    nop
    jal     FarmRoom
    nop
    beqz    v0, @@next_machine
    lw      v0, 4(s2)
    jalr    v0                      ; v0 = what to say, v1 = 0 if it was not paid
    lw      s3, 12(s2)
    sw      v0, 0(s3)
    beqz    v1, @@next_machine
    lui     v0, hi(FARM_PTR)
    lw      a0, lo(FARM_PTR)(v0)
    lw      v0, 8(s2)
    jalr    v0
    nop
    move    a0, s0
    jal     SetFlag
    lhu     a1, 2(s2)
    jal     FarmTakeDrawn
    nop
@@next_machine:
    addiu   s2, s2, FARM_MACHINE
    li      v0, FarmMachinesEnd
    bne     s2, v0, @@machine
    nop

    li      v0, 0
    li      v1, 1
    lw      s4, 0x18(sp)
    lw      s3, 0x1C(sp)
    lw      s2, 0x20(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; v0 = 0 if the box is too full for what comes next
FarmRoom:
    li      v0, BoxCopy
    move    v1, s1
    li      t0, -FARM_FREE
@@place:
    lhu     t1, 0(v0)
    bnez    t1, @@next
    addiu   v1, v1, -1
    addiu   t0, t0, 1
@@next:
    bnez    v1, @@place
    addiu   v0, v0, 4
    bgez    t0, @@return
    li      v0, 1
    li      v1, FarmGot
    sw      v0, FARM_FULL_AT(v1)
    li      v0, 0
@@return:
    jr      ra
    nop

; What the game's functions have drawn: they all leave it in the list of a quest's rewards. s3 and
; s4 are used here and in FarmTake.
FarmTakeDrawn:
    addiu   s3, s0, SAVE_REWARDS
    li      s4, REWARDS
    li      a3, 4
; (s3 = list, s4 = its length, a3 = bytes of an entry): into the box. The list is empty then.
FarmTake:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a3, 0x08(sp)
@@item:
    lhu     a2, 0(s3)
    beqz    a2, @@next
    sh      zero, 0(s3)
    jal     FarmPut
    nop
@@next:
    lw      v0, 0x08(sp)
    addiu   s4, s4, -1
    bnez    s4, @@item
    addu    s3, s3, v0
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a2 = item): one of it into the box, and into the list for the window
FarmPut:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    move    a1, s1
    jal     PutItems
    li      a3, 1
    li      t0, FarmGot
    lw      v0, FARM_TOTAL_AT(t0)
    addiu   v0, v0, 1
    sw      v0, FARM_TOTAL_AT(t0)
    li      t1, FARM_SHOWN
@@find:
    lhu     v0, 0(t0)
    beqz    v0, @@here
    nop
    beq     v0, a2, @@here
    addiu   t1, t1, -1
    bnez    t1, @@find
    addiu   t0, t0, 4
    b       @@return
    nop
@@here:
    sh      a2, 0(t0)
    lhu     v0, 2(t0)
    addiu   v0, v0, 1
    sh      v0, 2(t0)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a2 = item, a3 = how many): v0 = 1 if they are paid, from the box and then the pouch; else 0, and
; nothing is missing
FarmPay:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    sw      s3, 0x14(sp)
    sw      s4, 0x10(sp)
    move    s2, a2
    move    s3, a3
    li      a0, BoxCopy
    jal     TakeItems
    move    a1, s1
    beqz    a3, @@return
    li      v0, 1
    move    s4, a3                  ; not in the box
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    jal     CountPouch
    move    a1, s2
    slt     v0, v0, s4
    bnez    v0, @@give_back
    lui     v0, hi(POUCH_PTR)
    lw      a0, lo(POUCH_PTR)(v0)
    move    a1, s2
    jal     ChangePouch
    subu    a2, zero, s4
    lui     v0, hi(HUNTERS_PTR)
    lw      a0, lo(HUNTERS_PTR)(v0)
    jal     GetHunter
    lbu     a1, SAVE_OWN_PLACE(s0)
    beqz    v0, @@paid
    nop
    jal     PouchToHunter
    move    a0, v0
@@paid:
    b       @@return
    li      v0, 1
@@give_back:
    subu    a3, s3, s4
    blez    a3, @@return
    li      v0, 0
    move    a2, s2
    jal     PutItems
    move    a1, s1
    li      v0, 0
@@return:
    lw      s4, 0x10(sp)
    lw      s3, 0x14(sp)
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; For each machine: v0 = what to say, v1 = 0 if it was not paid. They also set what the game's
; function goes by: its best result, as there is no meter to stop.
FarmPayTree:
    lw      v0, SAVE_MONEY(s0)
    slti    v0, v0, TREE_PRICE
    li      v1, 0
    bnez    v0, @@return
    lui     v0, hi(TextNoMoney)
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    move    a0, s0
    jal     AddMoney
    li      a1, -TREE_PRICE
    lui     v0, hi(TREE_PTR)
    lw      v0, lo(TREE_PTR)(v0)
    li      v1, TREE_GOLD
    sb      v1, TREE_HAMMER(v0)
    li      v1, TREE_BEST
    sb      v1, TREE_HIT(v0)
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
    li      v0, TextTreePaid
    jr      ra
    li      v1, 1
@@return:
    jr      ra
    addiu   v0, v0, lo(TextNoMoney)

FarmPayNet:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a2, ITEM_NET
    jal     FarmPay
    li      a3, NET_PRICE
    move    v1, v0
    li      v0, TextNoNets
    beqz    v1, @@return
    lui     t0, hi(NET_PTR)
    lw      t0, lo(NET_PTR)(t0)
    sb      zero, NET_THROW(t0)     ; 0 is the best throw
    li      v0, TextNetPaid
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

FarmPayBomb:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s4, 0x08(sp)
    li      s4, FarmBombs
@@bomb:
    lhu     a2, 0(s4)
    li      v0, TextNoBomb
    beqz    a2, @@return
    li      v1, 0
    jal     FarmPay
    li      a3, 1
    beqz    v0, @@bomb
    addiu   s4, s4, 2
    lhu     v1, -2(s4)
    lui     v0, hi(BOMB_PTR)
    lw      v0, lo(BOMB_PTR)(v0)
    sh      v1, BOMB_ITEM(v0)
    li      v0, FarmGot
    sw      v1, FARM_BOMB_AT(v0)
    li      v0, TextBombPaid
    li      v1, 1
@@return:
    lw      s4, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; What it brought. s0 = hud, s1 = font; s2 = FarmGot, s3 = number of the item or machine
DrawFarmReport:
    addiu   sp, sp, -0x10
    sw      ra, 0x08(sp)
    li      s2, FarmGot
    li      s3, 0
@@item:
    lhu     a1, 0(s2)
    beqz    a1, @@items_done
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    lui     v0, hi(SAVE_PTR)
    jal     GetItemName
    lw      a0, lo(SAVE_PTR)(v0)
    move    t0, v0
    li      a3, FormatText
    jal     FarmPlace
    nop
    jal     DrawText
    move    a0, s1
    lhu     t0, 2(s2)
    li      a3, FormatSetMany
    jal     FarmPlace
    nop
    addiu   a1, a1, FARM_MANY_DX
    jal     DrawText
    move    a0, s1
    addiu   s3, s3, 1
    slti    v0, s3, FARM_SHOWN
    bnez    v0, @@item
    addiu   s2, s2, 4
@@items_done:

    li      s3, 0
@@machine:
    li      s2, FarmGot
    sll     v0, s3, 2
    addu    v0, v0, s2
    lw      v0, FARM_PAID_AT(v0)
    beqz    v0, @@next_machine
    sw      v0, 0x0C(sp)
    li      v0, C_YELLOW
    sb      v0, FONT_STYLE+2(s1)
    li      v0, FarmNames + 4*4
    sll     v1, s3, 2
    addu    v0, v0, v1
    lw      a3, 0(v0)
    li      a2, FARM_PAID_Y
    jal     FarmColumn
    move    v1, s3
    jal     DrawText
    move    a0, s1
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    lui     v0, hi(SAVE_PTR)
    lw      a0, lo(SAVE_PTR)(v0)
    jal     GetItemName
    lw      a1, FARM_BOMB_AT(s2)
    move    t0, v0
    lw      a3, 0x0C(sp)
    li      a2, FARM_PAID_Y + 14
    jal     FarmColumn
    move    v1, s3
    jal     DrawText
    move    a0, s1
@@next_machine:
    addiu   s3, s3, 1
    slti    v0, s3, 3
    bnez    v0, @@machine
    nop

    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      s2, FarmGot
    lw      t0, FARM_TOTAL_AT(s2)
    li      a3, TextFarmFull
    li      v1, C_RED
    lw      v0, FARM_FULL_AT(s2)
    bnez    v0, @@text
    nop
    li      a3, FormatFarmTotal
    li      v1, C_GREEN
    bnez    t0, @@text
    nop
    li      a3, TextFarmNothing
    li      v1, C_WHITE
@@text:
    sb      v1, FONT_STYLE+2(s1)
    li      a1, FARM_X
    li      a2, FARM_TEXT_Y
    jal     DrawText
    move    a0, s1
    li      a1, FARM_KEYS_X
    li      a2, FARM_TEXT_Y
    li      a3, TextFarmKeys
    jal     DrawColoured
    li      t4, C_WHITE

    lw      ra, 0x08(sp)
    jr      ra
    addiu   sp, sp, 0x10

; s3 = number of the item: a1 = x, a2 = y, in three columns
FarmPlace:
    li      v0, FARM_ROWS
    divu    s3, v0
    mfhi    a2
    li      v0, FARM_STEP
    mflo    v1                      ; the column
    mult    a2, v0
    mflo    a2
    addiu   a2, a2, FARM_Y
; v1 = column: a1 = x
FarmColumn:
    li      v0, FARM_COLUMN
    mult    v1, v0
    mflo    a1
    jr      ra
    addiu   a1, a1, FARM_X

.align 4
; Lists: offset in the save; which level of the farm it needs, from, to; items
FarmLists:
    .halfword SAVE_ORE              :: .byte 2, 0, 255, 4
    .halfword SAVE_ORE + 8          :: .byte 2, 1, 255, 4
    .halfword SAVE_ORE + 16         :: .byte 2, 2, 255, 4
    .halfword SAVE_INSECTS          :: .byte 3, 0, 255, 4
    .halfword SAVE_INSECTS + 8      :: .byte 3, 1, 255, 4
    .halfword SAVE_INSECTS + 16     :: .byte 3, 2, 255, 4
    .halfword SAVE_MUSHROOMS        :: .byte 4, 1, 1, 6
    .halfword SAVE_MUSHROOMS + 12   :: .byte 4, 2, 2, 6
    .halfword SAVE_MUSHROOMS + 24   :: .byte 4, 3, 3, 6
    .halfword SAVE_HONEY            :: .byte 5, 8, 255, 5     ; the hive is the highest bit
    .halfword 0
.align 4
; Machines: bit in the farm's levels, flag of its use; pay; the game's function; where the text goes
FarmMachines:
    .halfword 4, 0x61
    .word   FarmPayTree, DrawTree, FarmGot + FARM_PAID_AT
    .halfword 1, 0x40
    .word   FarmPayNet, DrawNet, FarmGot + FARM_PAID_AT + 4
    .halfword 2, 0x3E
    .word   FarmPayBomb, DrawBomb, FarmGot + FARM_PAID_AT + 8
FarmMachinesEnd:
FarmBombs:      .halfword 70, 68, 69, 67, 0     ; the one that brings the most first: 8, 6, 4 and 2
FarmSeeds:      .byte 71, 131, 132, 135, 150, 151, 152, 155, 157, 158   ; what the game takes
.align 4
FarmNames:      .word TextFarm, TextField1, TextField2, TextField3, TextTree, TextNet, TextBomb
FarmHelp:                           ; for the harvest, a field and a machine: help, buttons
    .word HelpHarvest, KeysHarvest, HelpField, KeysField, HelpMachine, KeysMachine
FarmRow:        .word 0             ; the game writes its first byte
FarmSay:        .word 0             ; what was done last, or 0
FarmSkip:       .word 0             ; machines that are off, by their bits
FarmSeedAt:     .word 0             ; place in FarmSeeds
FarmSeed:       .word 0             ; the item, or 0 if there is none
; As OptionsWindow in settings.asm
FarmWindow:
    .halfword 8, 16, 464, 242
    .byte 14, 14, C_WHITE, 3
    .halfword FARM_X, FARM_Y, FARM_ROW, 1
    .word 0, 0x8000C040
    .halfword 14, FARM_Y - 2, 452, 18, FARM_X, 26
TextFarmMenu:   .asciiz "Kokoto Farm"
TextFarm:       .asciiz "Harvest All"
TextFarmTitle:  .asciiz "Farm Harvest"
TextField1:     .asciiz "Field 1"
TextField2:     .asciiz "Field 2"
TextField3:     .asciiz "Field 3"
TextTree:       .asciiz "Bug Tree"
TextNet:        .asciiz "Casting Machine"
TextBomb:       .asciiz "Mining Bomb"
FormatMoney:    .asciiz "%dz"
FormatWaiting:  .asciiz "%d items ready"
FormatReady:    .asciiz "%s: ready"
FormatGrowing:  .asciiz "%s: growing"
FormatSeed:     .asciiz "< %s >  you have %d"
FormatFed:      .asciiz "Fertilizer %d/2"
TextEmpty:      .asciiz "Empty"
TextLocked:     .asciiz "Not built yet"
TextUsed:       .asciiz "Done. Works again after a quest"
TextTreeCost:   .asciiz "Costs 300z"
TextNetCost:    .asciiz "Costs 3 Nets"
FormatBombCost: .asciiz "Costs 1 %s"
TextTreePaid:   .asciiz "Paid 300z"
TextNoMoney:    .asciiz "It needs 300z"
TextNetPaid:    .asciiz "Used 3 Nets"
TextNoNets:     .asciiz "It needs 3 Nets"
TextBombPaid:   .asciiz "1 %s"
TextNoBomb:     .asciiz "No Barrel Bomb"
TextPlanted:    .asciiz "Planted. It grows during your next quest."
TextTaken:      .asciiz "Something grows here already."
TextNoSeed:     .asciiz "No seeds in your box or pouch"
TextFed:        .asciiz "Fertilized."
TextFedAll:     .asciiz "It has all the fertilizer it can take."
TextNoDung:     .asciiz "You need Dung or Wyvern Droppings."
TextAllDone:    .asciiz "All fields are done, as far as your items went."
TextAllNone:    .asciiz "Nothing to do, or no items for it."
HelpHarvest:    .asciiz "Everything goes straight into your item box."
HelpField:      .asciiz "Left, right: seed. Items come from your box, then your pouch."
HelpMachine:    .asciiz "Part of Harvest All while it is on."
KeysHarvest:    .asciiz "~B01 Harvest   ~B00 Close"
KeysField:      .asciiz "~B01 Plant  ~B03 Fertilize  ~B02 Both, all fields  ~B00 Close"
KeysMachine:    .asciiz "~B01 On or off   ~B00 Close"
FormatFarmTotal: .asciiz "%d items are in your item box."
TextFarmNothing: .asciiz "Nothing. Finish a quest first"
TextFarmFull:   .asciiz "The box is too full. The rest is here."
TextFarmKeys:   .asciiz "~B00 Back"
.align 4
