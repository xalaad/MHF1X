; The materials screens: what a piece of equipment needs and where all of that comes from, the wishlist, and a
; search for armor sets with the skills one wants. They are read from the disc when they are opened
; (smith.asm), with everything here as it was assembled. Only the wishes and the search stay in memory.
;
; On the left is always a list, on the right what the chosen row is about.

; From Screens
T_TAB           equ 0
T_ROW           equ 4               ; the game writes its first byte
T_COUNT         equ 8               ; rows on the left
T_PIECE         equ 12              ; of the first tab, or 0 for the whole wishlist
T_MATS          equ 16              ; how many are in Mats
T_ITEM          equ 20              ; whose rows are in Sources
T_SCOUNT        equ 24
T_SPAGE         equ 28              ; the first one shown
T_MODE          equ 32              ; of the search: 0 its form, 1 the list of skills, 2 the ways
T_PICK          equ 36              ; in the list of skills
T_RESULTS       equ 40              ; ways found, or -1 not searched, -2 no skill chosen
T_RESULT        equ 44              ; the way shown
T_PLACE         equ 48              ; the chosen part in it; the game writes its first byte
TAB_MATERIALS   equ 0
TAB_WISHES      equ 1
TAB_SEARCH      equ 2
SCREEN_TABS     equ 3
MODE_SKILLS     equ 1
MODE_SETS       equ 2

LIST_ROWS       equ 9
LIST_Y          equ (DROPS_Y + 42)
MATS_MOST       equ 44
SOURCE_ROWS     equ 11
SOURCE_LETTERS  equ 37              ; that fit in a row beside the chance
SOURCE_LETTERS_FREE equ 43          ; and without one
SOURCES_SIZE    equ 2048
FORM_ROWS       equ 7
FORM_BOWGUN     equ 3
FORM_RARITY     equ 4
RARITY_MOST     equ 7               ; no armor of this game is rarer
FORM_MINE       equ 5
FORM_SEARCH     equ 6
PICK_SIZE       equ 3               ; of Skills: u8 tree, points, skill
GEAR_BITS       equ 40              ; bytes per kind of armor in Owned, CanMake and Forged
ARMOR_KINDS     equ 5
HAVE_SIZE       equ (ITEMS*2 + 3*ARMOR_KINDS*GEAR_BITS)

; The search. A class of pieces: s8 points x 3 of the chosen trees, u8 1 = Torso Inc, u32 key of the best one
C_SIZE          equ 8
CLASS_MOST      equ 56              ; per part; the search goes: chest, head, arms, waist, legs
SEARCH_STEPS    equ 1500000         ; at most, so that the game never stands still for long

; (a0 = piece or 0)
StartScreens:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    li      s2, Screens
    sw      a0, T_PIECE(s2)
    li      v0, -1
    sw      v0, T_ITEM(s2)
    sw      v0, T_RESULTS(s2)
    jal     CountHave
    nop
    jal     ReadWishes
    nop
    lw      v0, T_PIECE(s2)
    sltiu   a0, v0, 1               ; the wishlist, if no piece was chosen
    jal     SetTab
    nop
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Have: how many of each item are in the box and in the pouch. Owned, CanMake now, and Forged,
; which the smith makes at all: a bit per piece of armor.
CountHave:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, Have
    li      a1, 0
    jal     ClearBytes
    li      a2, HAVE_SIZE
    lui     v0, hi(SAVE_PTR)
    lw      t9, lo(SAVE_PTR)(v0)
    li      t0, SAVE_BOX
    addu    a0, t9, t0
    jal     AddItems
    li      a1, BOX_MOST
    addiu   a0, t9, SAVE_POUCH
    li      v0, ScreensOpen
    lw      v0, 0(v0)
    li      v1, IN_QUEST
    bne     v0, v1, @@pouch
    lui     v0, hi(HUD_PTR)
    lw      v0, lo(HUD_PTR)(v0)
    lw      v0, HUD_HUNTER(v0)
    beqz    v0, @@pouch
    nop
    addiu   a0, v0, HUNTER_ITEMS
@@pouch:
    jal     AddItems
    li      a1, SET_ITEMS

    addiu   t0, t9, SAVE_GEAR
    li      t1, BOX_MOST
    li      t4, Owned
@@gear:
    lbu     a0, 1(t0)
    lhu     a1, 2(t0)
    jal     GearBit
    addiu   t1, t1, -1
    beqz    v1, @@next_gear
    addu    v0, v0, t4
    lbu     t3, 0(v0)
    or      t3, t3, v1
    sb      t3, 0(v0)
@@next_gear:
    bnez    t1, @@gear
    addiu   t0, t0, 6

    li      t0, CREATE_ARMOR
    li      t4, CanMake
@@recipe:
    lbu     a0, 0(t0)
    li      v0, 0xFF
    beq     a0, v0, @@return
    li      t1, 4
    jal     GearBit
    lhu     a1, 2(t0)
    beqz    v1, @@next_recipe
    addu    v0, v0, t4
    lbu     t3, ARMOR_KINDS*GEAR_BITS(v0)
    or      t3, t3, v1
    sb      t3, ARMOR_KINDS*GEAR_BITS(v0)
    addiu   t2, t0, 4
@@material:
    lhu     v0, 0(t2)
    lhu     v1, 2(t2)
    sll     v0, v0, 1
    li      t3, Have
    addu    t3, t3, v0
    lhu     t3, 0(t3)
    beqz    v0, @@enough
    sltu    t3, t3, v1
    bnez    t3, @@next_recipe
@@enough:
    addiu   t1, t1, -1
    bnez    t1, @@material
    addiu   t2, t2, 4
    jal     GearBit
    lhu     a1, 2(t0)
    beqz    v1, @@next_recipe
    addu    v0, v0, t4
    lbu     t3, 0(v0)
    or      t3, t3, v1
    sb      t3, 0(v0)
@@next_recipe:
    b       @@recipe
    addiu   t0, t0, 24
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = kind, a1 = ID): v0 = the byte in Owned, CanMake or Forged, v1 = its bit, or 0 if it is no armor
GearBit:
    sltiu   v1, a0, ARMOR_KINDS
    sltiu   t3, a1, GEAR_BITS*8
    and     v1, v1, t3
    beqz    v1, @@return
    sll     v0, a0, 2
    addu    v0, v0, a0
    sll     v0, v0, 3               ; * GEAR_BITS
    srl     v1, a1, 3
    addu    v0, v0, v1
    li      v1, 1
    andi    t3, a1, 7
    sllv    v1, v1, t3
@@return:
    jr      ra
    nop

; (a0 = places of u16 item, s16 how many, a1 = how many places): adds them to Have. Keeps t9.
AddItems:
    lhu     v0, 0(a0)
    lh      v1, 2(a0)
    addiu   a1, a1, -1
    addiu   t0, v0, -1
    sltiu   t0, t0, ITEMS - 1
    beqz    t0, @@next
    sll     v0, v0, 1
    blez    v1, @@next
    nop
    li      t0, Have
    addu    t0, t0, v0
    lhu     v0, 0(t0)
    addu    v0, v0, v1
    sh      v0, 0(t0)
@@next:
    bnez    a1, AddItems
    addiu   a0, a0, 4
    jr      ra
    nop

; (a0 = piece): v0 = its materials: u16 item, u16 how many; v1 = how many entries, or 0
FindRecipe:
    andi    t0, a0, 0xFFFF
    srl     t1, a0, 16
    andi    t2, t1, WISH_UPGRADE
    beqz    t2, @@create
    andi    t1, t1, WISH_UPGRADE - 1
    sll     v0, t0, 1
    addu    v0, v0, t0
    sll     v0, v0, 3
    li      v1, UPGRADES
    addu    v0, v0, v1
    jr      ra
    li      v1, 3
@@create:
    li      v0, CREATE_ARMOR
    sltiu   v1, t1, ARMOR_KINDS
    bnez    v1, @@next
    li      t3, 0xFF
    li      v0, CREATE_WEAPON
@@next:
    lbu     v1, 0(v0)
    beq     v1, t3, @@none
    lhu     t4, 2(v0)
    bne     v1, t1, @@skip
    nop
    beq     t4, t0, @@found
    nop
@@skip:
    b       @@next
    addiu   v0, v0, 24
@@found:
    addiu   v0, v0, 4
    jr      ra
    li      v1, 4
@@none:
    jr      ra
    li      v1, 0

; (a0 = piece): adds its materials to Mats. v0 = 1 if there are enough of each. Changes t0 to t8.
AddPiece:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     FindRecipe
    nop
    beqz    v1, @@return
    li      t8, 1
@@material:
    lhu     t0, 0(v0)
    beqz    t0, @@next
    lhu     t1, 2(v0)
    li      t2, Have
    sll     t3, t0, 1
    addu    t2, t2, t3
    lhu     t2, 0(t2)
    sltu    t2, t2, t1
    beqz    t2, @@enough
    nop
    li      t8, 0
@@enough:
    li      t4, Mats
    lw      t5, T_MATS(s2)
@@find:
    beqz    t5, @@new
    lhu     t6, 0(t4)
    beq     t6, t0, @@sum
    addiu   t5, t5, -1
    b       @@find
    addiu   t4, t4, 4
@@new:
    sh      t0, 0(t4)
    lw      t5, T_MATS(s2)
    addiu   t5, t5, 1
    sw      t5, T_MATS(s2)
    b       @@next
    sh      t1, 2(t4)
@@sum:
    lhu     t6, 2(t4)
    addu    t6, t6, t1
    sh      t6, 2(t4)
@@next:
    addiu   v1, v1, -1
    bnez    v1, @@material
    addiu   v0, v0, 4
@@return:
    move    v0, t8
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = piece, or 0 for what is missing for all wishes): fills Mats. v0 as in AddPiece for one piece.
ListMaterials:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s3, 0x08(sp)
    bnez    a0, @@piece
    sw      zero, T_MATS(s2)
    li      s3, Wishes
@@wish:
    lw      a0, 0(s3)
    beqz    a0, @@listed
    nop
    jal     AddPiece
    addiu   s3, s3, 4
    li      v0, Wishes + WISH_MOST*4
    bne     s3, v0, @@wish
    nop
@@listed:                           ; without those there are enough of
    li      t0, Mats
    move    t1, t0
    lw      t2, T_MATS(s2)
    sw      zero, T_MATS(s2)
@@look:
    beqz    t2, @@return
    addiu   t2, t2, -1
    lhu     v0, 0(t0)
    sll     v1, v0, 1
    li      t3, Have
    addu    t3, t3, v1
    lhu     t3, 0(t3)
    lhu     v1, 2(t0)
    sltu    t3, t3, v1
    beqz    t3, @@look
    addiu   t0, t0, 4
    sh      v0, 0(t1)
    sh      v1, 2(t1)
    addiu   t1, t1, 4
    lw      v0, T_MATS(s2)
    addiu   v0, v0, 1
    b       @@look
    sw      v0, T_MATS(s2)
@@piece:
    jal     AddPiece
    nop
@@return:
    lw      s3, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = tab)
SetTab:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, T_TAB(s2)
    sw      zero, T_ROW(s2)
    sw      zero, T_MODE(s2)
    li      v0, FORM_ROWS
    li      v1, TAB_SEARCH
    beq     a0, v1, @@return
    sw      v0, T_COUNT(s2)
    bnez    a0, @@wishes
    nop
    jal     ListMaterials
    lw      a0, T_PIECE(s2)
    lw      v0, T_MATS(s2)
    jal     LoadSources
    sw      v0, T_COUNT(s2)
    b       @@return
    nop
@@wishes:
    jal     CountWishes
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Sets the rows of the wishlist: everything, then the wishes
CountWishes:
    li      v0, 1
    li      v1, Wishes
@@next:
    lw      t0, 0(v1)
    beqz    t0, @@return
    addiu   v1, v1, 4
    addiu   v0, v0, 1
    sltiu   t0, v0, WISH_MOST + 1
    bnez    t0, @@next
    nop
@@return:
    jr      ra
    sw      v0, T_COUNT(s2)

; Reads where the chosen material comes from, if that is not there yet
LoadSources:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, T_COUNT(s2)
    beqz    v0, @@return
    lw      v0, T_ROW(s2)
    sll     v0, v0, 2
    li      v1, Mats
    addu    v1, v1, v0
    lhu     v0, 0(v1)
    lw      v1, T_ITEM(s2)
    beq     v0, v1, @@return
    sw      v0, T_ITEM(s2)
    sw      zero, T_SCOUNT(s2)
    sw      zero, T_SPAGE(s2)
    li      a0, MaterialsPath
    sll     a1, v0, 1
    li      a3, SourceAt
    jal     ReadDisc
    li      a2, 4
    beqz    v0, @@return
    nop
    li      v0, SourceAt
    lhu     a1, 0(v0)
    lhu     a2, 2(v0)
    subu    a2, a2, a1
    sll     a2, a2, 2
    sltiu   v0, a2, SOURCES_SIZE + 1
    beqz    v0, @@return
    sll     a1, a1, 2
    li      a0, MaterialsPath
    li      a3, Sources
    jal     ReadDisc
    nop
    beqz    v0, @@return
    li      v1, 0
    li      v0, Sources
    lbu     v1, 0(v0)
    sw      v1, T_SCOUNT(s2)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Reads the wishes, the first time only. Anything strange is left out.
ReadWishes:
    li      v1, WishesRead
    lw      v0, 0(v1)
    bnez    v0, @@quick
    li      v0, 1
    sw      v0, 0(v1)
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s0, 0x08(sp)
    li      a0, WishesPath
    li      a1, 1                   ; read
    jal     IoOpen
    li      a2, 0
    bltz    v0, @@return
    move    s0, v0
    move    a0, s0
    li      a1, Sources
    jal     IoRead
    li      a2, 4 + WISH_MOST*4
    sw      v0, 0x04(sp)
    jal     IoClose
    move    a0, s0
    lw      v0, 0x04(sp)
    li      v1, 4 + WISH_MOST*4
    bne     v0, v1, @@return
    nop
    li      t0, Sources
    li      t1, WishFile
    lw      v0, 0(t0)
    lw      v1, 0(t1)
    bne     v0, v1, @@return
    li      t2, WISH_MOST
@@wish:
    lw      a0, 4(t0)
    addiu   t0, t0, 4
    addiu   t2, t2, -1
    srl     v0, a0, 16
    andi    v1, a0, 0xFFFF
    beqz    v1, @@next
    sltiu   v1, v1, 440
    beqz    v1, @@next
    andi    v1, v0, WISH_UPGRADE
    beqz    v1, @@kind
    addiu   v1, v0, -(WISH_UPGRADE + KIND_BOWGUN - 1)
    bnez    v1, @@next              ; only melee weapons are upgraded with materials
    li      v0, 0
@@kind:
    sltiu   v0, v0, KIND_BOWGUN + 1
    beqz    v0, @@next
    nop
    sw      a0, 4(t1)
    addiu   t1, t1, 4
@@next:
    bnez    t2, @@wish
    nop
@@return:
    lw      s0, 0x08(sp)
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
@@quick:
    jr      ra
    nop

; (a0 = piece): puts it on the wishlist, or takes it off. v0 = 0 if the list is full
ToggleWish:
    li      t0, Wishes
    li      t1, WISH_MOST
@@find:
    lw      v0, 0(t0)
    beqz    v0, @@add
    nop
    beq     v0, a0, @@remove
    addiu   t1, t1, -1
    bnez    t1, @@find
    addiu   t0, t0, 4
    jr      ra
    li      v0, 0
@@add:
    sw      a0, 0(t0)
    jr      ra
    li      v0, 1
@@remove:
    beqz    t1, @@last
    addiu   t1, t1, -1
    lw      v0, 4(t0)
    sw      v0, 0(t0)
    b       @@remove
    addiu   t0, t0, 4
@@last:
    sw      zero, 0(t0)
    jr      ra
    li      v0, 1

; v0 = 1 if a0 is on the wishlist
IsWished:
    li      t0, Wishes
    li      t1, WISH_MOST
@@next:
    lw      v0, 0(t0)
    beq     v0, a0, @@return
    li      v0, 1
    addiu   t1, t1, -1
    bnez    t1, @@next
    addiu   t0, t0, 4
    li      v0, 0
@@return:
    jr      ra
    nop

WriteWishes:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s0, 0x08(sp)
    li      a0, WishesPath
    li      a1, 0x602               ; write, create, truncate
    jal     IoOpen
    li      a2, 0x1FF
    bltz    v0, @@return
    move    s0, v0
    move    a0, s0
    li      a1, WishFile
    jal     IoWrite
    li      a2, 4 + WISH_MOST*4
    jal     IoClose
    move    a0, s0
@@return:
    lw      s0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = hud, a1 = buttons). In the function: s0 = hud, s2 = Screens, s3 = buttons
ScreensInput:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s2, 0x14(sp)
    sw      s3, 0x10(sp)
    sw      s4, 0x0C(sp)
    move    s0, a0
    move    s3, a1
    li      s2, Screens
    andi    v0, s3, BUTTON_START
    bnez    v0, @@close
    lw      v0, T_MODE(s2)
    li      v1, MODE_SKILLS
    beq     v0, v1, @@skills
    li      v1, MODE_SETS
    beq     v0, v1, @@sets
    andi    v0, s3, BUTTON_CIRCLE
    bnez    v0, @@close
    andi    v0, s3, BUTTON_R
    bnez    v0, @@tab
    li      a0, 1
    andi    v0, s3, BUTTON_L
    bnez    v0, @@tab
    li      a0, SCREEN_TABS - 1
    lw      v0, T_TAB(s2)
    beqz    v0, @@materials
    li      v1, TAB_WISHES
    beq     v0, v1, @@wishes
    lw      s4, T_ROW(s2)

    ; The form of the search
    andi    v0, s3, BUTTON_X | BUTTON_SIDES
    beqz    v0, @@move
    nop
    li      t0, ScreensKeep
    addu    t0, t0, s4
    li      v0, FORM_RARITY
    beq     s4, v0, @@rarity
    sltiu   v0, s4, FORM_BOWGUN
    bnez    v0, @@skill
    li      v0, FORM_SEARCH
    beq     s4, v0, @@search
    lbu     v0, 0(t0)
    xori    v0, v0, 1
    b       @@changed
    sb      v0, 0(t0)
@@rarity:
    lbu     v0, 0(t0)
    andi    v1, s3, BUTTON_LEFT
    beqz    v1, @@higher
    addiu   v0, v0, 1
    addiu   v0, v0, -2
@@higher:
    sltiu   v1, v0, RARITY_MOST + 1 ; from 1 up, and around
    beqzl   v1, @@rarity_set
    li      v0, 1
    beqzl   v0, @@rarity_set
    li      v0, RARITY_MOST
@@rarity_set:
    b       @@changed
    sb      v0, 0(t0)
@@skill:
    andi    v0, s3, BUTTON_X
    beqz    v0, @@return
    lbu     v0, 0(t0)
    sw      v0, T_PICK(s2)
    li      v0, MODE_SKILLS
    b       @@ok
    sw      v0, T_MODE(s2)
@@search:
    andi    v0, s3, BUTTON_X
    beqz    v0, @@return
    nop
    jal     SearchSets
    sw      zero, T_RESULT(s2)
    blez    v0, @@refuse
    sw      v0, T_RESULTS(s2)
    jal     ShowWay
    nop
    li      v0, MODE_SETS
    b       @@ok
    sw      v0, T_MODE(s2)

@@skills:
    andi    v0, s3, BUTTON_CIRCLE
    bnez    v0, @@back
    andi    v0, s3, BUTTON_X
    beqz    v0, @@move_skill
    lw      v0, T_ROW(s2)
    li      t0, ScreensKeep
    addu    t0, t0, v0
    lw      v0, T_PICK(s2)
    sb      v0, 0(t0)
    li      v0, -1
    sw      v0, T_RESULTS(s2)
    b       @@ok
    sw      zero, T_MODE(s2)
@@move_skill:
    andi    v0, s3, BUTTON_SIDES
    beqz    v0, @@one_skill
    lw      v1, T_PICK(s2)
    andi    v0, s3, BUTTON_LEFT
    bnez    v0, @@pages_back
    addiu   v1, v1, SOURCE_ROWS
    slti    v0, v1, SKILLS_MOST + 1
    bnez    v0, @@changed
    sw      v1, T_PICK(s2)
    li      v1, SKILLS_MOST
    b       @@changed
    sw      v1, T_PICK(s2)
@@pages_back:
    addiu   v1, v1, -2*SOURCE_ROWS
    bgez    v1, @@changed
    sw      v1, T_PICK(s2)
    b       @@changed
    sw      zero, T_PICK(s2)
@@one_skill:
    move    a0, s0
    addiu   a1, s2, T_PICK
    move    a2, s3
    jal     MoveRow
    li      a3, SKILLS_MOST + 1
    b       @@return
    nop

@@sets:
    andi    v0, s3, BUTTON_CIRCLE
    bnez    v0, @@back
    andi    v0, s3, BUTTON_SQUARE
    bnez    v0, @@wish_set
    andi    v0, s3, BUTTON_SIDES
    bnez    v0, @@swap
    andi    v0, s3, BUTTON_L | BUTTON_R
    beqz    v0, @@place
    lw      v1, T_RESULT(s2)
    lw      t0, T_RESULTS(s2)
    andi    v0, s3, BUTTON_R
    bnez    v0, @@next_way
    addiu   v1, v1, 1
    addiu   v1, v1, -2
    bltzl   v1, @@way
    addiu   v1, t0, -1
@@next_way:
    slt     v0, v1, t0
    beqzl   v0, @@way
    li      v1, 0
@@way:
    jal     ShowWay
    sw      v1, T_RESULT(s2)
    b       @@changed
    nop
@@swap:
    andi    v0, s3, BUTTON_LEFT
    li      a1, 1
    bnezl   v0, @@swap_piece
    li      a1, -1
@@swap_piece:
    jal     SwapPiece
    nop
    beqz    v0, @@return            ; a free place, or nothing else fits
    nop
    b       @@changed
    nop
@@place:
    move    a0, s0
    addiu   a1, s2, T_PLACE
    move    a2, s3
    jal     MoveRow
    li      a3, ARMOR_KINDS
    andi    v0, s3, BUTTON_UP | BUTTON_DOWN
    beqz    v0, @@return
    nop
    jal     ScanChosen
    nop
    b       @@return
    nop
@@wish_set:                         ; those that one does not have
    li      s0, WayPieces
    li      s4, 0
@@wish_piece:
    sll     v0, s4, 1
    addu    v0, v0, s0
    lhu     a1, 0(v0)
    beqz    a1, @@next_piece
    nop
    li      v0, SearchKinds
    addu    v0, v0, s4
    lbu     a0, 0(v0)
    jal     GearBit
    sll     t5, a0, 16
    li      t0, Owned
    addu    v0, v0, t0
    lbu     v0, 0(v0)
    and     v0, v0, v1
    bnez    v0, @@next_piece
    or      a0, t5, a1
    jal     IsWished
    nop
    bnez    v0, @@next_piece
    nop
    jal     ToggleWish
    nop
@@next_piece:
    addiu   s4, s4, 1
    sltiu   v0, s4, ARMOR_KINDS
    bnez    v0, @@wish_piece
    nop
    jal     WriteWishes
    nop
    b       @@return_sound
    li      a2, SOUND_ITEM

@@materials:
    andi    v0, s3, BUTTON_SQUARE
    bnez    v0, @@toggle
    lw      a0, T_PIECE(s2)
    andi    v0, s3, BUTTON_SIDES
    beqz    v0, @@move
    lw      v1, T_SPAGE(s2)
    lw      t0, T_SCOUNT(s2)
    sltiu   v0, t0, SOURCE_ROWS + 1
    bnez    v0, @@return
    andi    v0, s3, BUTTON_LEFT
    bnez    v0, @@last_page
    addiu   v1, v1, SOURCE_ROWS
    slt     v0, v1, t0
    bnez    v0, @@changed
    sw      v1, T_SPAGE(s2)
    b       @@changed
    sw      zero, T_SPAGE(s2)
@@last_page:
    addiu   v1, v1, -2*SOURCE_ROWS
    bgez    v1, @@changed
    sw      v1, T_SPAGE(s2)
    addiu   v0, t0, -1
    li      v1, SOURCE_ROWS
    divu    v0, v1
    mflo    v0
    mult    v0, v1
    mflo    v0
    b       @@changed
    sw      v0, T_SPAGE(s2)

@@wishes:
    andi    v0, s3, BUTTON_X
    bnez    v0, @@show
    li      a0, 0
    andi    v0, s3, BUTTON_SQUARE
    beqz    v0, @@move
    nop
    jal     GetWish
    nop
    b       @@toggle
    move    a0, v0
@@show:
    jal     GetWish
    nop
    sw      v0, T_PIECE(s2)
    jal     SetTab
    li      a0, TAB_MATERIALS
    b       @@ok
    nop

@@toggle:
    beqz    a0, @@refuse
    nop
    jal     ToggleWish
    nop
    beqz    v0, @@refuse
    nop
    jal     WriteWishes
    nop
    lw      v0, T_TAB(s2)
    beqz    v0, @@return_sound
    li      a2, SOUND_ITEM
    jal     CountWishes
    nop
    lw      v1, T_ROW(s2)
    slt     v0, v1, v0
    bnez    v0, @@return_sound
    addiu   v1, v1, -1
    b       @@return_sound
    sw      v1, T_ROW(s2)

@@move:
    lw      a3, T_COUNT(s2)
    sltiu   v0, a3, 2
    bnez    v0, @@return
    move    a0, s0
    addiu   a1, s2, T_ROW
    jal     MoveRow
    move    a2, s3
    lw      v0, T_TAB(s2)
    bnez    v0, @@return
    nop
    jal     LoadSources
    nop
    b       @@return
    nop
@@tab:
    lw      v0, T_TAB(s2)
    addu    a0, a0, v0
    sltiu   v0, a0, SCREEN_TABS
    bnez    v0, @@set_tab
    nop
    addiu   a0, a0, -SCREEN_TABS
@@set_tab:
    jal     SetTab
    nop
@@changed:
    b       @@return_sound
    li      a2, SOUND_TAB
@@ok:
    b       @@return_sound
    li      a2, SOUND_OK
@@refuse:
    b       @@return_sound
    li      a2, SOUND_NO
@@back:
    sw      zero, T_MODE(s2)
    b       @@return_sound
    li      a2, SOUND_BACK
@@close:
    li      v0, ScreensOpen
    sw      zero, 0(v0)
    li      a2, SOUND_BACK
@@return_sound:
    jal     MenuSound
    nop
@@return:
    lw      s4, 0x0C(sp)
    lw      s3, 0x10(sp)
    lw      s2, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; v0 = the wish in the chosen row, or 0 in the first one
GetWish:
    lw      v1, T_ROW(s2)
    beqz    v1, @@return
    li      v0, 0
    sll     v1, v1, 2
    li      v0, Wishes - 4
    addu    v0, v0, v1
    lw      v0, 0(v0)
@@return:
    jr      ra
    nop

.include "search.asm"
.include "screens_draw.asm"

.align 4
Screens:        .fill 52
Search:         .fill 20                    ; laid out in search.asm
NewPoints:      .word 0                     ; of the piece looked at: s8 x 3, u8 1 = Torso Inc
Scan:           .fill 24
WayNeed:        .fill 4*ARMOR_KINDS         ; per part of the way shown: s8 points x 3, u8 1 = needed
WayWorn:        .fill 4*ARMOR_KINDS         ; what the pieces chosen bring: s8 points x 3, u8 1 = Torso Inc. Right behind WayNeed
WayPieces:      .fill 2*ARMOR_KINDS         ; u16 ID, or 0 for any
SearchKinds:    .byte 2, 1, 3, 4, 0
.align 4
ArmorTables:    .word 0x089084B4, 0x08900B68, 0x08902BE4, 0x08904ABC, 0x089068EC    ; legs, head, chest, arms, waist
ArmorCounts:    .halfword 252, 296, 281, 275, 253
.align 4
Skills:         .incbin SKILLS_PATH         ; scripts/materials.py
.align 4

; Nothing from here on is on the disc
.definelabel ScreensData, .
.definelabel ScreensSize, ScreensData - EVENT_AREA
.definelabel SourceAt, ScreensData
.definelabel Have, SourceAt + 4             ; u16 per item
.definelabel Owned, Have + ITEMS*2
.definelabel CanMake, Owned + ARMOR_KINDS*GEAR_BITS
.definelabel Forged, CanMake + ARMOR_KINDS*GEAR_BITS
.definelabel HaveEnd, Have + HAVE_SIZE
.definelabel Mats, GAPS + MATS_GAP*512      ; u16 item, u16 how many. In a gap of the table of letters
.definelabel Sources, HaveEnd
.definelabel Classes, Sources               ; of the search, in the same room
.definelabel ScreensDataEnd, Classes + ARMOR_KINDS*CLASS_MOST*C_SIZE
.if SOURCES_SIZE > ARMOR_KINDS*CLASS_MOST*C_SIZE
    .error "no room for the sources"
.endif
.if ScreensDataEnd > EVENT_AREA + QUEST_READ
    .error "the materials screens are too big"
.endif
