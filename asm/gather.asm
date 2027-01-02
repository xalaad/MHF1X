; What can be done where the hunter stands: its icon in the frame of the game's clock, above the place, with an edge that fills until the item comes (RingDraw), and the
; places of the quest on the map (MapSpots). The icons are the game's own, those of items. Nothing here changes how long anything takes.

KIND_GATHER     equ 1                   ; in KindItems
KIND_MINE       equ 2
KIND_BUGS       equ 3
KIND_FISH       equ 4
KIND_CARCASS    equ 5
KIND_BED        equ 8
KIND_SEEDS      equ 15
KIND_ITEM       equ 0x100               ; and more: the icon of that item itself
; Ring
R_ACTION        equ 0                   ; the one it shows, 0 = none
R_PHASE         equ 4
R_CLOCK         equ 8                   ; float: how far it is, in the clock of movements (60 a second)
R_KIND          equ 12
R_PLACE         equ 16                  ; float x, y, z, 1
R_FARM          equ 32                  ; 1 = at the farm
R_GRAY          equ 40                  ; 1 = nothing is left
R_CROSS         equ 36                  ; 1 = the hunter does not have what it takes
; RingActions
RA_ACTION       equ 0
RA_KIND         equ 1
RA_CLOCK        equ 2                   ; u16: when the item comes
RA_SIZE         equ 4
FARM_ACTIONS    equ 8                   ; the kind of action of everything one does at the farm
FF_FIRST        equ 1                   ; FarmFinds
FF_COUNT        equ 2
FF_STEP         equ 3
FF_SIZE         equ 4
SEGMENTS        equ 32                  ; of a ring
QUAD_WORDS      equ 18                  ; 4 corners, 2 commands
MAP_PIXELS      equ 0x43160000          ; float 150: the whole map at size 1
MAP_NEAR        equ 20                  ; without a map the game draws so much of it around the hunter
MAP_MOST        equ 100                 ; places
GRAY_ICON       equ 72                  ; of 255: of a place that is used up
CROSS_QUADS     equ 4                   ; two bars, each with a dark edge
ZZZ_QUADS       equ 9
TABLES          equ 512                 ; of items: more than places use

; Once a step at the farm: the hunter is the one the spots are looked up for (hall.asm)
FarmRing:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s0, 0x08(sp)
    li      v1, SpotsSeen
    lw      a0, SPOTS_HUNTER(v1)
    beqz    a0, @@return
    lw      v0, 4(v1)
    li      t0, ROOM_FARM               ; until then it is the hunter of the last place
    bne     v0, t0, @@return
    lw      v0, 0(v1)
    blez    v0, @@busy
    lw      v0, 16(v1)                  ; no menu is open
    bnez    v0, @@draw
    nop
@@busy:                                 ; the spots are not looked up during an action
    lbu     v0, UNIT_ACTION_KIND(a0)
    li      v1, FARM_ACTIONS
    bne     v0, v1, @@return
    nop
@@draw:
    lui     v0, hi(CAMERA_PTR)
    lw      v0, lo(CAMERA_PTR)(v0)
    beqz    v0, @@return
    lui     v0, hi(HUD_PTR)
    lw      s0, lo(HUD_PTR)(v0)
    beqz    s0, @@return
    nop
    lbu     v0, HUD_START(s0)
    bnez    v0, @@return
    nop
    lbu     v0, HUD_LAYER(s0)
    sw      v0, 0x04(sp)
    li      v0, LAYER_LABELS
    sb      v0, HUD_LAYER(s0)
    jal     RingShow
    li      a1, 1
    lw      v0, 0x04(sp)
    sb      v0, HUD_LAYER(s0)
@@return:
    lw      s0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Once a step in quests: (a0 = hunter), s0 = hud
RingDraw:
    lbu     v0, HUD_MENU(s0)
    beqz    v0, RingShow
    li      a1, 0
    jr      ra
    nop

; (a0 = hunter, a1 = 1 at the farm), s0 = hud
RingShow:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s2, 0x38(sp)
    sw      s3, 0x34(sp)
    sw      s4, 0x30(sp)
    sw      s5, 0x2C(sp)
    sw      s6, 0x28(sp)
    move    s2, a0
    li      s3, Ring
    li      v0, SettingValues
    lbu     v0, OPT_RING(v0)
    beqz    v0, @@return
    sw      a1, R_FARM(s3)
    ; Is it one of the actions that bring something?
    lbu     v0, UNIT_ACTION_KIND(s2)
    lbu     t0, UNIT_ACTION(s2)
    li      s4, RingActions
    beqz    a1, @@where
    li      v1, 0
    li      s4, FarmActions
    li      v1, FARM_ACTIONS
    addiu   t0, t0, 1                   ; they begin with 0, which ends the table
@@where:
    bne     v0, v1, @@idle
    nop
@@action:
    lbu     v0, RA_ACTION(s4)
    beqz    v0, @@idle
    nop
    bnel    v0, t0, @@action
    addiu   s4, s4, RA_SIZE
    lbu     s5, UNIT_PHASE(s2)
    lw      v0, R_ACTION(s3)
    bne     v0, t0, @@begins
    lw      v0, R_PHASE(s3)
    sltu    v0, s5, v0
    beqz    v0, @@goes_on
    nop
@@begins:
    sw      t0, R_ACTION(s3)
    sw      zero, R_CLOCK(s3)
    jal     RingFind                    ; where: the last use may end it while it is still shown
    move    a0, s2
    sw      zero, R_CROSS(s3)           ; the tool may break now
    sw      zero, R_GRAY(s3)
    sltiu   v1, v0, KIND_ITEM           ; what the place gives most
    beqz    v1, @@shown
    move    t0, v0
    lw      t0, R_KIND(s3)              ; or what was shown just now
@@shown:
    lbu     v0, RA_KIND(s4)
    li      v1, KIND_GATHER
    beq     v0, v1, @@place
    li      v1, KIND_SEEDS
    bne     v0, v1, @@kind
    nop
    li      v0, 0                       ; nothing while one plants a field
@@place:
    sltiu   v1, t0, KIND_ITEM
    beqzl   v1, @@kind
    move    v0, t0
@@kind:
    sw      v0, R_KIND(s3)
@@goes_on:
    beqz    s5, @@counted
    sw      s5, R_PHASE(s3)
    lwc1    f0, R_CLOCK(s3)
    lwc1    f1, UNIT_CLOCK_STEP(s2)
    add.s   f0, f0, f1
    swc1    f0, R_CLOCK(s3)
@@counted:
    lhu     v0, RA_CLOCK(s4)
    mtc1    v0, f1
    cvt.s.w f1, f1
    lwc1    f0, R_CLOCK(s3)
    div.s   f0, f0, f1
    li      v0, SEGMENTS
    mtc1    v0, f1
    cvt.s.w f1, f1
    mul.s   f0, f0, f1
    trunc.w.s f0, f0
    mfc1    s5, f0                      ; so many segments are lit
    li      s6, RING_FILL
    sltiu   v0, s5, SEGMENTS
    bnez    v0, @@show
    nop
    li      s6, RING_DONE
    b       @@show
    li      s5, SEGMENTS
@@idle:
    sw      zero, R_ACTION(s3)
    jal     RingFind
    move    a0, s2
    sw      v0, R_KIND(s3)
    move    a3, v0
    lw      v1, R_FARM(s3)
    beqz    v1, @@tool
    li      v1, KIND_SEEDS
    bne     a3, v1, @@has_it            ; at the farm only planting needs something
    li      v0, 1
@@tool:
    jal     HasTool
    move    a0, s2
@@has_it:
    xori    v0, v0, 1
    lw      v1, R_GRAY(s3)
    bnezl   v1, @@crossed               ; no tool helps there
    li      v0, 0
@@crossed:
    sw      v0, R_CROSS(s3)
    li      s5, SEGMENTS
    li      s6, 0
@@show:
    lw      v0, R_KIND(s3)
    beqz    v0, @@return
    nop
    ; Above the place, or above the hunter if that is not on the screen
    jal     RingProject
    move    a0, s3
    bnez    v0, @@placed
    nop
    lw      v0, UNIT_SPOT(s2)
    sw      v0, R_PLACE(s3)
    lw      v0, UNIT_SPOT+8(s2)
    sw      v0, R_PLACE+8(s3)
    jal     RingProject
    move    a0, s3
    beqz    v0, @@return
    nop
@@placed:
    move    s4, v1                      ; y, and x in the upper half
    ; The frame of the game's clock, its face darkened, and its edge that fills
    sw      zero, 0(sp)                 ; CLOCK_SPRITE
    sra     a1, s4, 16
    addiu   a1, a1, -RING_W/2
    seh     a2, s4
    addiu   a2, a2, -RING_H/2
    li      a3, RING_W
    li      t0, RING_H
    li      t1, RING_TINT_R
    li      t2, RING_TINT_G
    li      t3, RING_TINT_B
    jal     DrawSpriteTint
    move    a0, s0
    move    a0, s4
    li      a1, 0
    li      a2, RING_OUT
    li      a3, SEGMENTS
    li      t0, RING_BACK
    jal     DrawRing
    move    t1, t0
    beqz    s6, @@icon                  ; nothing is going on
    move    a0, s4
    li      a1, RING_IN
    li      a2, RING_OUT
    move    a3, s5
    li      t1, RING_TRACK
    jal     DrawRing
    move    t0, s6
@@icon:
    lw      a3, R_KIND(s3)
    li      v0, KIND_BED
    bne     a3, v0, @@picture
    sw      s4, 0x18(sp)
    addiu   a0, sp, 0x18
    li      a1, 1
    li      a2, RING_ICON/2
    li      a3, ZzzWays
    jal     DrawShape
    li      t0, ZZZ_QUADS
    b       @@return
    nop
@@picture:
    sra     a1, s4, 16
    addiu   a1, a1, -RING_ICON/2
    seh     a2, s4
    addiu   a2, a2, -RING_ICON/2
    lw      t4, R_GRAY(s3)
    jal     DrawKind
    move    a0, s0
    lw      a1, R_CROSS(s3)
    beqz    a1, @@return
    sw      s4, 0x18(sp)
    addiu   a0, sp, 0x18
    jal     DrawCrosses
    li      a2, RING_ICON/2
@@return:
    lw      s6, 0x28(sp)
    lw      s5, 0x2C(sp)
    lw      s4, 0x30(sp)
    lw      s3, 0x34(sp)
    lw      s2, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; (a0 = Ring): v0 = 1 if its place is on the screen, v1 = x << 16 | y
RingProject:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a2, ProjectIn
    lw      v0, R_PLACE(a0)
    sw      v0, 0(a2)
    lwc1    f0, R_PLACE+4(a0)
    li      v0, RING_ABOVE
    mtc1    v0, f1
    add.s   f0, f0, f1
    lw      v0, R_FARM(a0)
    beqz    v0, @@high
    lui     v0, RING_OVER_NAME >> 16
    mtc1    v0, f1
    add.s   f0, f0, f1
@@high:
    swc1    f0, 4(a2)
    lw      v0, R_PLACE+8(a0)
    sw      v0, 8(a2)
    lui     v0, 0x3F80
    sw      v0, 12(a2)
    lui     v0, hi(CAMERA_PTR)
    lw      a0, lo(CAMERA_PTR)(v0)
    beqz    a0, @@none
    nop
    jal     Project
    addiu   a1, a2, 0x10
    li      t0, ProjectOut
    lwc1    f0, 8(t0)
    trunc.w.s f0, f0
    mfc1    v0, f0
    blez    v0, @@none
    srl     v0, v0, 16
    bnez    v0, @@none
    lwc1    f0, 0(t0)
    trunc.w.s f0, f0
    mfc1    t1, f0
    lwc1    f0, 4(t0)
    trunc.w.s f0, f0
    mfc1    t2, f0
    addiu   v0, t1, -RING_W/2
    sltiu   v0, v0, 480 - RING_W
    beqz    v0, @@none
    addiu   v0, t2, -RING_H/2
    sltiu   v0, v0, 272 - RING_H
    beqz    v0, @@none
    sll     v1, t1, 16
    or      v1, v1, t2
    b       @@return
    li      v0, 1
@@none:
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = hunter): v0 = the kind of what can be done here, or 0; where it is in Ring
RingFind:
    li      v0, Ring
    lw      v0, R_FARM(v0)
    bnez    v0, FarmFind
    nop
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      a0, 0x28(sp)
    li      v0, Ring
    sw      zero, R_GRAY(v0)
    lwc1    f4, UNIT_SPOT(a0)
    lwc1    f5, UNIT_SPOT+4(a0)
    lwc1    f6, UNIT_SPOT+8(a0)
    li      v0, 0x42C80000              ; float 100: the heights in which the game looks
    mtc1    v0, f7
    li      v0, 0x43480000              ; float 200
    mtc1    v0, f8
    lbu     t1, UNIT_AREA(a0)
    lui     v0, hi(QUEST_PTR_)
    lw      t2, lo(QUEST_PTR_)(v0)
    beqz    t2, @@room
    nop
    lw      v0, QUEST_PLACES(t2)
    beqz    v0, @@carcasses
    sll     v1, t1, 2
    addu    v0, v0, v1
    lw      t0, 0(v0)
    beqz    t0, @@carcasses
    lw      v0, QUEST_BASE(t2)
    addu    t0, t0, v0
@@place:
    lw      v0, 0(t0)
    li      v1, 0xBF800000              ; float -1 ends the list
    beq     v0, v1, @@carcasses
    nop
    jal     RingNear
    nop
    beqz    v0, @@next_place
    lhu     v0, PLACE_USES(t0)
    sltiu   v0, v0, 1                   ; nothing left. The game looks at the first place only
    li      v1, Ring
    sw      v0, R_GRAY(v1)
    lhu     v1, PLACE_KIND(t0)
    sltiu   v0, v1, 5
    beqz    v0, @@room
    nop
    li      v0, PlaceKindsHere
    addu    v0, v0, v1
    lbu     a3, 0(v0)
    jal     PlaceIcon
    nop
    b       @@found
    move    v0, a3
@@next_place:
    b       @@place
    addiu   t0, t0, PLACE_SIZE
@@carcasses:
    lui     v0, hi(CARCASSES)
    lw      t0, lo(CARCASSES)(v0)
    beqz    t0, @@room
    addiu   t0, t0, 4
    li      t3, 20
@@carcass:
    lhu     v0, 0x10(t0)
    li      v1, 0xFFFF
    beq     v0, v1, @@next_carcass
    lbu     v0, CARCASS_AREA(t0)
    bne     v0, t1, @@next_carcass
    nop
    jal     RingNear
    nop
    bnez    v0, @@found
    li      v0, KIND_CARCASS
@@next_carcass:
    addiu   t3, t3, -1
    bnez    t3, @@carcass
    addiu   t0, t0, 28
@@room:
    lui     v0, hi(CARCASSES)           ; the same object knows the room
    lw      v0, lo(CARCASSES)(v0)
    beqz    v0, @@none
    nop
    lw      v0, 0(v0)
    beqz    v0, @@none
    lw      a0, 0x28(sp)
    addiu   a1, sp, 0x10
    addiu   a2, sp, 0x20
    jal     FindRoomPlace
    addiu   a3, sp, 0x24
    li      t0, RoomKinds
@@room_kind:
    lbu     v1, 0(t0)
    beqz    v1, @@none
    nop
    bnel    v1, v0, @@room_kind
    addiu   t0, t0, 2
    lbu     v0, 1(t0)
    b       @@found
    addiu   t0, sp, 0x10
@@found:
    li      v1, Ring
    lw      t1, 0(t0)
    sw      t1, R_PLACE(v1)
    lw      t1, 8(t0)
    sw      t1, R_PLACE+8(v1)
    lw      a0, 0x28(sp)                ; as high as the hunter: places in a wall can be anywhere
    lw      t1, UNIT_SPOT+4(a0)
    b       @@return
    sw      t1, R_PLACE+4(v1)
@@none:
    li      v0, 0
@@return:
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; The same at the farm, from what the game keeps ready in the save: only if something is left
FarmFind:
    lw      t0, UNIT_TOWN_SPOT(a0)
    beqz    t0, @@none
    nop
    lhu     t1, 2(t0)
    addiu   t1, t1, -FARM_SPOT_FIRST
    sltiu   v0, t1, 6
    beqz    v0, @@none
    sll     t1, t1, 2
    li      t2, FarmFinds
    addu    t2, t2, t1
    lbu     t3, FF_COUNT(t2)
    lbu     t4, FF_STEP(t2)
    lhu     v0, 0x16(t0)                ; which of its kind
    mult    v0, t4
    mflo    t4
    lbu     t5, FF_FIRST(t2)
    sll     t5, t5, 1
    addu    t5, t5, t4
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    addu    t5, t5, v0
    move    t7, v0
    lbu     t6, 0(t2)
    li      v1, KIND_FISH
    bne     t6, v1, @@item
    nop
    lbu     v0, SAVE_CASTS(t7)          ; a u8, and not an item
    bnez    v0, @@left
    nop
    b       @@none
    nop
@@item:
    lhu     v0, SAVE_HARVEST(t5)
    bnez    v0, @@ready
    addiu   t3, t3, -1
    bnez    t3, @@item
    addiu   t5, t5, 2
    ; Nothing. A field of one's own that is empty can be planted
    li      v1, KIND_SEEDS
    bne     t6, v1, @@none
    lhu     t3, 0x16(t0)
    lbu     v1, SAVE_FARM(t7)
    slt     v0, v1, t3
    bnez    v0, @@none
    li      v1, CROPS_SIZE
    mult    t3, v1
    mflo    v1
    addu    v1, v1, t7
    lhu     v0, SAVE_CROPS(v1)
    beqz    v0, @@left
    nop
@@none:
    jr      ra
    li      v0, 0
@@ready:
    li      v1, KIND_SEEDS
    beql    t6, v1, @@left              ; what grew there
    addiu   t6, v0, KIND_ITEM
@@left:
    li      v1, Ring
    lw      v0, UNIT_SPOT(a0)
    sw      v0, R_PLACE(v1)
    lw      v0, UNIT_SPOT+4(a0)
    sw      v0, R_PLACE+4(v1)
    lw      v0, UNIT_SPOT+8(a0)
    sw      v0, R_PLACE+8(v1)
    jr      ra
    move    v0, t6

; (t0 = place, a3 = its kind): a3 = KIND_ITEM + the item of whose icon it gives most, the likeliest of those. Mining and bugs stay as they are.
; Each table is added up once. Changes only v0, v1 and t3 to t9
PlaceIcon:
    li      v0, KIND_GATHER
    bne     a3, v0, @@return
    lhu     t3, PLACE_TABLE(t0)
    sltiu   v0, t3, TABLES
    beqz    v0, @@return
    sll     t4, t3, 1
    li      t9, PlaceItems
    addu    t9, t9, t4
    lhu     v0, 0(t9)
    bnez    v0, @@known
    sll     t4, t3, 2
    li      v0, DropTables
    addu    t4, t4, v0
    lw      t4, 0(t4)                   ; u16 chance, item; ends with 0xFFFF
    srl     v0, t4, 25
    li      v1, 0x08000000 >> 25
    bne     v0, v1, @@return            ; the tables are not loaded
    nop
    li      t8, 0                       ; the best yet: chance of its icon << 16 | its own
    li      v0, 1                       ; the herb, if there is nothing at all
    sh      v0, 0(t9)
    move    t5, t4
@@item:
    lhu     v0, 0(t5)
    li      v1, 0xFFFF
    beq     v0, v1, @@added_up
    lhu     v1, 2(t5)
    beqz    v1, @@next_item
    sltiu   v0, v1, 0xFFF               ; 0xFFFF is nothing
    beqz    v0, @@next_item
    move    t6, t4
    sll     v0, v1, 2
    addu    v0, v0, v1
    sll     v0, v0, 2
    lui     v1, hi(ITEM_RECORDS + ITEM_ICON)
    addu    v1, v1, v0
    lbu     t7, lo(ITEM_RECORDS + ITEM_ICON)(v1)
    li      t3, 0
@@like_it:
    lhu     v0, 0(t6)
    li      v1, 0xFFFF
    beq     v0, v1, @@compare
    lhu     v1, 2(t6)
    beqz    v1, @@other
    sltiu   v0, v1, 0xFFF
    beqz    v0, @@other
    sll     v0, v1, 2
    addu    v0, v0, v1
    sll     v0, v0, 2
    lui     v1, hi(ITEM_RECORDS + ITEM_ICON)
    addu    v1, v1, v0
    lbu     v0, lo(ITEM_RECORDS + ITEM_ICON)(v1)
    bne     v0, t7, @@other
    lhu     v0, 0(t6)
    addu    t3, t3, v0
@@other:
    b       @@like_it
    addiu   t6, t6, 4
@@compare:
    sll     t3, t3, 16
    lhu     v0, 0(t5)
    or      t3, t3, v0
    sltu    v0, t8, t3
    beqz    v0, @@next_item
    lhu     v0, 2(t5)
    move    t8, t3
    sh      v0, 0(t9)
@@next_item:
    b       @@item
    addiu   t5, t5, 4
@@added_up:
    lhu     v0, 0(t9)
@@known:
    addiu   a3, v0, KIND_ITEM
@@return:
    jr      ra
    nop

; (a0 = hunter, a3 = kind): v0 = 1 if the pouch has what it takes, or nothing is needed
HasTool:
    li      t0, KindTools
@@kind:
    lbu     v0, 0(t0)
    beqz    v0, @@yes
    lbu     t1, 1(t0)
    addu    t2, t0, t1
    addiu   t2, t2, 2                   ; behind its tools
    bnel    v0, a3, @@kind
    move    t0, t2
    addiu   t0, t0, 2
@@tool:
    lbu     t3, 0(t0)
    move    t4, a0
    li      t5, 20
@@place:
    lhu     v0, HUNTER_ITEMS(t4)
    beq     v0, t3, @@yes
    addiu   t5, t5, -1
    bnez    t5, @@place
    addiu   t4, t4, 4
    addiu   t0, t0, 1
    bne     t0, t2, @@tool
    nop
    jr      ra
    li      v0, 0
@@yes:
    jr      ra
    li      v0, 1

; (t0 = float x, y, z, how near; f4 to f6 = hunter, f7 = 100, f8 = 200): v0 = 1 as the game decides it
RingNear:
    lwc1    f1, 4(t0)
    sub.s   f0, f1, f8
    c.lt.s  f5, f0
    li      v0, 0
    bc1t    @@return
    add.s   f0, f1, f7
    c.lt.s  f5, f0
    lwc1    f1, 0(t0)
    bc1f    @@return
    sub.s   f1, f4, f1
    lwc1    f2, 8(t0)
    sub.s   f2, f6, f2
    lwc1    f3, 12(t0)
    mul.s   f1, f1, f1
    mul.s   f2, f2, f2
    add.s   f1, f1, f2
    mul.s   f3, f3, f3
    c.le.s  f1, f3
    nop
    bc1t    @@return
    li      v0, 1
    li      v0, 0
@@return:
    jr      ra
    nop

; (a0 = hud, a1 = x, a2 = y, a3 = kind, t4 = 1 for gray): its icon
DrawKind:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     KindItem
    nop
    lbu     t0, ITEM_ICON(v0)
    addiu   t0, t0, ICON_SPRITES
    sw      t0, 0(sp)
    lbu     v0, ITEM_TINT(v0)
    sll     v0, v0, 2
    li      v1, ICON_TINTS
    addu    v1, v1, v0
    lbu     t1, 0(v1)
    lbu     t2, 1(v1)
    lbu     t3, 2(v1)
    beqz    t4, @@tinted
    nop
    li      t1, GRAY_ICON
    move    t2, t1
    move    t3, t1
@@tinted:
    li      a3, RING_ICON
    jal     DrawSpriteTint
    li      t0, RING_ICON
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a3 = kind): v0 = the record of the item whose icon it has. Changes only v0 and v1
KindItem:
    sltiu   v0, a3, KIND_ITEM
    beqz    v0, @@record
    addiu   v0, a3, -KIND_ITEM
    sll     v0, a3, 1
    li      v1, KindItems
    addu    v1, v1, v0
    lhu     v0, 0(v1)
@@record:
    li      v1, ITEM_SIZE
    mult    v0, v1
    mflo    v0
    li      v1, ITEM_RECORDS
    jr      ra
    addu    v0, v0, v1

; (a0 = words): v0 = where they can be written, or 0 if the list is full
PacketStart:
    lui     v0, hi(GRAPHICS_PTR)
    lw      t0, lo(GRAPHICS_PTR)(v0)
    lw      v1, 4(t0)                   ; which of the two lists
    sll     v1, v1, 18
    addu    v1, v1, t0
    addiu   v1, v1, LIST_NEXT
    lui     v0, 8
    addu    v0, v0, t0
    lw      v0, LIST_NEXT(v0)
    subu    v1, v0, v1
    srl     v1, v1, 2
    addu    v1, v1, a0
    srl     v1, v1, 16
    bnezl   v1, @@return
    li      v0, 0
@@return:
    jr      ra
    nop

; (a1 = its first command, a2 = where it ends; two words for the jump come behind), s0 = hud
PacketEnd:
    lui     v0, hi(GRAPHICS_PTR)
    lw      a0, lo(GRAPHICS_PTR)(v0)
    sw      zero, 0(a2)
    sw      zero, 4(a2)
    addiu   a2, a2, 8
    lui     v0, 8
    addu    v0, v0, a0
    sw      a2, LIST_NEXT(v0)
    subu    a2, a2, a1
    srl     a2, a2, 2
    j       LinkPacket
    lbu     a3, HUD_LAYER(s0)

; (a0 = x << 16 | y, a1, a2 = inner and outer radius in quarters of a pixel, a3 = how many segments from the top on have the first colour, t0, t1 = colours).
; Each segment is a piece of its own, so that 60 FPS can move it. s0 = hud
DrawRing:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sra     v0, a0, 16
    mtc1    v0, f4
    cvt.s.w f4, f4
    seh     v0, a0
    mtc1    v0, f5
    cvt.s.w f5, f5
    mtc1    a1, f6
    cvt.s.w f6, f6
    mtc1    a2, f7
    cvt.s.w f7, f7
    lui     v0, 0x3E80                  ; 0.25
    mtc1    v0, f0
    mul.s   f6, f6, f0
    mul.s   f7, f7, f0
    move    t8, t0
    move    t9, t1
    jal     PacketStart
    li      a0, SEGMENTS*QUAD_WORDS + 6
    beqz    v0, @@return
    move    t2, v0                      ; corners
    addiu   a1, v0, SEGMENTS*64
    li      v0, 0x1E000000              ; no texture
    sw      v0, 0(a1)
    li      v0, 0x50000001
    sw      v0, 4(a1)
    li      v0, 0x1280019C              ; colour in 32 bits, place in floats
    sw      v0, 8(a1)
    srl     v0, t2, 24
    sll     v0, v0, 16
    lui     v1, 0x1000
    or      v0, v0, v1
    sw      v0, 12(a1)
    addiu   a2, a1, 16
    li      t3, RingWays
    li      t4, 0
@@segment:
    sltu    v0, t4, a3
    move    t5, t9
    bnezl   v0, @@coloured
    move    t5, t8
@@coloured:
    ext     v0, t2, 0, 24
    lui     v1, 0x0100
    or      v0, v0, v1
    sw      v0, 0(a2)
    li      v0, 0x04040004              ; a strip with 4 corners
    sw      v0, 4(a2)
    addiu   a2, a2, 8
    li      t6, 2
@@side:
    lwc1    f0, 0(t3)
    lwc1    f1, 4(t3)
    mul.s   f2, f0, f6
    mul.s   f3, f1, f6
    add.s   f2, f2, f4
    add.s   f3, f3, f5
    sw      t5, 0(t2)
    swc1    f2, 4(t2)
    swc1    f3, 8(t2)
    sw      zero, 12(t2)
    mul.s   f2, f0, f7
    mul.s   f3, f1, f7
    add.s   f2, f2, f4
    add.s   f3, f3, f5
    sw      t5, 16(t2)
    swc1    f2, 20(t2)
    swc1    f3, 24(t2)
    sw      zero, 28(t2)
    addiu   t2, t2, 32
    addiu   t6, t6, -1
    bnez    t6, @@side
    addiu   t3, t3, 8
    addiu   t3, t3, -8                  ; the next one begins where this one ends
    addiu   t4, t4, 1
    li      v0, SEGMENTS
    bne     t4, v0, @@segment
    nop
    jal     PacketEnd
    nop
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = list of x << 16 | y, a1 = how many, a2 = half an icon): a small red X at each icon. s0 = hud
DrawCrosses:
    li      a3, CrossWays
    li      t0, CROSS_QUADS
; The same with any shape: a3 = for each piece a colour and 4 corners, t0 = how many pieces
DrawShape:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a0, 0x18(sp)
    beqz    a1, @@return
    sw      a1, 0x14(sp)
    sw      a3, 0x10(sp)
    mtc1    a2, f6
    cvt.s.w f6, f6
    sll     v0, t0, 3
    addu    v0, v0, t0
    sll     v0, v0, 2                   ; 36 bytes each
    addu    t8, a3, v0                  ; the end of the shape
    mult    a1, t0
    mflo    t9
    li      v0, QUAD_WORDS
    mult    t9, v0
    mflo    a0
    jal     PacketStart
    addiu   a0, a0, 6
    beqz    v0, @@return
    move    t2, v0                      ; corners
    lw      a3, 0x14(sp)
    lw      t4, 0x18(sp)
    sll     v1, t9, 6
    addu    a1, v0, v1
    li      v0, 0x1E000000              ; as in DrawRing
    sw      v0, 0(a1)
    li      v0, 0x50000001
    sw      v0, 4(a1)
    li      v0, 0x1280019C
    sw      v0, 8(a1)
    srl     v0, t2, 24
    sll     v0, v0, 16
    lui     v1, 0x1000
    or      v0, v0, v1
    sw      v0, 12(a1)
    addiu   a2, a1, 16
@@cross:
    lh      v0, 2(t4)
    mtc1    v0, f4
    cvt.s.w f4, f4
    lh      v0, 0(t4)
    mtc1    v0, f5
    cvt.s.w f5, f5
    lw      t3, 0x10(sp)
@@bar:
    ext     v0, t2, 0, 24
    lui     v1, 0x0100
    or      v0, v0, v1
    sw      v0, 0(a2)
    li      v0, 0x04040004              ; a strip with 4 corners
    sw      v0, 4(a2)
    addiu   a2, a2, 8
    lw      t5, 0(t3)
    addiu   t3, t3, 4
    li      t6, 4
@@corner:
    lwc1    f0, 0(t3)
    lwc1    f1, 4(t3)
    mul.s   f0, f0, f6
    mul.s   f1, f1, f6
    add.s   f0, f0, f4
    add.s   f1, f1, f5
    sw      t5, 0(t2)
    swc1    f0, 4(t2)
    swc1    f1, 8(t2)
    sw      zero, 12(t2)
    addiu   t2, t2, 16
    addiu   t6, t6, -1
    bnez    t6, @@corner
    addiu   t3, t3, 8
    bne     t3, t8, @@bar
    nop
    addiu   a3, a3, -1
    bnez    a3, @@cross
    addiu   t4, t4, 4
    jal     PacketEnd
    nop
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; ---- The map

; (a0 = hud, a1 = x, a2 = y, a3 = pixels of an icon, f12 = size, f13, f14 = the left and upper end of the part that is shown,
; f15 = how much is shown): all of them in one piece
MapSpots:
    addiu   sp, sp, -0x60
    sw      ra, 0x4C(sp)
    sw      s0, 0x48(sp)
    sw      s1, 0x44(sp)
    sw      s2, 0x40(sp)
    sw      s3, 0x3C(sp)
    sw      s4, 0x38(sp)
    sw      s5, 0x34(sp)
    sw      s6, 0x30(sp)
    move    s0, a0
    move    s1, a1
    move    s2, a2
    swc1    f12, 0x28(sp)
    swc1    f13, 0x50(sp)
    swc1    f14, 0x54(sp)
    swc1    f15, 0x58(sp)
    sw      a3, 0x18(sp)
    lui     v0, hi(QUEST_PTR_)
    lw      s3, lo(QUEST_PTR_)(v0)
    beqz    s3, @@return
    nop
    lw      v0, QUEST_PLACES(s3)
    beqz    v0, @@return
    lw      a1, HUD_HUNTER(s0)
    beqz    a1, @@return
    sw      a1, 0x24(sp)
    jal     HasMap
    move    a0, s0
    andi    v0, v0, 0xFF
    sw      v0, 0x20(sp)
    li      v1, SPRITES + 12*ICON_SPRITES
    lhu     a1, 8(v1)
    lhu     a2, 10(v1)
    jal     SetTexture
    move    a0, s0
    jal     PacketStart
    li      a0, MAP_MOST*8 + 16
    beqz    v0, @@return
    move    s4, v0                      ; the next corner
    sw      v0, 0x1C(sp)
    ; From the world to the map
    lwc1    f12, 0x28(sp)
    lwc1    f13, 0x50(sp)
    lwc1    f14, 0x54(sp)
    lwc1    f15, 0x58(sp)
    li      v0, MAP_PIXELS
    mtc1    v0, f0
    lwc1    f8, HUD_MAP_SCALE(s0)
    mul.s   f8, f8, f0
    lwc1    f9, HUD_MAP_SCALE+4(s0)
    mul.s   f9, f9, f0
    lw      a1, 0x24(sp)
    lwc1    f10, UNIT_ON_MAP(a1)
    mul.s   f10, f10, f8
    lwc1    f11, UNIT_ON_MAP+8(a1)
    mul.s   f11, f11, f9
    li      v0, QUEST_FILE
    lw      v0, FILE_PLACE(v0)
    sll     v0, v0, 3
    li      v1, MapRooms
    addu    v1, v1, v0
    lw      s5, 0(v1)                   ; areas
    lw      s6, 4(v1)
@@area:
    blez    s5, @@done
    lbu     t1, 0(s6)                   ; its room
    sll     v0, t1, 5
    li      v1, MAP_ORIGINS
    addu    v0, v0, v1
    lwc1    f6, 0(v0)
    lwc1    f7, 4(v0)
    lw      v0, QUEST_PLACES(s3)
    sll     v1, t1, 2
    addu    v0, v0, v1
    lw      t0, 0(v0)
    beqz    t0, @@fish
    lw      v0, QUEST_BASE(s3)
    addu    t0, t0, v0
@@place:
    lw      v0, 0(t0)
    li      v1, 0xBF800000
    beq     v0, v1, @@fish
    lhu     v1, PLACE_KIND(t0)
    sltiu   v0, v1, 5
    beqz    v0, @@next_place
    nop
    li      v0, PlaceKindsHere
    addu    v0, v0, v1
    lbu     a3, 0(v0)
    jal     PlaceIcon
    nop
    lhu     t9, PLACE_USES(t0)          ; used up: gray
    lwc1    f0, 0(t0)
    jal     @@add
    lwc1    f1, 8(t0)
@@next_place:
    b       @@place
    addiu   t0, t0, PLACE_SIZE
@@fish:
    li      t2, FishPlaces
@@fish_place:
    lw      v0, 0(t2)
    beqz    v0, @@next_area
    nop
    bne     v0, t1, @@next_fish
    lwc1    f0, 4(t2)
    lwc1    f1, 8(t2)
    li      t9, 1
    jal     @@add
    li      a3, KIND_FISH
@@next_fish:
    b       @@fish_place
    addiu   t2, t2, 12
@@next_area:
    addiu   s5, s5, -1
    b       @@area
    addiu   s6, s6, 1
@@done:
    lw      t0, 0x1C(sp)
    subu    t1, s4, t0
    beqz    t1, @@return                ; nothing was written, so nothing is used up
    srl     t1, t1, 4                   ; corners
    move    a1, s4
    li      v0, 0x1E000001
    sw      v0, 0(a1)
    li      v0, 0xC9000100              ; texture and colour are multiplied, with transparency
    sw      v0, 4(a1)
    li      v0, 0x50000001
    sw      v0, 8(a1)
    li      v0, 0x1280011E
    sw      v0, 12(a1)
    srl     v0, t0, 24
    sll     v0, v0, 16
    lui     v1, 0x1000
    or      v0, v0, v1
    sw      v0, 16(a1)
    ext     v0, t0, 0, 24
    lui     v1, 0x0100
    or      v0, v0, v1
    sw      v0, 20(a1)
    lui     v0, 0x0406
    or      v0, v0, t1
    sw      v0, 24(a1)
    jal     PacketEnd
    addiu   a2, a1, 28
@@return:
    lw      s6, 0x30(sp)
    lw      s5, 0x34(sp)
    lw      s4, 0x38(sp)
    lw      s3, 0x3C(sp)
    lw      s2, 0x40(sp)
    lw      s1, 0x44(sp)
    lw      s0, 0x48(sp)
    lw      ra, 0x4C(sp)
    jr      ra
    addiu   sp, sp, 0x60

; (f0 = x, f1 = z in the room, a3 = kind, t9 = 0 for gray): two corners. Keeps t0 to t2
@@add:
    lw      v0, 0x1C(sp)
    subu    v0, s4, v0
    sltiu   v0, v0, MAP_MOST*32
    beqz    v0, @@added
    add.s   f0, f0, f6
    mul.s   f0, f0, f8
    add.s   f1, f1, f7
    mul.s   f1, f1, f9
    lw      v0, 0x20(sp)
    li      v1, 1
    beq     v0, v1, @@seen
    li      v0, MAP_NEAR
    mtc1    v0, f3
    cvt.s.w f3, f3
    sub.s   f2, f0, f10
    abs.s   f2, f2
    c.lt.s  f2, f3
    sub.s   f2, f1, f11
    bc1f    @@added
    abs.s   f2, f2
    c.lt.s  f2, f3
    nop
    bc1f    @@added
    nop
@@seen:
    sub.s   f0, f0, f13
    sub.s   f1, f1, f14
    mtc1    zero, f3
    c.lt.s  f0, f3
    nop
    bc1t    @@added
    nop
    c.lt.s  f1, f3
    nop
    bc1t    @@added
    nop
    c.lt.s  f15, f0
    nop
    bc1t    @@added
    nop
    c.lt.s  f15, f1
    nop
    bc1t    @@added
    nop
    mul.s   f0, f0, f12
    mul.s   f1, f1, f12
    trunc.w.s f0, f0
    trunc.w.s f1, f1
    mfc1    t3, f0
    mfc1    t4, f1
    addu    t3, t3, s1
    lw      t8, 0x18(sp)
    srl     v0, t8, 1
    subu    t3, t3, v0
    addu    t4, t4, s2
    subu    t4, t4, v0
    move    t7, ra
    jal     KindItem
    nop
    move    ra, t7
    lbu     t5, ITEM_ICON(v0)
    lbu     v0, ITEM_TINT(v0)
    sll     v0, v0, 2
    li      v1, ICON_TINTS
    addu    v1, v1, v0
    lw      t6, 0(v1)
    bnez    t9, @@tinted
    lui     v0, 0xFF00
    li      t6, GRAY_ICON * 0x10101
    lui     v0, 0xA000                  ; and one can see through it
@@tinted:
    or      t6, t6, v0
    addiu   t5, t5, ICON_SPRITES
    li      v1, 12
    mult    t5, v1
    mflo    t5
    li      v1, SPRITES
    addu    t5, t5, v1
    lhu     v0, 0(t5)
    sh      v0, 0(s4)
    lhu     v1, 4(t5)
    addu    v0, v0, v1
    sh      v0, 16(s4)
    lhu     v0, 2(t5)
    sh      v0, 2(s4)
    lhu     v1, 6(t5)
    addu    v0, v0, v1
    sh      v0, 18(s4)
    sw      t6, 4(s4)
    sw      t6, 20(s4)
    sh      t3, 8(s4)
    sh      t4, 10(s4)
    sw      zero, 12(s4)
    addu    t3, t3, t8
    addu    t4, t4, t8
    sh      t3, 24(s4)
    sh      t4, 26(s4)
    sw      zero, 28(s4)
    addiu   s4, s4, 32
@@added:
    jr      ra
    nop

.align 4
PlaceItems:     .fill 2*TABLES          ; by table, 0 = not added up yet
Ring:           .fill 44
RingActions:                            ; action, kind, clock. They start some frames before the movement itself
    .byte 0x47, KIND_GATHER
    .halfword 136
    .byte 0x4A, KIND_CARCASS
    .halfword 128
    .byte 0x51, KIND_MINE
    .halfword 120
    .byte 0x52, KIND_BUGS
    .halfword 120
    .byte 0x5C, 9
    .halfword 120
    .byte 0x5D, KIND_GATHER             ; kneels first
    .halfword 182
    .byte 0x60, KIND_CARCASS
    .halfword 182
    .word 0
FarmActions:                            ; action + 1, kind, clock
    .byte 1, KIND_MINE
    .halfword 120
    .byte 2, KIND_BUGS
    .halfword 120
    .byte 3, 13
    .halfword 136
    .byte 4, 14
    .halfword 136
    .byte 9, 15                         ; the basket comes at the end
    .halfword 270
    .word 0
FarmFinds:                              ; kind, first and how many u16 from SAVE_HARVEST on, bytes to the next place
    .byte KIND_MINE, 0, 4, 8
    .byte KIND_BUGS, 12, 4, 8
    .byte 13, 24, 18, 0
    .byte 14, 42, 5, 0
    .byte KIND_FISH, 89, 1, 0
    .byte 15, 49, 12, 28
KindItems:                              ; herb, pickaxe, bugnet, fish, the question mark of rust stones, map, egg, first-aid, egg, ballista, cannon, barrel bomb, mushroom, honey, seed
    .halfword 0, 131, 114, 118, 178, 505, 552, 562, 553, 562, 558, 559, 69, 143, 130, 151
KindTools:                              ; kind, how many, the items of which one is enough
    .byte KIND_MINE, 4, 0x71, 0x72, 0x73, 0xBD
    .byte KIND_BUGS, 4, 0x75, 0x76, 0x77, 0xBE
    .byte KIND_SEEDS, 10, 71, 131, 132, 135, 150, 151, 152, 155, 157, 158
    .byte 0
PlaceKindsHere: .byte KIND_GATHER, KIND_GATHER, KIND_GATHER, KIND_MINE, KIND_BUGS
RoomKinds:                              ; the room's own places: fishing, supplies, delivery, bed, nest, ballista, cannon, lance
    .byte 0x14, KIND_FISH, 0x15, 6, 0x1D, 7, 0x1B, 8, 0x16, 9, 0x1C, 10, 0x1E, 11, 0x1F, 12, 0, 0
.align 4
FishPlaces:                             ; room, x, z: from the rooms' own lists, which are only in memory while one is there
    .word 1
    .float 9210, 8390
    .word 3
    .float 11510, 9740
    .word 21
    .float 9800, 12023
    .word 21
    .float 10353, 11749
    .word 22
    .float 9220, 8610
    .word 23
    .float 8830, 9050
    .word 42
    .float 7860, 5870
    .word 48
    .float 9300, 9600
    .word 52
    .float 8585, 9810
    .word 54
    .float 10930, 10740
    .word 59
    .float 3700, 7150
    .word 61
    .float 2070, 8400
    .word 67
    .float 11680, 8700
    .word 74
    .float 5320, 5100
    .word 75
    .float 12050, 9750
    .word 0
CrossWays:                              ; at the icon's lower right. Colour and 4 corners of each bar: the dark ones first
    .word 0xFF101418
    .float -0.11, 0.34, 0.39, -0.16, 1.21, 1.66, 1.71, 1.16
    .word 0xFF101418
    .float 1.71, 0.34, 1.21, -0.16, 0.39, 1.66, -0.11, 1.16
    .word 0xFF2A2AE0
    .float 0.13, 0.32, 0.37, 0.08, 1.23, 1.42, 1.47, 1.18
    .word 0xFF2A2AE0
    .float 1.47, 0.32, 1.23, 0.08, 0.37, 1.42, 0.13, 1.18
ZzzWays:                                ; the same for three Z
    .word 0xFFF4E4C8
    .float -0.86, 0.35, -0.86, 0.53, -0.38, 0.35, -0.38, 0.53
    .word 0xFFF4E4C8
    .float -0.52, 0.44, -0.91, 0.92, -0.33, 0.44, -0.72, 0.92
    .word 0xFFF4E4C8
    .float -0.86, 0.83, -0.86, 1.01, -0.38, 0.83, -0.38, 1.01
    .word 0xFFF4E4C8
    .float -0.48, -0.36, -0.48, -0.16, 0.24, -0.36, 0.24, -0.16
    .word 0xFFF4E4C8
    .float 0.09, -0.26, -0.53, 0.46, 0.29, -0.26, -0.33, 0.46
    .word 0xFFF4E4C8
    .float -0.48, 0.36, -0.48, 0.56, 0.24, 0.36, 0.24, 0.56
    .word 0xFFF4E4C8
    .float 0.10, -1.18, 0.10, -0.94, 1.06, -1.18, 1.06, -0.94
    .word 0xFFF4E4C8
    .float 0.88, -1.06, 0.04, -0.10, 1.12, -1.06, 0.28, -0.10
    .word 0xFFF4E4C8
    .float 0.10, -0.22, 0.10, 0.02, 1.06, -0.22, 1.06, 0.02
RingWays:                               ; sine and cosine, from the top on and round to the right
    .float 0.000000, -1.000000
    .float 0.195090, -0.980785
    .float 0.382683, -0.923880
    .float 0.555570, -0.831470
    .float 0.707107, -0.707107
    .float 0.831470, -0.555570
    .float 0.923880, -0.382683
    .float 0.980785, -0.195090
    .float 1.000000, -0.000000
    .float 0.980785, 0.195090
    .float 0.923880, 0.382683
    .float 0.831470, 0.555570
    .float 0.707107, 0.707107
    .float 0.555570, 0.831470
    .float 0.382683, 0.923880
    .float 0.195090, 0.980785
    .float 0.000000, 1.000000
    .float -0.195090, 0.980785
    .float -0.382683, 0.923880
    .float -0.555570, 0.831470
    .float -0.707107, 0.707107
    .float -0.831470, 0.555570
    .float -0.923880, 0.382683
    .float -0.980785, 0.195090
    .float -1.000000, 0.000000
    .float -0.980785, -0.195090
    .float -0.923880, -0.382683
    .float -0.831470, -0.555570
    .float -0.707107, -0.707107
    .float -0.555570, -0.831470
    .float -0.382683, -0.923880
    .float -0.195090, -0.980785
    .float -0.000000, -1.000000
