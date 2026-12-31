; Drawing the materials screens, part of screens.asm. In all of these: s0 = hud, s1 = font, s2 = Screens.

; (a0 = hud). In the function: s3 = row, s4 = entry, s5 = y, s6 and s7 for the parts below.
DrawScreens:
    addiu   sp, sp, -0x80
    sw      ra, 0x7C(sp)
    sw      s0, 0x78(sp)
    sw      s1, 0x74(sp)
    sw      s2, 0x70(sp)
    sw      s3, 0x6C(sp)
    sw      s4, 0x68(sp)
    sw      s5, 0x64(sp)
    sw      s6, 0x60(sp)
    sw      s7, 0x5C(sp)
    move    s0, a0
    li      s2, Screens
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x58(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x54(sp)
    lbu     v0, HUD_LAYER(s0)
    sw      v0, 0x50(sp)
    li      v0, LAYER_HUD + DROPS_LAYER
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER
    sb      v0, FONT_LAYER(s1)
    jal     LoadColours
    nop

    li      s4, DropBacks           ; the windows let the game shine through
@@back:
    lhu     a1, 0(s4)
    lhu     a2, 2(s4)
    lhu     a3, 4(s4)
    lhu     t0, 6(s4)
    li      t1, DROPS_BACK_R
    li      t2, DROPS_BACK_G
    li      t3, DROPS_BACK_B
    jal     FillRect
    move    a0, s0
    addiu   s4, s4, 8
    li      v0, DropBacksEnd
    bne     s4, v0, @@back
    nop

    li      a1, DROPS_X
    li      a2, DROPS_TABS_Y
    li      a3, DROPS_TABS_W
    li      t0, DROPS_TABS_H
    li      t1, 0xFF
    jal     DrawCardBox
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    li      a1, DROPS_X + 12
    li      a2, DROPS_TABS_Y + 7
    li      a3, TextL
    jal     DrawColoured
    li      t4, C_WHITE
    li      a1, DROPS_X + DROPS_TABS_W - 26
    li      a2, DROPS_TABS_Y + 7
    li      a3, TextR
    jal     DrawColoured
    li      t4, C_WHITE
    li      s3, 0
    li      s4, ScreenTabs
@@tab:
    lw      v0, T_TAB(s2)
    bne     v0, s3, @@tab_name
    li      t4, C_POOR
    lhu     a1, 4(s4)
    addiu   a1, a1, -8
    lhu     a3, 6(s4)
    addiu   a3, a3, 16
    li      a2, DROPS_TABS_Y + 6
    li      t0, 16
    li      t1, 0
    li      t2, 128
    li      t3, 48
    jal     FillRect
    move    a0, s0
    li      t4, C_WHITE
@@tab_name:
    lhu     a1, 4(s4)
    li      a2, DROPS_TABS_Y + 7
    jal     DrawColoured
    lw      a3, 0(s4)
    addiu   s3, s3, 1
    sltiu   v0, s3, SCREEN_TABS
    bnez    v0, @@tab
    addiu   s4, s4, 8

    ; The window on the left, with a title and the chosen row
    lw      v0, T_TAB(s2)
    li      a2, TextWishTitle
    li      v1, TAB_WISHES
    beq     v0, v1, @@title
    nop
    li      a2, TextFormTitle
    bnez    v0, @@title
    nop
    jal     PieceName
    lw      a0, T_PIECE(s2)
    move    a2, v0
@@title:
    lw      v0, T_ROW(s2)
    li      v1, LIST_ROWS
    divu    v0, v1
    mfhi    a3                      ; its place on the page
    subu    s3, v0, a3              ; the first row of the page
    lw      v0, T_COUNT(s2)
    bnez    v0, @@any
    nop
    li      a3, -1
@@any:
    li      a1, ListWindow
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    li      s5, LIST_Y
@@row:
    lw      v0, T_COUNT(s2)
    slt     v0, s3, v0
    beqz    v0, @@rows_done
    lw      v0, T_TAB(s2)
    sll     v0, v0, 2
    li      v1, RowDrawers
    addu    v1, v1, v0
    lw      v1, 0(v1)
    jalr    v1
    nop
    addiu   s3, s3, 1
    addiu   s5, s5, DROPS_LIST_STEP
    slti    v0, s5, LIST_Y + LIST_ROWS*DROPS_LIST_STEP
    bnez    v0, @@row
    nop
@@rows_done:

    lw      v0, T_TAB(s2)
    sll     v0, v0, 2
    li      v1, PageDrawers
    addu    v1, v1, v0
    lw      v1, 0(v1)
    jalr    v1                      ; s4 = the keys to show
    nop

    li      a1, DROPS_X
    li      a2, DROPS_KEYS_Y
    li      a3, DROPS_TABS_W
    li      t0, 26
    li      t1, 0xFF
    jal     DrawCardBox
    move    a0, s0
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      a1, DROPS_X + 14
    li      a2, DROPS_KEYS_Y + 6
    move    a3, s4
    jal     DrawColoured
    li      t4, C_WHITE

    lw      v0, 0x50(sp)
    sb      v0, HUD_LAYER(s0)
    lw      v0, 0x54(sp)
    sb      v0, FONT_LINE(s1)
    lw      v0, 0x58(sp)
    sw      v0, FONT_STYLE(s1)
    lw      s7, 0x5C(sp)
    lw      s6, 0x60(sp)
    lw      s5, 0x64(sp)
    lw      s4, 0x68(sp)
    lw      s3, 0x6C(sp)
    lw      s2, 0x70(sp)
    lw      s1, 0x74(sp)
    lw      s0, 0x78(sp)
    lw      ra, 0x7C(sp)
    jr      ra
    addiu   sp, sp, 0x80

; (a0 = piece or 0): v0 = its name
PieceName:
    li      v0, TextEverything
    beqz    a0, @@return
    andi    a2, a0, 0xFFFF
    srl     a1, a0, 16
    j       GetPieceName
    andi    a1, a1, WISH_UPGRADE - 1
@@return:
    jr      ra
    nop

; (a1 = x, a2 = y, a3 = format, t0 to t2 = values, t4 = colour)
DrawFormat:
    sb      t4, FONT_STYLE+2(s1)
    j       DrawText
    move    a0, s1

; (a1 = x, a2 = y, t0 = text, t1 = letters there is room for, up to 43, t4 = colour): one that is longer goes
; to its end and back, a letter at a time
DrawFitted:
    addiu   sp, sp, -0x50
    sw      ra, 0x4C(sp)
    li      t2, 0
@@length:
    addu    v0, t0, t2
    lbu     v0, 0(v0)
    bnez    v0, @@length
    addiu   t2, t2, 1
    addiu   t2, t2, -1
    subu    t3, t2, t1              ; letters too many
    blez    t3, @@draw
    sw      a1, 0x48(sp)
    sw      a2, 0x44(sp)
    sw      t4, 0x40(sp)
    sw      t0, 0x3C(sp)
    sw      t1, 0x38(sp)
    jal     MicroTime
    sw      t3, 0x34(sp)
    lw      t3, 0x34(sp)
    srl     v0, v0, SCROLL_SPEED
    addiu   t5, t3, SCROLL_WAIT     ; steps from one end until it leaves the other
    sll     v1, t5, 1
    divu    v0, v1
    mfhi    v0
    slt     v1, v0, t5
    bnez    v1, @@there
    addiu   t6, v0, -SCROLL_WAIT
    subu    t6, t6, t5
    bltzl   t6, @@back
    li      t6, 0
@@back:
    b       @@from
    subu    t6, t3, t6
@@there:
    bltzl   t6, @@from
    li      t6, 0
@@from:
    lw      t0, 0x3C(sp)
    addu    t0, t0, t6
    lw      t1, 0x38(sp)
    addiu   t2, sp, 0x08
@@letter:
    lbu     v0, 0(t0)
    sb      v0, 0(t2)
    addiu   t0, t0, 1
    addiu   t1, t1, -1
    bnez    t1, @@letter
    addiu   t2, t2, 1
    sb      zero, 0(t2)
    addiu   t0, sp, 0x08
    lw      a1, 0x48(sp)
    lw      a2, 0x44(sp)
    lw      t4, 0x40(sp)
@@draw:
    li      a3, FormatText
    jal     DrawFormat
    nop
    lw      ra, 0x4C(sp)
    jr      ra
    addiu   sp, sp, 0x50

; (a0 = item): v0 = its name
ItemName:
    move    a1, a0
    lui     v0, hi(SAVE_PTR)
    j       GetItemName
    lw      a0, lo(SAVE_PTR)(v0)

; (a2 = title): the window on the right, then the text size for its rows
DrawRight:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a1, DropItemsWindow
    li      a3, -1
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (s3 = entry of Mats, a1 = x of the name, a2 = y, a3 = x of the numbers): a material, green if there is enough
DrawMaterial:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a1, 0x18(sp)
    sw      a2, 0x14(sp)
    sw      a3, 0x10(sp)
    sll     v0, s3, 2
    li      v1, Mats
    addu    v1, v1, v0
    lhu     a0, 0(v1)
    lhu     t0, 2(v1)
    sw      t0, 0x0C(sp)
    sll     v0, a0, 1
    li      v1, Have
    addu    v1, v1, v0
    lhu     v1, 0(v1)
    sw      v1, 0x08(sp)
    sltu    v0, v1, t0
    li      t4, C_GREEN
    bnezl   v0, @@colour
    li      t4, C_LIGHT
@@colour:
    jal     ItemName
    sw      t4, 0x04(sp)
    move    t0, v0
    lw      a1, 0x18(sp)
    lw      a2, 0x14(sp)
    li      a3, FormatText
    jal     DrawFormat
    lw      t4, 0x04(sp)
    lw      a1, 0x10(sp)
    lw      a2, 0x14(sp)
    li      a3, FormatHave
    lw      t0, 0x08(sp)
    lw      t1, 0x0C(sp)
    jal     DrawFormat
    lw      t4, 0x04(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Rows on the left: s3 = row, s5 = y
MaterialRow:
    li      a1, DROPS_X + 14
    move    a2, s5
    j       DrawMaterial
    li      a3, DROPS_X + 14 + 102

WishRow:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s4, 0x08(sp)
    li      s4, C_YELLOW
    beqz    s3, @@name
    li      a0, 0
    sll     v0, s3, 2
    li      v1, Wishes - 4
    addu    v1, v1, v0
    lw      a0, 0(v1)
    sw      a0, 0x04(sp)
    jal     AddPiece                ; only to know if there is enough; Mats is made anew for the right side
    sw      zero, T_MATS(s2)
    li      s4, C_LIGHT
    bnezl   v0, @@coloured
    li      s4, C_GREEN
@@coloured:
    lw      a0, 0x04(sp)
@@name:
    jal     PieceName
    nop
    move    t0, v0
    li      a1, DROPS_X + 14
    move    a2, s5
    li      a3, FormatText
    jal     DrawFormat
    move    t4, s4
    lw      s4, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

FormRow:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, ScreensKeep
    addu    v0, v0, s3
    lbu     t0, 0(v0)
    li      t4, C_WHITE
    li      a3, FormatText
    li      v0, FORM_RARITY
    beq     s3, v0, @@rarity
    sltiu   v0, s3, FORM_BOWGUN
    beqz    v0, @@choice
    nop
    jal     SkillName
    move    a0, t0
    li      t4, C_YELLOW
    move    t0, v0
    lbu     v0, 0(v1)
    beqzl   v0, @@skill_format
    li      t4, C_GREY
@@skill_format:
    li      a3, FormatText
    b       @@draw
    nop
@@choice:
    addiu   v0, s3, -FORM_BOWGUN    ; two texts each
    sll     v0, v0, 1
    addu    v0, v0, t0
    li      v1, FORM_SEARCH
    beql    s3, v1, @@text
    li      v0, 6
@@text:
    sll     v0, v0, 2
    li      v1, FormTexts
    addu    v1, v1, v0
    b       @@draw
    lw      t0, 0(v1)
@@rarity:
    li      a3, FormatRarity
@@draw:
    li      a1, DROPS_X + 14
    jal     DrawFormat
    move    a2, s5
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = number in the list of skills, 0 for none): v0 = its name, v1 = that number's low byte in memory
SkillName:
    li      v1, PickNow
    sb      a0, 0(v1)
    beqz    a0, NoSkillName
    sll     v0, a0, 1
    addu    v0, v0, a0
    li      a1, Skills - PICK_SIZE
    addu    a1, a1, v0
    lbu     a1, 2(a1)
SkillText:                          ; (a1 = skill)
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    addiu   a1, a1, TEXT_SKILLS
    lui     v0, hi(SAVE_PTR)
    jal     GetText
    lw      a0, lo(SAVE_PTR)(v0)
    li      v1, PickNow
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
NoSkillName:
    li      v0, TextPickSkill
    jr      ra
    nop

; The right side. They return s4 = the keys.

; What the chosen material is, and where it comes from
MaterialsPage:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    lw      v0, T_COUNT(s2)
    bnez    v0, @@any
    li      s4, 0
    jal     DrawRight
    li      a2, 0
    li      a1, DROPS_ITEMS_X + 14
    li      a2, DROPS_Y + 28
    lw      v0, T_PIECE(s2)
    li      t0, TextNoWish
    beqz    v0, @@nothing
    nop
    li      t0, TextNoMaterials
@@nothing:
    li      v0, Wishes
    lw      v0, 0(v0)
    beqz    v0, @@say
    lw      v1, T_PIECE(s2)
    bnez    v1, @@say
    nop
    li      t0, TextHaveAll
@@say:
    li      a3, FormatText
    jal     DrawFormat
    li      t4, C_YELLOW
    b       @@keys
    nop
@@any:
    lw      v0, T_ROW(s2)
    sll     v0, v0, 2
    li      v1, Mats
    addu    s7, v1, v0
    jal     ItemName
    lhu     a0, 0(s7)
    jal     DrawRight
    move    a2, v0
    lhu     v0, 0(s7)
    sll     v0, v0, 1
    li      v1, Have
    addu    v1, v1, v0
    lhu     t0, 0(v1)
    lhu     t1, 2(s7)
    li      a1, DROPS_ITEMS_X + 14
    li      a2, DROPS_Y + 28
    li      a3, FormatHaveNeed
    jal     DrawFormat
    li      t4, C_YELLOW

    li      s6, Sources + 1         ; the rows of this page
    lw      s7, T_SPAGE(s2)
    move    t0, s7
@@skip:
    beqz    t0, @@skipped
    addiu   t0, t0, -1
    addiu   s6, s6, 1
@@letter:
    lbu     v0, 0(s6)
    bnez    v0, @@letter
    addiu   s6, s6, 1
    b       @@skip
    nop
@@skipped:
    li      s5, DROPS_ITEM_Y
@@row:
    lw      v0, T_SCOUNT(s2)
    slt     v0, s7, v0
    beqz    v0, @@keys
    lbu     v0, 0(s6)
    addiu   s6, s6, 1
    beqz    v0, @@text              ; no chance to show
    li      s4, C_LIGHT
    slti    v1, v0, DROP_COMMON
    beqz    v1, @@chance
    li      s4, C_WHITE
    slti    v1, v0, DROP_FAIR
    beqz    v1, @@chance
    li      s4, C_GREEN
    slti    v1, v0, DROP_UNCOMMON
    beqz    v1, @@chance
    li      s4, C_YELLOW
    li      s4, C_ORANGE
@@chance:
    li      a1, DROPS_ITEMS_X + 14 + DROPS_CHANCE_DX
    move    a2, s5
    li      a3, FormatChance
    move    t0, v0
    jal     DrawFormat
    move    t4, s4
@@text:
    li      a1, DROPS_ITEMS_X + 14
    move    a2, s5
    move    t0, s6
    lbu     v0, -1(s6)
    li      t1, SOURCE_LETTERS
    beqzl   v0, @@fitted
    li      t1, SOURCE_LETTERS_FREE
@@fitted:
    jal     DrawFitted
    li      t4, C_LIGHT
@@end:
    lbu     v0, 0(s6)
    bnez    v0, @@end
    addiu   s6, s6, 1
    addiu   s7, s7, 1
    addiu   s5, s5, DROPS_ROW_STEP
    slti    v0, s5, DROPS_ITEM_Y + SOURCE_ROWS*DROPS_ROW_STEP
    bnez    v0, @@row
    nop
@@keys:
    lw      v0, T_SCOUNT(s2)
    lw      v1, T_COUNT(s2)
    beqz    v1, @@keys_text
    li      v1, SOURCE_ROWS
    sltiu   t0, v0, SOURCE_ROWS + 1
    bnez    t0, @@keys_text
    addiu   v0, v0, SOURCE_ROWS - 1
    divu    v0, v1
    mflo    t1
    lw      v0, T_SPAGE(s2)
    divu    v0, v1
    mflo    t0
    addiu   t0, t0, 1
    li      a1, DROPS_ITEMS_X + DROPS_ITEMS_W - 38
    li      a2, DROPS_Y + 28
    li      a3, FormatPage
    jal     DrawFormat
    li      t4, C_LIGHT
@@keys_text:
    lw      a0, T_PIECE(s2)
    li      s4, KeysAll
    beqz    a0, @@return
    nop
    jal     IsWished
    nop
    li      s4, KeysWish
    beqz    v0, @@return
    nop
    li      s4, KeysUnwish
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; What the chosen wish needs
WishesPage:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    jal     GetWish
    nop
    sw      v0, 0x18(sp)
    jal     ListMaterials
    move    a0, v0
    jal     PieceName
    lw      a0, 0x18(sp)
    jal     DrawRight
    move    a2, v0
    lw      v0, 0x18(sp)
    bnez    v0, @@piece
    srl     a1, v0, 16
    li      a3, TextStillNeeded
    lw      v0, T_MATS(s2)
    bnez    v0, @@heading
    nop
    li      v0, Wishes
    lw      v0, 0(v0)
    li      a3, TextNoWish
    beqz    v0, @@heading
    nop
    li      a3, TextHaveAll
    b       @@heading
    nop
@@piece:
    sw      a1, 0x14(sp)
    andi    a1, a1, WISH_UPGRADE - 1
    jal     GetPiecePrice
    andi    a2, v0, 0xFFFF
    srl     t0, v0, 1
    lw      v0, 0x14(sp)
    li      a3, FormatMake
    andi    v0, v0, WISH_UPGRADE
    beqz    v0, @@heading
    nop
    li      a3, FormatUpgrade
@@heading:
    li      a1, DROPS_ITEMS_X + 14
    li      a2, DROPS_Y + 28
    jal     DrawFormat
    li      t4, C_YELLOW
    li      s3, 0
    li      s5, DROPS_ITEM_Y
@@material:
    lw      v0, T_MATS(s2)
    slt     v1, s3, v0
    beqz    v1, @@keys
    li      v1, SOURCE_ROWS - 1
    bne     s3, v1, @@draw          ; the last line says how many more, if there are
    subu    t0, v0, s3
    sltiu   v0, t0, 2
    bnez    v0, @@draw
    nop
    li      a1, DROPS_ITEMS_X + 14
    move    a2, s5
    li      a3, FormatMore
    jal     DrawFormat
    li      t4, C_GREY
    b       @@keys
    nop
@@draw:
    li      a1, DROPS_ITEMS_X + 14
    move    a2, s5
    jal     DrawMaterial
    li      a3, DROPS_ITEMS_X + 14 + 150
    addiu   s3, s3, 1
    b       @@material
    addiu   s5, s5, DROPS_ROW_STEP
@@keys:
    li      s4, KeysWishAll
    lw      v0, 0x18(sp)
    beqz    v0, @@return
    nop
    li      s4, KeysWishes
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The search: what it is, the skills to choose from, or a set
SearchPage:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    lw      v0, T_MODE(s2)
    li      v1, MODE_SETS
    beq     v0, v1, @@set
    nop
    bnez    v0, @@skills
    nop
    jal     DrawRight
    li      a2, 0
    li      s4, SearchHelp
    li      s5, DROPS_Y + 14
@@help:
    lw      t0, 0(s4)
    beqz    t0, @@found
    li      a1, DROPS_ITEMS_X + 14
    move    a2, s5
    li      a3, FormatText
    jal     DrawFormat
    li      t4, C_LIGHT
    addiu   s5, s5, DROPS_LIST_STEP
    b       @@help
    addiu   s4, s4, 4
@@found:
    lw      v0, T_RESULTS(s2)
    li      v1, -1
    beq     v0, v1, @@form_keys
    li      t4, C_YELLOW
    li      a3, FormatFound
    move    t0, v0
    bgtz    v0, @@answer
    nop
    li      t4, C_ORANGE
    li      a3, TextNoSets
    beqz    v0, @@answer
    nop
    li      a3, TextChooseSkill
@@answer:
    li      a1, DROPS_ITEMS_X + 14
    jal     DrawFormat
    addiu   a2, s5, 8
@@form_keys:
    li      s4, KeysForm
    b       @@return
    nop

@@skills:                           ; the page with the chosen one
    jal     DrawRight
    li      a2, 0
    lw      v0, T_PICK(s2)
    li      v1, SOURCE_ROWS
    divu    v0, v1
    mfhi    s6
    subu    s3, v0, s6
    li      v0, DROPS_ROW_STEP
    mult    s6, v0
    mflo    a2
    addiu   a2, a2, DROPS_Y + 16
    li      a1, DROPS_ITEMS_X + 8
    li      a3, DROPS_ITEMS_W - 16
    li      t0, DROPS_ROW_STEP
    li      t1, 0
    li      t2, 128
    li      t3, 48
    jal     FillRect
    move    a0, s0
    li      s5, DROPS_Y + 16
    addiu   s6, s3, SOURCE_ROWS
@@skill:
    sltiu   v0, s3, SKILLS_MOST + 1
    beqz    v0, @@skill_keys
    nop
    jal     SkillName
    move    a0, s3
    move    t0, v0
    li      a1, DROPS_ITEMS_X + 14
    move    a2, s5
    li      a3, FormatText
    jal     DrawFormat
    li      t4, C_WHITE
    beqz    s3, @@next_skill
    sll     v0, s3, 1
    addu    v0, v0, s3
    li      v1, Skills - PICK_SIZE
    addu    v1, v1, v0
    lbu     t0, 1(v1)
    li      a1, DROPS_ITEMS_X + 14 + 200
    move    a2, s5
    li      a3, FormatPoints
    jal     DrawFormat
    li      t4, C_GREY
@@next_skill:
    addiu   s3, s3, 1
    bne     s3, s6, @@skill
    addiu   s5, s5, DROPS_ROW_STEP
@@skill_keys:
    li      s4, KeysSkills
    b       @@return
    nop

@@set:
    li      a1, FormatSetTitle
    addiu   a0, sp, 0
    lw      a2, T_RESULT(s2)
    addiu   a2, a2, 1
    jal     Sprintf
    lw      a3, T_RESULTS(s2)
    jal     DrawRight
    addiu   a2, sp, 0
    li      s7, WayPieces
    lw      v0, T_PLACE(s2)
    li      v1, DROPS_ROW_STEP
    mult    v0, v1
    mflo    a2
    addiu   a2, a2, DROPS_ITEM_Y
    li      a1, DROPS_ITEMS_X + 8
    li      a3, DROPS_ITEMS_W - 16
    li      t0, DROPS_ROW_STEP
    li      t1, 0
    li      t2, 128
    li      t3, 48
    jal     FillRect
    move    a0, s0
    lw      v0, T_PLACE(s2)
    sll     v0, v0, 1
    addu    v0, v0, s7
    lhu     v0, 0(v0)
    li      a3, TextAnyFits
    beqz    v0, @@fits
    nop
    li      a3, FormatFits
    li      v0, Scan
    lw      t0, SC_RANK(v0)
    addiu   t0, t0, 1
    lw      t1, SC_COUNT(v0)
@@fits:
    li      a1, DROPS_ITEMS_X + 14
    li      a2, DROPS_Y + 28
    jal     DrawFormat
    li      t4, C_YELLOW
    li      a0, TreeSums
    li      a1, 0
    jal     ClearBytes
    li      a2, 72
    li      s5, DROPS_ITEM_Y
    li      s3, 0
@@part:
    li      v0, SearchKinds
    addu    v0, v0, s3
    lbu     s6, 0(v0)               ; kind
    sll     v0, s3, 1
    addu    v0, v0, s7
    lhu     s4, 0(v0)
    beqz    s4, @@nothing
    move    a0, s6
    jal     AddSkills
    move    a1, s4
    lhu     a1, 0(s7)               ; Torso Inc: the chest once more
    beqz    v0, @@added
    li      a0, 2
    beqz    a1, @@added
    nop
    jal     AddSkills
    nop
@@added:
    move    a0, s6
    jal     GearBit
    move    a1, s4
    li      t0, Owned
    addu    t0, t0, v0
    lbu     v0, 0(t0)
    and     v0, v0, v1
    li      t4, C_GREEN
    li      t2, TextOwned
    bnez    v0, @@state
    lbu     v0, ARMOR_KINDS*GEAR_BITS(t0)
    and     v0, v0, v1
    li      t4, C_WHITE
    li      t2, TextCanMake
    bnez    v0, @@state
    nop
    li      t4, C_LIGHT
    li      t2, TextMissing
@@state:
    sw      t4, 0x28(sp)
    move    t0, t2
    li      a1, DROPS_ITEMS_X + 14 + 150
    move    a2, s5
    li      a3, FormatText
    jal     DrawFormat
    nop
    move    a1, s6
    jal     GetPieceName
    move    a2, s4
    b       @@name
    lw      t4, 0x28(sp)
@@nothing:
    li      v0, TextAnyPiece
    li      t4, C_GREY
@@name:
    move    t0, v0
    li      a1, DROPS_ITEMS_X + 14
    move    a2, s5
    li      a3, FormatText
    jal     DrawFormat
    nop
    addiu   s3, s3, 1
    sltiu   v0, s3, ARMOR_KINDS
    bnez    v0, @@part
    addiu   s5, s5, DROPS_ROW_STEP

    ; The skills it gives, in two columns
    addiu   s5, s5, 6
    li      s4, SKILL_TREES
    li      s6, 0                   ; how many
@@tree:
    lhu     v0, 0(s4)
    li      v1, 0xFFFF
    beq     v0, v1, @@set_keys
    nop
    li      v1, TreeSums
    addu    v1, v1, v0
    lb      v0, 0(v1)
    li      a1, 0
    addiu   t0, s4, 2
    slti    v1, v0, 0
    bnez    v1, @@bad
    li      t1, 3
    addiu   t0, t0, 6               ; 10, 15, 25: the last one that is reached
@@good:
    lb      v1, 0(t0)
    slt     v1, v0, v1
    beqzl   v1, @@good_next
    lbu     a1, 1(t0)
@@good_next:
    addiu   t1, t1, -1
    bnez    t1, @@good
    addiu   t0, t0, 2
    b       @@reached
    li      s3, C_YELLOW
@@bad:                              ; -25, -15, -10: the first one that is
    lb      v1, 0(t0)
    slt     v1, v1, v0
    beqzl   v1, @@reached
    lbu     a1, 1(t0)
    addiu   t1, t1, -1
    bnez    t1, @@bad
    addiu   t0, t0, 2
@@reached:
    slti    v1, v0, 0
    li      s3, C_YELLOW
    bnezl   v1, @@skill_colour
    li      s3, C_ORANGE
@@skill_colour:
    beqz    a1, @@next_tree
    sltiu   v0, s6, 10
    beqz    v0, @@next_tree
    nop
    jal     SkillText
    nop
    move    t0, v0
    andi    v0, s6, 1
    li      a1, DROPS_ITEMS_X + 14
    bnezl   v0, @@column
    li      a1, DROPS_ITEMS_X + 14 + 134
@@column:
    srl     v0, s6, 1
    li      v1, DROPS_ROW_STEP
    mult    v0, v1
    mflo    a2
    addu    a2, a2, s5
    li      a3, FormatText
    jal     DrawFormat
    move    t4, s3
    addiu   s6, s6, 1
@@next_tree:
    b       @@tree
    addiu   s4, s4, 16
@@set_keys:
    li      s4, KeysSets
@@return:
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = kind of armor, a1 = ID): adds its points to TreeSums. v0 = 1 if it has Torso Inc.
AddSkills:
    sll     v0, a0, 2
    li      v1, ArmorTables
    addu    v1, v1, v0
    lw      v1, 0(v1)
    li      v0, ARMOR_SIZE
    mult    a1, v0
    mflo    v0
    addu    t0, v1, v0
    li      t1, 5
    li      v0, 0
@@next:
    lbu     t2, ARMOR_SKILLS(t0)
    lb      t3, ARMOR_SKILLS+1(t0)
    li      v1, TREE_TORSO_INC
    beql    t2, v1, @@add
    li      v0, 1
@@add:
    li      v1, TreeSums
    addu    v1, v1, t2
    lb      t4, 0(v1)
    addu    t4, t4, t3
    sb      t4, 0(v1)
    addiu   t1, t1, -1
    bnez    t1, @@next
    addiu   t0, t0, 2
    jr      ra
    nop

.align 4
RowDrawers:     .word MaterialRow, WishRow, FormRow
PageDrawers:    .word MaterialsPage, WishesPage, SearchPage
ScreenTabs:                         ; name, x, width
    .word TabMaterials
    .halfword 86, 54
    .word TabWishlist
    .halfword 210, 48
    .word TabSets
    .halfword 326, 60
FormTexts:      .word TextMelee, TextBowgun, 0, 0, TextAnyPieces, TextMyPieces, TextSearch
SearchHelp:     .word TextHelp1, TextHelp2, TextHelp3, TextHelp4, TextHelp5, 0
TreeSums:       .fill 72                    ; s8 per tree
PickNow:        .byte 0
.align 4
ListWindow:                         ; as DropItemsWindow
    .halfword DROPS_X, DROPS_Y, DROPS_LIST_W, DROPS_H
    .byte 14, 14, C_WHITE, 3
    .halfword DROPS_X + 14, LIST_Y, DROPS_LIST_STEP, 1
    .word 0, 0x8000C040
    .halfword DROPS_X + 8, LIST_Y - 1, DROPS_LIST_W - 16, DROPS_LIST_STEP, DROPS_X + 14, DROPS_Y + 9
