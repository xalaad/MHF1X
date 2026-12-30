; The farm's menu and its texts. They are in what the longest quest leaves of its room (main.asm).

; Once a frame while it is open. s0 = menu, s2 = HallMealStep
FarmMenu:
    addiu   sp, sp, -0x30
    sw      s0, 0x2C(sp)
    sw      s3, 0x28(sp)
    sw      s4, 0x24(sp)
    sw      s5, 0x20(sp)
    lw      v0, 0(s2)
    li      v1, FARM_NEW
    bne     v0, v1, @@input
    li      v1, FARM_SHOW
    b       @@refresh               ; the press that opened it does not count
    li      v0, FARM_MENU
@@input:
    lui     s4, hi(PRESSED)
    lhu     s4, lo(PRESSED)(s4)
    bne     v0, v1, @@menu
    andi    v0, s4, BUTTON_CIRCLE | BUTTON_X
    beqz    v0, @@draw
    li      v0, FARM_MENU
    sw      v0, 0(s2)
    jal     MenuSound
    li      a2, SOUND_BACK
    b       @@draw
    nop
@@menu:
    li      s5, FarmRow
    andi    v0, s4, BUTTON_CIRCLE
    beqz    v0, @@move
    nop
    sw      zero, 0(s0)
    jal     MenuSound
    li      a2, SOUND_BACK
    b       @@done
    sb      zero, 8(s0)
@@move:
    lw      s3, 0(s5)
    lui     v0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(v0)
    move    a1, s5
    move    a2, s4
    jal     MoveRow
    li      a3, FARM_LINES
    lw      v0, 0(s5)
    li      v1, FarmSay
    beq     v0, s3, @@buttons
    nop
    b       @@draw
    sw      zero, 0(v1)
@@buttons:
    addiu   a0, s3, -1              ; the field
    sltiu   v0, a0, 3
    bnez    v0, @@field
    andi    v0, s4, BUTTON_X
    beqz    v0, @@draw
    nop
    bnez    s3, @@machine
    nop
    li      a1, FarmHarvest
    jal     FarmDo
    nop
    b       @@refresh
    li      v0, FARM_SHOW
@@machine:
    li      v0, FarmMachines - 4*FARM_MACHINE
    sll     v1, s3, 4
    addu    v0, v0, v1
    lhu     v0, 0(v0)
    li      v1, FarmSkip
    lw      a0, 0(v1)
    xor     v0, v0, a0
    sw      v0, 0(v1)
    jal     MenuSound
    li      a2, SOUND_OK
    b       @@draw
    nop
@@field:
    li      a1, FarmPlant
    bnez    v0, @@do
    andi    v0, s4, BUTTON_SQUARE
    li      a1, FarmFeed
    bnez    v0, @@do
    andi    v0, s4, BUTTON_TRIANGLE
    li      a1, FarmAll
    bnez    v0, @@do
    nop
    andi    v0, s4, BUTTON_SIDES
    beqz    v0, @@draw
    andi    v0, s4, BUTTON_LEFT
    bnez    v0, @@turn
    li      a0, FARM_SEEDS - 1
    li      a0, 1
@@turn:
    jal     NextSeed
    nop
    jal     MenuSound
    li      a2, SOUND_TAB
    li      v1, FarmSay
    b       @@draw
    sw      zero, 0(v1)
@@do:
    jal     FarmDo
    nop
    lw      v0, 0(s2)
@@refresh:
    sw      v0, 0(s2)
    li      v1, FarmSeedAt          ; still the same seed, if there are any left
    lw      v0, 0(v1)
    addiu   v0, v0, FARM_SEEDS - 1
    sw      v0, 0(v1)
    jal     NextSeed
    li      a0, 1
@@draw:
    jal     DrawFarm
    lw      a0, 0(s2)
@@done:
    lw      s5, 0x20(sp)
    lw      s4, 0x24(sp)
    lw      s3, 0x28(sp)
    lw      s0, 0x2C(sp)
    j       MENU_DONE
    addiu   sp, sp, 0x30

; s2 = save here, s3 = row, s4 = y
DrawFarmRows:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      s4, 26
    li      a1, FARM_RIGHT_X
    li      a3, FormatMoney
    lw      t0, SAVE_MONEY(s2)
    jal     FarmText
    li      v1, C_YELLOW
    li      s4, FARM_Y
    li      s3, 0
@@row:
    li      v0, FarmNames
    sll     v1, s3, 2
    addu    v0, v0, v1
    lw      a3, 0(v0)
    li      a1, FARM_X + 4
    jal     FarmText
    li      v1, C_WHITE
    addiu   s5, s3, -1
    bltz    s5, @@harvest
    slti    v0, s5, 3
    beqz    v0, @@machine
    lbu     v0, SAVE_FARM(s2)

    ; A field
    slt     v0, v0, s5
    li      a3, TextLocked
    bnez    v0, @@grey
    sll     v0, s5, 5
    sll     v1, s5, 2
    subu    v0, v0, v1              ; CROPS_SIZE each
    addiu   s5, s2, SAVE_CROPS
    addu    s5, s5, v0
    lhu     t0, 2(s5)
    li      a1, FARM_RIGHT_X
    li      a3, FormatFed
    bnez    t0, @@fed
    li      v1, C_GREEN
    li      v1, C_GREY
@@fed:
    jal     FarmText
    nop
    lhu     a1, 0(s5)
    beqz    a1, @@empty
    nop
    jal     GetItemName
    move    a0, s2
    move    t0, v0
    lhu     v0, CROPS_GROWN(s5)
    li      a3, FormatReady
    bnez    v0, @@state
    li      v1, C_GREEN
    li      a3, FormatGrowing
    b       @@state
    li      v1, C_WHITE
@@empty:
    li      v0, FarmRow
    lw      v0, 0(v0)
    li      a3, TextEmpty
    bne     v0, s3, @@grey
    nop
    li      v0, FarmSeed
    lw      a1, 0(v0)
    li      a3, TextNoSeed
    beqz    a1, @@red
    nop
    jal     GetItemName
    move    a0, s2
    sw      v0, 0x08(sp)
    li      v0, FarmSeed
    jal     FarmHave
    lw      a2, 0(v0)
    move    t1, v0
    lw      t0, 0x08(sp)
    li      a3, FormatSeed
    b       @@state
    li      v1, C_YELLOW

@@harvest:
    jal     FarmReady
    nop
    move    t0, v0
    li      a3, FormatWaiting
    bnez    t0, @@state
    li      v1, C_GREEN
    li      a3, TextFarmNothing
@@grey:
    b       @@state
    li      v1, C_GREY

@@machine:
    addiu   s5, s5, -3
    sll     s5, s5, 4
    li      v0, FarmMachines
    addu    s5, s5, v0
    lbu     v0, SAVE_FARM + 5(s2)
    lhu     v1, 0(s5)
    and     v0, v0, v1
    li      a3, TextLocked
    beqz    v0, @@grey
    move    a0, s2
    li      v0, FarmSkip
    lw      v0, 0(v0)
    and     v0, v0, v1
    li      a3, TOff
    bnez    v0, @@switch
    li      v1, C_GREY
    li      a3, TOn
    li      v1, C_GREEN
@@switch:
    jal     FarmText
    li      a1, FARM_RIGHT_X
    move    a0, s2
    jal     TestFlag
    lhu     a1, 2(s5)
    li      a3, TextUsed
    bnez    v0, @@grey
    slti    v0, s3, 5
    beqz    v0, @@net
    lw      v0, SAVE_MONEY(s2)
    slti    v0, v0, TREE_PRICE
    li      a3, TextNoMoney
    bnez    v0, @@red
    nop
    li      a3, TextTreeCost
    b       @@state
    li      v1, C_WHITE
@@net:
    li      v0, 5
    bne     s3, v0, @@bomb
    nop
    jal     FarmHave
    li      a2, ITEM_NET
    slti    v0, v0, NET_PRICE
    li      a3, TextNoNets
    bnez    v0, @@red
    nop
    li      a3, TextNetCost
    b       @@state
    li      v1, C_WHITE
@@bomb:
    li      s5, FarmBombs
@@kind:
    lhu     a2, 0(s5)
    li      a3, TextNoBomb
    beqz    a2, @@red
    nop
    jal     FarmHave
    addiu   s5, s5, 2
    beqz    v0, @@kind
    lhu     a1, -2(s5)
    jal     GetItemName
    move    a0, s2
    move    t0, v0
    li      a3, FormatBombCost
    b       @@state
    li      v1, C_WHITE
@@red:
    li      v1, C_RED
@@state:
    jal     FarmText
    li      a1, FARM_STATE_X
    addiu   s3, s3, 1
    slti    v0, s3, FARM_LINES
    bnez    v0, @@row
    addiu   s4, s4, FARM_ROW

    ; What was done last or what the row is for, and the buttons
    li      v0, FarmRow
    lw      v0, 0(v0)
    li      s5, FarmHelp
    beqz    v0, @@help
    slti    v0, v0, 4
    bnez    v0, @@help
    addiu   s5, s5, 8
    addiu   s5, s5, 8
@@help:
    li      s4, FARM_SAY_Y
    li      v0, FarmSay
    lw      a3, 0(v0)
    bnez    a3, @@say
    li      v1, C_YELLOW
    lw      a3, 0(s5)
    li      v1, C_LIGHT
@@say:
    jal     FarmText
    li      a1, FARM_X + 4
    li      a1, FARM_X + 4
    li      a2, FARM_TEXT_Y
    lw      a3, 4(s5)
    jal     DrawColoured
    li      t4, C_WHITE
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

