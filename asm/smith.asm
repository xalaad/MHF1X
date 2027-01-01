; The part of the materials screens that is always in memory: what opens them, at the smith and in the START
; menu of quests, and the wishlist. The screens themselves (screens.asm) are read from the disc when they
; are opened, to the room of the event quests, so they take none of the mod's own memory.
; In gaps of the table of letters, as settings_texts.asm: each .area is one gap.

SHOP_KIND       equ 0x51            ; s8 in the shop's menu, *MENU_PTR + 0x44: 1 ready-made equipment, 2 the smith
SHOP_READY      equ 1
SHOP_SMITH      equ 2
SHOP_LIST       equ 0x34            ; 4 a list of things to make
SHOP_MAKE       equ 4
SHOP_BUTTONS    equ 0x44            ; u16
SHOP_ROWS       equ 8               ; 12 bytes each: price, name, s16 state (2 = not known yet)
SHOP_STATE      equ 0x47            ; s8: 5 the list to buy or make, 6 at the smith: to upgrade
SHOP_SELLS      equ 0x4B            ; s8 of SHOP_READY: 1 it is the hunter who sells
SHOP_PAGE       equ 0x50            ; s8: 0 the list, others: details, materials
SHOP_ROW_SIZE   equ 12
SHOP_PIECES     equ 0x1C            ; u32 kind, u32 ID each
SHOP_PIECE      equ 0x28            ; the chosen one, of all pages: row and piece
SHOP_NOTHING    equ 999
KIND_BOWGUN     equ 6
WISH_UPGRADE    equ 0x80            ; in the kind of a piece: made from another weapon
WISH_MOST          equ 10
AT_SMITH        equ 1               ; ScreensOpen; or IN_QUEST

.org GAPS + 8*512
.area GAP_SIZE
; In place of the calls that handle the lists of the smith and of the shop: (a0 = menu): v0 = 2 to stay
MakeInput:
    li      t9, MakeListInput
    b       SmithInput
    li      a2, 0
UpgradeInput:
    li      t9, UpgradeListInput
    b       SmithInput
    li      a2, WISH_UPGRADE
BuyInput:
    li      t9, BuyListInput
    li      a2, 0
SmithInput:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    sw      t9, 0x04(sp)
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
    lw      t9, 0x04(sp)
    lw      a0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      t9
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
    beq     v0, v1, @@list
    li      v1, SHOP_READY
    bne     v0, v1, @@none
    lb      v0, SHOP_SELLS(a0)
    or      v0, v0, a2
    bnez    v0, @@none
    nop
@@list:
    lw      v0, SHOP_LIST(a0)
    li      v1, SHOP_MAKE
    bne     v0, v1, @@none
    lw      v0, SHOP_PIECE(a0)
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

.align 4
ScreensOpen:    .word 0
ScreensKeep:    .byte 0, 0, 0, 0, 7, 0      ; the search: 3 skills, bowgun, rarity, only what one has or can make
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
FormatSetTitle: .asciiz "Way %d of %d"
FormatFits:     .asciiz "Piece %d of %d that fit here:"
TextOwned:      .asciiz "You have it"
TextCanMake:    .asciiz "Can be made"
TextMissing:    .asciiz "Materials missing"
TextAnyPiece:   .asciiz "Any piece"
.endarea
.org GAPS + 15*512
.area GAP_SIZE
TextChooseSkill: .asciiz "Choose at least one skill first."
KeysAll:        .asciiz "~B00 Back  Left, right: Page"
KeysWish:       .asciiz "~B03 Add to wishlist  ~B00 Back  Left, right: Page"
.endarea
.org GAPS + 16*512
.area GAP_SIZE
KeysUnwish:     .asciiz "~B03 Off the wishlist  ~B00 Back  Left, right: Page"
KeysWishAll:    .asciiz "~B01 Where to get it all  ~B00 Back"
KeysWishes:     .asciiz "~B01 Where to get it  ~B03 Take off  ~B00 Back"
KeysForm:       .asciiz "~B01 Choose  ~B00 Back"
KeysSkills:     .asciiz "~B01 Choose  ~B00 Back  Left, right: Page"
.endarea

.org GAPS + 30*512
.area GAP_SIZE
TextHelp1:      .asciiz "Choose up to three skills. The search finds"
TextHelp2:      .asciiz "every way to get them, with no piece that"
TextHelp3:      .asciiz "is not needed. On each place you can choose"
TextHelp4:      .asciiz "any other piece that fits."
TextHelp5:      .asciiz "Ready to use: what you have or can make."
.endarea
.org GAPS + 31*512
.area GAP_SIZE
TextAnyFits:    .asciiz "Any, if it takes no points away."
FormatFound:    .asciiz "%d ways, the easiest to get first."
TextNoSets:     .asciiz "No set has all of these."
KeysSets:       .asciiz "~B04~B05 Way  Left, right: Piece  ~B03 To wishlist  ~B00 Back"
.endarea

.org GAPS + 26*512
.area GAP_SIZE
; At the end of the function that draws the card of the chosen piece last of all, in every shop: its
; stack is still there. The screens over everything, or the button that opens them, in the card.
SmithEnd:
    addiu   sp, sp, -0x10
    sw      s1, 0x0C(sp)
    li      v0, SettingValues
    lbu     v0, OPT_DROPS(v0)
    beqz    v0, @@return
    nop
    li      v0, ScreensOpen
    lw      v0, 0(v0)
    li      v1, AT_SMITH
    beq     v0, v1, @@open
    lui     v0, hi(MENU_PTR)
    lw      a0, lo(MENU_PTR)(v0)
    addiu   a0, a0, 0x44
    lb      v0, SHOP_PAGE(a0)
    bnez    v0, @@return
    lb      v0, SHOP_STATE(a0)
    addiu   v0, v0, -5
    sltiu   v1, v0, 2
    beqz    v1, @@return
    nop
    jal     SmithPiece
    sll     a2, v0, 7               ; WISH_UPGRADE
    beqz    v0, @@return
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x08(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x04(sp)
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      a1, SMITH_HINT_X
    li      a2, SMITH_HINT_Y
    li      a3, TextSmithHint
    jal     DrawColoured
    li      t4, C_WHITE
    lw      v0, 0x08(sp)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 0x04(sp)
    sb      v0, FONT_LINE(s1)
@@return:
    lw      s1, 0x0C(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
@@open:
    lui     v0, hi(HUD_PTR)
    jal     DrawScreens
    lw      a0, lo(HUD_PTR)(v0)
    b       @@return
    nop
.endarea

.org GAPS + 27*512
.area GAP_SIZE
; In place of the call that reads the buttons, once a frame: (a0 = room for one sample): v0 as before.
; The PSP takes a sample at every refresh, 60 a second or more. The game has 30 frames and looked at the
; newest sample only, so a short press, or a short release between two presses, could fall in between.
; All samples since the last frame count here: what was pressed in any of them is a new press.
PAD_SAMPLES     equ 4
PadSamples:
    addiu   sp, sp, -0x60
    sw      ra, 0x5C(sp)
    sw      a0, 0x58(sp)
    addiu   a0, sp, 0x10
    jal     ReadPad
    li      a1, PAD_SAMPLES
    blez    v0, @@return
    lui     t0, hi(PAD_HELD)
    lw      t1, lo(PAD_HELD)(t0)
    lui     t2, hi(PadLast)
    lw      t2, lo(PadLast)(t2)     ; the sample before. Not PAD_HELD: there a short press is still down when it comes again
    li      t3, 0                   ; pressed in any
    addiu   t4, sp, 0x10
    move    t5, v0
@@sample:
    lw      t6, 4(t4)
    nor     t7, t2, zero
    and     t7, t6, t7
    or      t3, t3, t7
.if DEBUG_BUILD
    andi    v1, t7, 0x4000          ; cross: when
    beqz    v1, @@other
    lw      v1, 0(t4)
    li      t8, DebugPress
    sw      v1, 0(t8)
    li      v1, 1
    sw      v1, 4(t8)
@@other:
.endif
    move    t2, t6
    addiu   t5, t5, -1
    bnez    t5, @@sample
    addiu   t4, t4, 16
    lui     t7, hi(PadLast)
    sw      t6, lo(PadLast)(t7)
    andi    t3, t3, 0xFFFF          ; not HOME and HOLD
    nor     t7, t3, zero
    and     t1, t1, t7
    sw      t1, lo(PAD_HELD)(t0)
    lw      a0, 0x58(sp)
    lw      t5, -16(t4)             ; the newest one, for the stick
    lw      t7, -8(t4)
    or      t6, t6, t3
    sw      t5, 0(a0)
    sw      t6, 4(a0)
    sw      t7, 8(a0)
.if DEBUG_BUILD
    lui     t0, hi(ExtraState)
    lw      t0, lo(ExtraState)(t0)
    bgez    t0, @@return
    sw      v0, 0x54(sp)
    addiu   a0, sp, 0x10
    move    a1, v0
    jal     InputPad
    move    a2, t3
    lw      v0, 0x54(sp)
.endif
@@return:
    lw      ra, 0x5C(sp)
    jr      ra
    addiu   sp, sp, 0x60
PadLast:        .word 0
.endarea
