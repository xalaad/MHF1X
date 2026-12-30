; The part of the materials screens that is always in memory: what opens them, at the smith and in the START
; menu of quests, and the wishlist. The screens themselves (screens.asm) are read from the disc when they
; are opened, to the room of the event quests, so they take none of the mod's own memory.
; In gaps of the table of letters, as settings_texts.asm: each .area is one gap.

SHOP_KIND       equ 0x51            ; s8 in the shop's menu, *MENU_PTR + 0x44: 2 the smith
SHOP_SMITH      equ 2
SHOP_LIST       equ 0x34            ; 4 a list of things to make
SHOP_MAKE       equ 4
SHOP_BUTTONS    equ 0x44            ; u16
SHOP_ROWS       equ 8               ; 12 bytes each: price, name, s16 state (2 = not known yet)
SHOP_ROW        equ 0x24
SHOP_ROW_SIZE   equ 12
SHOP_PIECES     equ 0x1C            ; u32 kind, u32 ID each
SHOP_PIECE      equ 0x28            ; the chosen one
SHOP_NOTHING    equ 999
KIND_BOWGUN     equ 6
WISH_UPGRADE    equ 0x80            ; in the kind of a piece: made from another weapon
WISH_MOST          equ 10
AT_SMITH        equ 1               ; ScreensOpen; or IN_QUEST

.org GAPS + 8*512
.area GAP_SIZE
; In place of the calls that handle the smith's lists: (a0 = menu): v0 = 2 to stay
MakeInput:
    b       SmithInput
    li      a2, 0
UpgradeInput:
    li      a2, WISH_UPGRADE
SmithInput:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    sw      a2, 0x04(sp)
    li      v0, ScreensOpen
    lw      v0, 0(v0)
    li      v1, AT_SMITH
    beq     v0, v1, @@open
    nop
    li      v0, SettingValues
    lbu     v0, OPT_DROPS(v0)
    beqz    v0, @@game
    lhu     v0, SHOP_BUTTONS(a0)
    andi    v0, v0, BUTTON_TRIANGLE
    beqz    v0, @@game
    nop
    jal     SmithPiece
    nop
    beqz    v0, @@refuse
    move    a0, v0
    jal     OpenScreens
    li      a1, AT_SMITH
    b       @@return
    li      v0, 2
@@refuse:
    lw      a0, 0x08(sp)            ; not one of the lists it is for
    lw      v0, SHOP_LIST(a0)
    li      v1, SHOP_MAKE
    bne     v0, v1, @@game
    nop
    jal     MenuSound
    li      a2, SOUND_NO
    b       @@return
    li      v0, 2
@@open:
    lui     v0, hi(SAVE_PTR)
    jal     GetButtons
    lw      a0, lo(SAVE_PTR)(v0)
    move    a1, v0
    lui     v0, hi(HUD_PTR)
    jal     ScreensInput
    lw      a0, lo(HUD_PTR)(v0)
    b       @@return
    li      v0, 2
@@game:
    lw      a2, 0x04(sp)
    lw      a0, 0x08(sp)
    bnez    a2, @@upgrade
    lw      ra, 0x0C(sp)
    j       MakeListInput
    addiu   sp, sp, 0x10
@@upgrade:
    j       UpgradeListInput
    addiu   sp, sp, 0x10
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
.endarea

.org GAPS + 9*512
.area GAP_SIZE
; (a0 = menu, a2 = WISH_UPGRADE or 0): v0 = the chosen piece, ID and kind << 16, or 0
SmithPiece:
    lb      v0, SHOP_KIND(a0)
    li      v1, SHOP_SMITH
    bne     v0, v1, @@none
    lw      v0, SHOP_LIST(a0)
    li      v1, SHOP_MAKE
    bne     v0, v1, @@none
    lw      v0, SHOP_ROW(a0)
    li      v1, SHOP_ROW_SIZE
    mult    v0, v1
    mflo    v0
    lw      v1, SHOP_ROWS(a0)
    addu    v1, v1, v0
    lh      v1, 8(v1)
    li      v0, 2
    beq     v0, v1, @@none
    lw      v0, SHOP_PIECE(a0)
    sll     v0, v0, 3
    lw      v1, SHOP_PIECES(a0)
    addu    v1, v1, v0
    lw      v0, 0(v1)               ; kind
    lw      v1, 4(v1)
    li      t0, SHOP_NOTHING
    beq     v1, t0, @@none
    sltiu   t0, v0, KIND_BOWGUN + 1
    beqz    t0, @@none
    li      t0, KIND_BOWGUN
    bne     v0, t0, @@made
    or      v0, v0, a2
    bnez    a2, @@none              ; a bowgun's levels cost only money
    nop
@@made:
    sll     v0, v0, 16
    jr      ra
    or      v0, v0, v1
@@none:
    jr      ra
    li      v0, 0

; In place of the call that draws the smith's card: (a0 = hud)
SmithDraw:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     DrawSmithCard
    sw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    li      v0, SettingValues
    lbu     v0, OPT_DROPS(v0)
    beqz    v0, @@return
    nop
    li      v0, ScreensOpen
    lw      v0, 0(v0)
    li      v1, AT_SMITH
    beq     v0, v1, @@open
    nop
    li      a1, SMITH_HINT_X
    li      a2, SMITH_HINT_Y
    li      a3, TextSmithHint
    jal     DrawHint
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
@@open:
    jal     DrawScreens
    nop
    b       @@return
    nop
.endarea

.org GAPS + 10*512
.area GAP_SIZE
; (a0 = piece or 0, a1 = AT_SMITH or IN_QUEST)
OpenScreens:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    sw      a1, 0x04(sp)
    li      v0, EventLoaded         ; the screens take the quest's place
    sw      zero, 0(v0)
    li      a0, ScreensPath
    li      a1, 0
    li      a2, ScreensSize
    li      a3, EventQuest
    jal     ReadDisc
    nop
    beqz    v0, @@failed
    nop
    jal     DcacheWritebackAll
    nop
    jal     IcacheInvalidateAll
    nop
    li      v0, ScreensOpen
    lw      a1, 0x04(sp)
    sw      a1, 0(v0)
    jal     StartScreens
    lw      a0, 0x08(sp)
    li      a2, SOUND_OK
@@sound:
    jal     MenuSound
    nop
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
@@failed:
    b       @@sound
    li      a2, SOUND_NO

; In place of DropsInQuest: once a frame in quests. s0 = hud
ScreensInQuest:
    li      t0, ScreensOpen
    lw      v1, 0(t0)
    li      v0, IN_QUEST
    bne     v1, v0, @@closed
    lbu     v0, HUD_MENU(s0)
    li      v1, 1
    beq     v0, v1, @@draw
    nop
    sw      zero, 0(t0)             ; the menu was closed some other way
@@closed:
    j       DropsInQuest
    nop
@@draw:
    li      v1, OptionsShown        ; hides the mod's own displays
    li      v0, 2
    sw      v0, 0(v1)
    j       DrawScreens
    move    a0, s0
.endarea

.org GAPS + 11*512
.area GAP_SIZE
; In place of the call that handles the START menu in quests: (a0 = hud, a1 = buttons)
ScreensMenuHook:
    li      v0, ScreensOpen
    lw      v0, 0(v0)
    li      v1, IN_QUEST
    beq     v0, v1, ScreensInput
    nop
    li      v0, SettingValues
    lbu     v0, OPT_DROPS(v0)
    beqz    v0, @@game
    nop
    li      v0, DropsOpen
    lw      v0, D_OPEN(v0)
    bnez    v0, @@game
    andi    v0, a1, BUTTON_SQUARE
    beqz    v0, @@game
    lbu     v0, HUD_MENU_DEPTH(a0)
    bnez    v0, @@game
    li      a1, IN_QUEST
    j       OpenScreens
    li      a0, 0
@@game:
    j       QuestMenuHook
    nop

; Beside the hint of the drop list: (a0 = hud)
WishHint:
    li      a1, WISH_HINT_X
    li      a2, WISH_HINT_Y
    li      a3, TextWishHint
    j       DrawHint
    nop

.align 4
ScreensOpen:    .word 0
ScreensKeep:    .byte 0, 0, 0, 0, 8, 0      ; the search: 3 skills, bowgun, rarity, only what one has or can make
.align 4
WishesRead:     .word 0
WishFile:       .ascii "MH1W"
Wishes:         .fill WISH_MOST*4      ; ID | kind << 16
WishesPath:     .asciiz "ms0:/PSP/SAVEDATA/MHF1XWSH.BIN"
.align 4
.endarea

.org GAPS + 12*512
.area GAP_SIZE
TextSmithHint:  .asciiz "~B02 Materials"
TextWishHint:   .asciiz "~B03 Wishlist"
ScreensPath:    .asciiz SCREENS_PATH
MaterialsPath:  .asciiz MATERIALS_PATH
.endarea

; The texts of the screens
.org GAPS + 13*512
.area GAP_SIZE
TabMaterials:   .asciiz "Materials"
TabWishlist:    .asciiz "Wishlist"
TabSets:        .asciiz "Armor sets"
TextWishTitle:  .asciiz "Wishlist"
TextFormTitle:  .asciiz "Skills you want"
TextEverything: .asciiz "All that is missing"
TextPickSkill:    .asciiz "Choose a skill"
TextMelee:      .asciiz "For: Blademaster"
TextBowgun:     .asciiz "For: Gunner"
FormatRarity:   .asciiz "Rarity: up to %d"
TextAnyPieces:  .asciiz "Pieces: all"
TextMyPieces:   .asciiz "Pieces: ready to use"
TextSearch:     .asciiz "Search"
; 44 letters at most
TextNoWish:     .asciiz "Empty. At the smith, triangle opens this."
TextNoMaterials: .asciiz "This needs no materials."
TextHaveAll:    .asciiz "You have everything for your wishlist!"
.endarea
.org GAPS + 14*512
.area GAP_SIZE
TextStillNeeded: .asciiz "Still missing, for everything on the list:"
FormatHaveNeed: .asciiz "You have %d of %d. Where to get it:"
FormatMake:     .asciiz "To make it, for %dz:"
FormatUpgrade:  .asciiz "To upgrade to it, for %dz:"
FormatHave:     .asciiz "%d/%d"
FormatMore:     .asciiz "and %d more"
FormatPoints:   .asciiz "%2d points"
FormatSetTitle: .asciiz "Set %d of %d"
FormatDefense:  .asciiz "Defense %d, the skills it gives below."
TextOwned:      .asciiz "You have it"
TextCanMake:    .asciiz "Can be made"
TextMissing:    .asciiz "Materials missing"
TextAnyPiece:   .asciiz "Any piece"
FormatFound:    .asciiz "%d sets were found."
TextNoSets:     .asciiz "No set has all of these."
.endarea
.org GAPS + 15*512
.area GAP_SIZE
TextChooseSkill: .asciiz "Choose at least one skill first."
TextHelp1:      .asciiz "Choose up to three skills. The search finds"
TextHelp2:      .asciiz "the sets with the best defense that have"
TextHelp3:      .asciiz "all of them."
TextHelp4:      .asciiz "Ready to use: only pieces that you have, or"
TextHelp5:      .asciiz "have the materials for."
KeysAll:        .asciiz "~B04~B05 Tab  ~B00 Back  Left, right: Page"
KeysWish:       .asciiz "~B03 Add to wishlist  ~B00 Back  Left, right: Page"
.endarea
.org GAPS + 16*512
.area GAP_SIZE
KeysUnwish:     .asciiz "~B03 Off the wishlist  ~B00 Back  Left, right: Page"
KeysWishAll:    .asciiz "~B04~B05 Tab  ~B01 Where to get it all  ~B00 Back"
KeysWishes:     .asciiz "~B01 Where to get it  ~B03 Take off  ~B00 Back"
KeysForm:       .asciiz "~B04~B05 Tab  ~B01 Choose  ~B00 Back"
KeysSkills:     .asciiz "~B01 Choose  ~B00 Back  Left, right: Page"
KeysSets:       .asciiz "Left, right: Set  ~B03 Missing to wishlist  ~B00 Back"
.endarea
