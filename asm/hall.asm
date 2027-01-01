; An item box in the village and the Gathering Hall, and meals at the hall's tables. A place where
; circle does something is a "spot"; ours are looked at after the room's own. The box is the
; game's; meals use the kitchen's menu and rules, without the scene, which only works in the
; kitchen. online.asm tells the other players.

SPOT_BOX        equ 6               ; the game's kinds
SPOT_SEAT       equ 7
SPOT_QUESTS     equ 8
VILLAGE_CHEST   equ 4               ; in Signs: no chest, but the quest board of village.asm
NOWHERE         equ 0x7FFF          ; the room of what is not there until village.asm is
SPOT_SIZE       equ 24
SIGN_SIZE       equ 24
PLATE_WORDS     equ (2 + 8 + 18 + 2)
GLYPH_WORDS     equ (8 + 18)        ; of the packet the game makes for a letter
MEAL_ASK        equ 2               ; HallMealStep: sit or eat?
MEAL_ASK_NEW    equ 3               ; the same, in the frame of the press that asked for it
; from 4 on: farm.asm

; In place of the call that finds the spot the player stands on. a0 = player
SpotHook:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s0, 0x08(sp)
    jal     FindSpot
    move    s0, a0
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     t3, SAVE_ROOM(v0)
    li      v0, FarmHere
    sw      zero, 0(v0)
    li      t4, SpotsSeen           ; what SpotsDraw needs
    li      v0, SPOTS_FRAMES
    sw      v0, 0(t4)
    sw      t3, 4(t4)
    lw      v0, PLAYER_X(s0)
    sw      v0, 8(t4)
    lw      v0, PLAYER_X + 8(s0)
    sw      v0, 12(t4)
    sw      s0, SPOTS_HUNTER(t4)
    lui     v0, hi(MENU_PTR)
    lw      v0, lo(MENU_PTR)(v0)
    lw      v0, 0(v0)
    sltiu   t5, v0, 1               ; no menu is open
    sw      t5, 16(t4)
    li      t2, Spots
@@spot:
    lh      v0, 0(t2)
    beqz    v0, @@return
    nop
    bne     v0, t3, @@next
    lhu     t4, 2(t2)
    li      v1, SettingValues
    xori    t4, t4, SPOT_SEAT
    bnel    t4, zero, @@option
    lbu     v0, OPT_SPOTS(v1)
    lbu     v0, OPT_FARM(v1)
@@option:
    li      v1, SPOT_QUESTS ^ SPOT_SEAT
    beql    t4, v1, @@wanted
    li      v0, 1
@@wanted:
    beqz    v0, @@next
    lwc1    f0, 4(t2)
    lwc1    f1, PLAYER_X(s0)
    sub.s   f0, f0, f1
    mul.s   f0, f0, f0
    lwc1    f1, 12(t2)
    lwc1    f2, PLAYER_X + 8(s0)
    sub.s   f1, f1, f2
    mul.s   f1, f1, f1
    add.s   f0, f0, f1              ; the distance, squared
    lwc1    f1, 16(t2)
    mul.s   f1, f1, f1
    c.le.s  f0, f1
    nop
    bc1f    @@next
    lw      v0, PLAYER_SPOT(s0)
    bnez    v0, @@next
    nop
    sw      t2, PLAYER_SPOT(s0)
    sltiu   t4, t4, 1               ; our seats are boxes that open the farm's menu
    li      v0, FarmHere
    sw      t4, 0(v0)
@@next:
    b       @@spot
    addiu   t2, t2, SPOT_SIZE
@@return:
    lw      s0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In place of the call that draws the scene, once a frame: the camera is final. Everything here is
; placed as exactly as the scene itself. Whole pixels made it tremble when the camera moved.
; a0 is that call's. In the drawing functions: s0 = hud, s1 = font, s2 = sign.
SpotsDraw:
    li      v0, SpotsSeen
    lw      v1, 0(v0)
    blez    v1, @@skip
    addiu   v1, v1, -1
    sw      v1, 0(v0)
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      a0, 0x28(sp)
    lui     v0, hi(CAMERA_PTR)
    lw      v0, lo(CAMERA_PTR)(v0)
    beqz    v0, @@return
    lui     v0, hi(HUD_PTR)
    lw      s0, lo(HUD_PTR)(v0)
    beqz    s0, @@return
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    beqz    s1, @@return
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x24(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x20(sp)
    lbu     v0, FONT_NOW(s1)
    sw      v0, 0x1C(sp)
    li      v0, LAYER_LABELS - LAYER_HUD
    sb      v0, FONT_LAYER(s1)
    sb      v0, FONT_NOW(s1)
    li      v0, C_YELLOW
    sb      v0, FONT_STYLE+2(s1)
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      v1, SpotsSeen
    lw      s3, 16(v1)
    lbu     v0, HUD_START(s0)
    beqz    v0, @@signs
    nop
    li      s3, 0                   ; no names over the START menu
@@signs:
    li      s2, Signs
@@sign:
    lh      v0, 0(s2)
    beqz    v0, @@restore
    nop
    li      v1, SpotsSeen
    lw      v1, 4(v1)
    bne     v0, v1, @@next
    lw      v1, 16(s2)
    li      v0, TextFarmMenu
    li      t0, SettingValues
    bnel    v0, v1, @@option
    lbu     v0, OPT_SPOTS(t0)
    lbu     v0, OPT_FARM(t0)
@@option:
    lhu     v1, 2(s2)
    li      t0, VILLAGE_CHEST
    beql    v1, t0, @@wanted
    li      v0, 1
@@wanted:
    beqz    v0, @@next
    lhu     v0, 2(s2)
    beqz    v0, @@label
    nop
    jal     DrawChest
    lw      a0, 0x28(sp)
@@label:
    beqz    s3, @@next
    nop
    jal     DrawSign
    nop
@@next:
    b       @@sign
    addiu   s2, s2, SIGN_SIZE
@@restore:
    lw      v0, 0x24(sp)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 0x20(sp)
    sb      v0, FONT_LINE(s1)
    lw      v0, 0x1C(sp)
    sb      v0, FONT_NOW(s1)
@@return:
    lw      a0, 0x28(sp)
    lw      s3, 0x2C(sp)
    lw      s2, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    addiu   sp, sp, 0x40
@@skip:
    j       DrawScene
    nop

; The item box of the player's house, with the game's own functions: its place goes through the
; camera's matrix like everything in the room. a0 = the drawing lists, s2 = sign.
DrawChest:
    lhu     v0, 2(s2)
    li      v1, VILLAGE_CHEST
    bne     v0, v1, @@chest
    nop
    j       VillageDraw
    nop
@@chest:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    move    s0, a0
    jal     BeginList
    li      a1, LAYER_WORLD
    beqz    v0, @@return
    move    a0, s0
    lhu     v0, 2(s2)
    sll     v0, v0, 6
    li      a1, ChestMatrix - 64
    jal     SetWorldMatrix
    addu    a1, a1, v0
    li      s1, ChestList
@@word:
    lw      a1, 0(s1)
    jal     AddCommand
    move    a0, s0
    addiu   s1, s1, 4
    li      v0, ChestListEnd
    bne     s1, v0, @@word
    nop
    jal     EndList
    move    a0, s0
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; A sign's name on a plate, if the player is near. The game's letters stand on whole pixels, so its
; packets for them are changed: a place in floats, and the colour of the whole text.
DrawSign:
    addiu   sp, sp, -(0x40 + 8 + PLATE_WORDS*4)
    sw      ra, 0x3C(sp)
    sw      s3, 0x38(sp)
    sw      s4, 0x34(sp)
    sw      s5, 0x30(sp)
    sw      s6, 0x2C(sp)
    sw      s7, 0x28(sp)
    li      v1, SpotsSeen
    lwc1    f12, 4(s2)
    lwc1    f14, 12(s2)
    lwc1    f0, 8(v1)
    sub.s   f0, f0, f12
    mul.s   f0, f0, f0
    lwc1    f1, 12(v1)
    sub.s   f1, f1, f14
    mul.s   f1, f1, f1
    add.s   f0, f0, f1
    li      v0, LABEL_RANGE
    mtc1    v0, f1
    c.le.s  f0, f1
    lwc1    f13, 8(s2)
    bc1f    @@return
    nop
    li      a2, ProjectIn
    swc1    f12, 0(a2)
    swc1    f13, 4(a2)
    swc1    f14, 8(a2)
    lui     v0, 0x3F80
    sw      v0, 12(a2)
    lui     v0, hi(CAMERA_PTR)
    lw      a0, lo(CAMERA_PTR)(v0)
    jal     Project
    addiu   a1, a2, 0x10
    li      t0, ProjectOut
    lwc1    f0, 8(t0)               ; the depth: DEPTH_FAR far away, more behind the camera
    trunc.w.s f0, f0
    mfc1    v0, f0
    addiu   v0, v0, -1
    li      v1, DEPTH_FAR - 1
    sltu    v0, v0, v1
    beqz    v0, @@return
    lwc1    f1, 0(t0)
    lwc1    f2, 4(t0)
    trunc.w.s f0, f1
    mfc1    v0, f0
    addiu   v0, v0, 200             ; far off the screen
    sltiu   v0, v0, 880
    beqz    v0, @@return
    trunc.w.s f0, f2
    mfc1    v0, f0
    addiu   v0, v0, 100
    sltiu   v0, v0, 472
    beqz    v0, @@return
    lwc1    f0, 20(s2)              ; half of its width
    sub.s   f1, f1, f0
    swc1    f1, 0x10(sp)
    swc1    f2, 0x14(sp)

    ; The plate, and what the letters need from the GPU
    li      v1, SettingValues
    lbu     v1, OPT_BACKING(v1)
    li      v0, PlateAlphas
    addu    v0, v0, v1
    lbu     v0, 0(v0)
    sll     v1, v0, 4
    or      v0, v0, v1
    sll     t5, v0, 24              ; black, that opaque
    addiu   a1, sp, 0x40
    sw      zero, 0(a1)
    li      v0, PLATE_WORDS
    sw      v0, 4(a1)
    lui     v0, hi(GRAPHICS_PTR)
    lw      a0, lo(GRAPHICS_PTR)(v0)
    lui     v0, 8
    addu    v0, v0, a0
    lw      t0, 0x198(v0)           ; where AddPacket will copy it to
    lui     v0, 0xFF00
    and     t1, t0, v0
    srl     t1, t1, 8
    lui     v0, 0x1000
    or      t1, t1, v0              ; the address's upper part
    sw      t1, 8(a1)
    sll     t2, t0, 8
    srl     t2, t2, 8
    addiu   v0, t2, 40
    lui     v1, 0x0800
    or      v0, v0, v1
    sw      v0, 12(a1)              ; jump over the two corners
    li      v0, 0xC0C00000          ; float -6
    mtc1    v0, f3
    add.s   f3, f1, f3
    li      v0, 0xC0400000          ; float -3
    mtc1    v0, f4
    add.s   f4, f2, f4
    add.s   f5, f1, f0
    add.s   f5, f5, f0
    li      v0, 0x40C00000          ; float 6
    mtc1    v0, f6
    add.s   f5, f5, f6
    li      v0, 0x41880000          ; float 17
    mtc1    v0, f6
    add.s   f6, f2, f6
    sw      t5, 16(a1)
    swc1    f3, 20(a1)
    swc1    f4, 24(a1)
    sw      zero, 28(a1)
    sw      t5, 32(a1)
    swc1    f5, 36(a1)
    swc1    f6, 40(a1)
    sw      zero, 44(a1)
    addiu   t3, a1, 48
    li      t4, PlateList
@@state:
    lw      v0, 0(t4)
    sw      v0, 0(t3)
    addiu   t4, t4, 4
    li      v0, PlateListEnd
    bne     t4, v0, @@state
    addiu   t3, t3, 4
    addiu   v0, t2, 8
    lui     v1, 0x0100
    or      v0, v0, v1
    sw      v0, 48(a1)              ; where the corners are
    jal     AddPacket
    li      a2, LAYER_LABELS

    ; Written off the screen as well, which keeps the letters in the game's sheet of them. That
    ; also gives the list of letters.
    li      a1, 600
    li      a2, 300
    lw      a3, 16(s2)
    jal     DrawText
    move    a0, s1
    lbu     v0, FONT_COUNTS + LAYER_LABELS - LAYER_HUD(s1)
    beqz    v0, @@return
    addiu   v0, v0, -1
    sll     v1, v0, 3
    sll     v0, v0, 2
    addu    v0, v0, v1              ; 12 bytes each
    lw      s3, FONT_QUEUES + 4*(LAYER_LABELS - LAYER_HUD)(s1)
    addu    s3, s3, v0
    lh      v0, 0(s3)
    li      v1, 600
    bne     v0, v1, @@return        ; the game's list is full
    nop
    li      s4, 0x55000000          ; first the shadow, one pixel off
    sh      zero, FONT_PEN + 2(s1)
@@text:
    sh      zero, FONT_PEN(s1)
    lw      s6, 8(s3)
@@letter:
    lhu     s7, 0(s6)
    beqz    s7, @@textDone
    move    a1, s7
    jal     LetterWidth
    move    a0, s1
    move    s5, v0
    lui     v0, hi(GRAPHICS_PTR)
    lw      v0, lo(GRAPHICS_PTR)(v0)
    lui     v1, 8
    addu    v0, v0, v1
    lw      v0, 0x198(v0)
    sw      v0, 0x18(sp)
    move    a0, s1
    move    a1, s7
    move    a2, s5
    jal     DrawLetter              ; nothing for a space, or a letter not in the sheet yet
    move    a3, s3
    lui     v0, hi(GRAPHICS_PTR)
    lw      v0, lo(GRAPHICS_PTR)(v0)
    lui     v1, 8
    addu    v0, v0, v1
    lw      v0, 0x198(v0)
    lw      t0, 0x18(sp)
    addiu   v1, t0, GLYPH_WORDS*4
    bne     v0, v1, @@advance
    nop
    li      v0, 0x12800182          ; place in the texture (16 bits), on the screen (floats)
    sw      v0, 0x58(t0)
    sw      s4, 0x54(t0)
    lwc1    f1, 0x10(sp)
    lwc1    f2, 0x14(sp)
    sll     v0, s4, 8
    bnez    v0, @@place
    lui     v0, 0x3F80
    mtc1    v0, f0
    add.s   f1, f1, f0
    add.s   f2, f2, f0
@@place:
    li      t1, 2
@@corner:
    lh      v0, 8(t0)
    mtc1    v0, f0
    cvt.s.w f0, f0
    add.s   f0, f0, f1
    lh      v0, 10(t0)
    swc1    f0, 4(t0)
    mtc1    v0, f0
    cvt.s.w f0, f0
    add.s   f0, f0, f2
    swc1    f0, 8(t0)
    sw      zero, 12(t0)
    addiu   t1, t1, -1
    bnez    t1, @@corner
    addiu   t0, t0, 16
@@advance:
    move    a0, s1
    move    a1, s7
    move    a2, s5
    jal     LetterStep
    lbu     a3, 4(s3)
    andi    v0, v0, 0xFF
    lhu     v1, FONT_PEN(s1)
    addu    v0, v0, v1
    sh      v0, FONT_PEN(s1)
    b       @@letter
    addiu   s6, s6, 2
@@textDone:
    sll     v0, s4, 8
    bnez    v0, @@return
    lw      v0, FONT_PALETTE + C_YELLOW*4(s1)
    sll     v0, v0, 8
    srl     v0, v0, 8
    b       @@text                  ; now in its colour
    or      s4, s4, v0
@@return:
    lw      s7, 0x28(sp)
    lw      s6, 0x2C(sp)
    lw      s5, 0x30(sp)
    lw      s4, 0x34(sp)
    lw      s3, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40 + 8 + PLATE_WORDS*4

; Jumped to for circle on a seat. s1 = menu, s3 = player
SeatSpot:
    li      v0, FarmHere
    lw      v0, 0(v0)
    beqz    v0, @@town
    nop
    j       FarmSpot
    nop
@@town:
    li      v0, SettingValues
    lbu     v0, OPT_SPOTS(v0)
    beqz    v0, @@sit
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_ROOM(v0)
    li      v1, ROOM_HALL
    bne     v0, v1, @@sit
    lbu     v0, PLAYER_ACTION(s3)   ; the game only lets one sit down who stands still
    beqz    v0, @@ask
    li      v1, 0x55
    bne     v0, v1, @@sit
    nop
@@ask:
    lui     v0, hi(QUESTION_PTR)
    lw      s0, lo(QUESTION_PTR)(v0)
    move    a0, s0
    li      a1, 3                   ; with two answers
    li      a2, TextQuestion
    jal     OpenQuestion
    li      a3, 0x12
    sb      zero, QUESTION_ROW(s0)
    li      v0, HallMealStep
    li      v1, MEAL_ASK_NEW
    sw      v1, 0(v0)
    sw      s3, 4(v0)
    li      v0, STATE_HALL_MEAL
    sw      v0, 0(s1)
    li      v0, 1
    sb      v0, 8(s1)
    j       SPOT_DONE
    nop
@@sit:
    j       SPOT_SIT
    nop

; In place of the calls that get the two answers of a question. s2 = the question
AnswerLeft:
    li      v1, TextSit
    b       OurAnswer
    nop
AnswerRight:
    li      v1, TextKitchen
OurAnswer:
    li      v0, TextQuestion
    lw      t0, QUESTION_TEXT(s2)
    bne     t0, v0, @@game
    nop
    jr      ra
    move    v0, v1
@@game:
    j       GetText
    nop

; The menu state of our question and of a meal in the hall, once a frame. s0 = menu; s1 and s2
; are free.
HallMeal:
    li      s2, HallMealStep
    lw      v0, 0(s2)
    slti    v1, v0, FARM_SHOW
    beqz    v1, @@farm
    li      v1, MEAL_ASK_NEW
    bne     v0, v1, @@asked
    nop
    li      v0, MEAL_ASK
    b       @@done
    sw      v0, 0(s2)
@@farm:
    j       FarmMenu
    nop
@@asked:
    li      v1, MEAL_ASK
    bne     v0, v1, @@meal
    lui     v0, hi(QUESTION_PTR)
    lw      s1, lo(QUESTION_PTR)(v0)
    lui     v0, hi(PRESSED)
    lhu     v0, lo(PRESSED)(v0)
    andi    v0, v0, BUTTON_CIRCLE
    beqz    v0, @@answer
    nop
    lui     v0, hi(SOUNDS_PTR)      ; circle: neither
    lw      a0, lo(SOUNDS_PTR)(v0)
    li      a1, 6
    li      a2, 0x14
    li      a3, 0
    li      t0, 0
    li      t1, 0
    li      t2, 0
    jal     PlaySound
    li      t3, 0
    b       @@leave
    sb      zero, 0(s1)
@@answer:
    jal     RunQuestion
    move    a0, s1
    beqz    v0, @@done
    li      v1, 1
    sb      zero, 0(s1)             ; closes it
    bne     v0, v1, @@eat
    nop
    sw      zero, 0(s0)             ; first, as sitting down online opens a state of its own
    sb      zero, 8(s0)
    jal     SitDown
    lw      s1, 4(s2)
    b       @@done
    nop
@@eat:
    li      a1, TextEaten
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v1, SAVE_EATEN(v0)
    bnez    v1, @@refuse
    nop
    li      a1, TextNoKitchen
    lw      v1, SAVE_KITCHEN(v0)
    beqz    v1, @@refuse
    lui     v0, hi(KITCHEN_PTR)
    lw      s1, lo(KITCHEN_PTR)(v0)
    jal     SetUpKitchen            ; the game does this on entering the kitchen
    move    a0, s1
    jal     CountChefs
    move    a0, s1
    lui     v1, hi(TEXT_NO_CHEFS)
    beqz    v0, @@refuse_id
    lhu     s2, lo(TEXT_NO_CHEFS)(v1)
    move    a0, s1
    jal     MealPrice
    move    a1, v0
    lui     v1, hi(SAVE_PTR)
    lw      v1, lo(SAVE_PTR)(v1)
    lw      v1, SAVE_MONEY(v1)
    slt     v0, v1, v0
    lui     v1, hi(TEXT_NO_MONEY)
    bnez    v0, @@refuse_id
    lhu     s2, lo(TEXT_NO_MONEY)(v1)
    jal     StartMealMenu
    move    a0, s1
    li      v0, HallMealStep
    b       @@done
    sw      zero, 0(v0)
@@refuse_id:
    move    a0, s0
    jal     GetLobbyText
    move    a1, s2
    move    a1, v0
@@refuse:
    lui     v0, hi(HUD_PTR)
    jal     ShowMessage
    lw      a0, lo(HUD_PTR)(v0)
@@leave:
    sw      zero, 0(s0)
    b       @@done
    sb      zero, 8(s0)
@@meal:
    lui     v1, hi(KITCHEN_PTR)
    lw      s1, lo(KITCHEN_PTR)(v1)
    lw      v0, 0(s2)
    bnez    v0, @@confirm
    move    a0, s1
    jal     MealMenu
    nop
    blez    v0, @@not_yet
    nop
    b       @@done
    sw      v0, 0(s2)               ; 1
@@confirm:
    jal     ConfirmMeal             ; takes the money
    nop
@@not_yet:
    beqz    v0, @@done
    nop
    bltz    v0, @@close
    nop
    jal     ClearCooks
    move    a0, s1
    li      s2, 0
@@chef:                             ; whose skills work this time
    move    a0, s1
    jal     HasChef
    move    a1, s2
    beqz    v0, @@next_chef
    move    a0, s1
    jal     ChefSucceeds
    move    a1, s2
    beqz    v0, @@next_chef
    move    a0, s1
    jal     MarkCook
    move    a1, s2
@@next_chef:
    addiu   s2, s2, 1
    slti    v0, s2, 5
    bnez    v0, @@chef
    nop
    li      s2, MealSteps
@@step:
    lw      v0, 0(s2)
    jalr    v0
    move    a0, s1
    addiu   s2, s2, 4
    li      v0, MealStepsEnd
    bne     s2, v0, @@step
    nop
    lui     v0, hi(SAVE_PTR)
    jal     LookHook                ; the skills are part of the look
    lw      a0, lo(SAVE_PTR)(v0)
@@close:
    sw      zero, 0(s0)
    li      v0, 1
    sb      v0, 8(s0)
@@done:
    j       MENU_DONE
    nop

; (s0 = menu, s1 = player): sits down on the seat the player stands at, with the game's code for
; it. That is the end of a function, so its stack frame is made here.
SitDown:
    lw      v0, PLAYER_SPOT(s1)
    beqz    v0, @@gone
    nop
    lhu     v1, 2(v0)
    li      t0, SPOT_SEAT
    bne     v1, t0, @@gone
    nop
    addiu   sp, sp, -0xA0
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s2, 0x14(sp)
    sw      s1, 0x10(sp)
    sw      s0, 0x0C(sp)
    move    s3, s1
    move    s1, s0
    lw      v1, 4(v0)
    sw      v1, 0x90(sp)
    lw      v1, 8(v0)
    sw      v1, 0x94(sp)
    lw      v1, 12(v0)
    sw      v1, 0x98(sp)
    sw      zero, 0x9C(sp)
    j       SPOT_SIT
    lhu     s2, 20(v0)
@@gone:
    jr      ra
    nop

.align 4
; What the kitchen's scenes call after the meal, in their order
MealSteps:      .word 0x09A5D140, 0x09A5C810, 0x09A5C9B0, 0x09A5CB58, 0x09A5CE18, 0x09A5CF78
                .word 0x09A5B340, ClearCooks
MealStepsEnd:
HallMealStep:   .word 0, 0            ; and the player who sat down

; Like the game's: room (its own number here), kind; x, y, z; radius; angle, 0
Spots:
    .halfword ROOM_VILLAGE, SPOT_BOX
    .float  BOX_VILLAGE_X, 10.0, BOX_VILLAGE_Z, BOX_VILLAGE_R
    .halfword 0, 0
    .halfword ROOM_HALL, SPOT_BOX
    .float  BOX_HALL_X, 32.0, BOX_HALL_Z, BOX_HALL_R
    .halfword 0, 0
    .halfword ROOM_FARM, SPOT_SEAT
    .float  BOX_FARM_X, 0.0, BOX_FARM_Z, BOX_FARM_R
    .halfword 0, 0
    .halfword ROOM_HALL, SPOT_SEAT
    .float  BOX_FARM2_X, CHEST_FARM2_Y, BOX_FARM2_Z, BOX_FARM2_R
    .halfword 0, 0
VillageSpot:
    .halfword NOWHERE, SPOT_QUESTS
    .float  VILLAGE_SPOT_X, VILLAGE_BOARD_Y, VILLAGE_SPOT_Z, VILLAGE_SPOT_R
    .halfword 0, 0
    .word   0
; What there is to see: room, which chest or 0; x, y, z of the name; name and half its width.
; In the village, the box is one of its own barrels.
Signs:
    .halfword ROOM_VILLAGE, 0
    .float  BARREL_X, BARREL_TOP + LABEL_ABOVE, BARREL_Z
    .word   TextBox
    .float  28.0
    .halfword ROOM_HALL, 1
    .float  CHEST_HALL_X, CHEST_HALL_Y + 149.0*CHEST_SIZE + LABEL_ABOVE, CHEST_HALL_Z
    .word   TextBox
    .float  28.0
    .halfword ROOM_HALL, 0
    .float  TABLE_1_X, TABLE_TOP + LABEL_ABOVE, TABLE_1_Z
    .word   TextKitchen
    .float  24.5
    .halfword ROOM_HALL, 0
    .float  TABLE_2_X, TABLE_TOP + LABEL_ABOVE, TABLE_2_Z
    .word   TextKitchen
    .float  24.5
    .halfword ROOM_FARM, 2
    .float  CHEST_FARM_X, CHEST_FARM_Y + 149.0*CHEST_SIZE + LABEL_ABOVE, CHEST_FARM_Z
    .word   TextFarmMenu
    .float  38.5
    .halfword ROOM_HALL, 3
    .float  CHEST_FARM2_X, CHEST_FARM2_Y + 149.0*CHEST_SIZE + LABEL_ABOVE, CHEST_FARM2_Z
    .word   TextFarmMenu
    .float  38.5
VillageSign:
    .halfword NOWHERE, VILLAGE_CHEST
    .float  VILLAGE_BOARD_X, VILLAGE_SIGN_Y, VILLAGE_BOARD_Z
    .word   VillageText
    .float  38.5
HallsSign:                          ; the cat's: only in the online hall (halls.asm), so it is the last
    .halfword 0, 0
    .float  HALL_SIGN_X, HALL_SIGN_Y, HALL_SIGN_Z
    .word   TextHalls
    .float  42.0
BoardSign:                          ; over the quest board, the same as in the village (village.asm)
    .halfword 0, 0
    .float  BOARD_SIGN_X, BOARD_SIGN_Y, BOARD_SIGN_Z
    .word   VillageText
    .float  38.5
    .word   0
FarmHere:       .word 0             ; the player stands at a box that opens the farm's menu
SpotsSeen:      .word 0, 0, 0, 0, 0, 0  ; frames left to draw; room; player's x, z; names on; the player
; The first word is replaced: the corners' address. Then a rectangle of colour (32 bits) and place
; (floats), and for the letters: blending, their texture's filter, and full opacity.
PlateList:
    .word   0x01000000, 0x23000000, 0x1D000000, 0x21000001, 0xDF000032, 0x22000001, 0xDBFF0003
    .word   0xC9000100, 0xC0000000, 0xC7000000, 0xC6000101, 0x50000001, 0x1E000000, 0x1280019C
    .word   0x04060002, 0x1E000001, 0x580000FF
    .word   0x10000000, 0x08000000  ; the game puts the next packet's address here
PlateListEnd:
; The box: 4-bit texture and its 16 colours, 16-bit vertices as on the disc, triangles
ChestList:
    .word   0x1E000001, 0xC2000001, 0xC3000004
    .word   0xA0000000 | (ChestTexture & 0xFFFFFF), 0xA8000080 | (ChestTexture >> 24) << 16
    .word   0xB8000707, 0xC500FF01
    .word   0xB0000000 | (ChestColours & 0xFFFFFF), 0xB1000000 | (ChestColours >> 24) << 16
    .word   0xC4000001, 0xCB000000, CHEST_U_SCALE, CHEST_V_SCALE, 0x1200111A
    .word   0x10000000 | (ChestVertices >> 24) << 16, 0x13000000
    .word   0x01000000 | (ChestVertices & 0xFFFFFF), 0x02000000 | (ChestTriangles & 0xFFFFFF)
    .word   0x04030000 | CHEST_CORNERS
ChestListEnd:
.align 16
ChestMatrix:                        ; for each: its right, up and front, and its place
    .float  CHEST_FACES_Z * CHEST_UNIT, 0.0, -CHEST_FACES_X * CHEST_UNIT, 0.0
    .float  0.0, CHEST_UNIT, 0.0, 0.0
    .float  CHEST_FACES_X * CHEST_UNIT, 0.0, CHEST_FACES_Z * CHEST_UNIT, 0.0
    .float  CHEST_HALL_X, CHEST_HALL_Y, CHEST_HALL_Z, 1.0
    .float  FARM_FACES_Z * CHEST_UNIT, 0.0, -FARM_FACES_X * CHEST_UNIT, 0.0
    .float  0.0, CHEST_UNIT, 0.0, 0.0
    .float  FARM_FACES_X * CHEST_UNIT, 0.0, FARM_FACES_Z * CHEST_UNIT, 0.0
    .float  CHEST_FARM_X, CHEST_FARM_Y, CHEST_FARM_Z, 1.0
    .float  FARM2_FACES_Z * CHEST_UNIT, 0.0, -FARM2_FACES_X * CHEST_UNIT, 0.0
    .float  0.0, CHEST_UNIT, 0.0, 0.0
    .float  FARM2_FACES_X * CHEST_UNIT, 0.0, FARM2_FACES_Z * CHEST_UNIT, 0.0
    .float  CHEST_FARM2_X, CHEST_FARM2_Y, CHEST_FARM2_Z, 1.0
TextBox:        .asciiz "Item Box"
TextKitchen:    .asciiz "Kitchen"
TextSit:        .asciiz "Sit"
TextHalls:      .asciiz "Change World"
TextQuestion:   .asciiz "Take a seat, or order a meal?"
TextEaten:      .asciiz "You have already eaten."
TextNoKitchen:  .asciiz "You have no kitchen yet."
.align 4
