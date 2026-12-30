; The drop list: what the shown quest gives, and what its monsters drop, with the chances. Triangle opens
; it at the quest counter and in the START menu of quests. L and R change between the quest's rewards,
; its large and its small monsters, the gathering places of its map, and what its large monsters are weak
; to (weakness.asm). On the left are the reasons to get something, on the right the items.
;
; The rewards are in the quest's file. The counter only has the texts of its quests, so the file is
; read from the ISO there. The monsters' tables are in game_sub.ovl, which is in memory in towns too.

; From DropsOpen
D_OPEN          equ 0               ; 0 no, else where
D_FILE          equ 4               ; the quest's file
D_TAB           equ 8
D_ROW           equ 12              ; the game writes its first byte
D_COUNT         equ 16              ; groups
D_LEVEL         equ 20
D_SEEN          equ 24              ; a bit per monster
D_COLUMN        equ 32              ; the kind of damage in the Weakness tab
D_STATUS        equ 36              ; 1 if it shows poison, paralysis and sleep instead
AT_COUNTER      equ 1
IN_QUEST        equ 2
DROP_TABS       equ 5
TAB_GATHERING   equ 3
TAB_WEAKNESS    equ 4

; One entry of DropGroups
DROP_GROUPS     equ 48              ; a quest has that many different gathering places at most
G_TABLE         equ 0
G_FORMAT        equ 4               ; its name, with two values
G_A             equ 8
G_B             equ 12
G_KIND          equ 16              ; u8
G_MANY          equ 17              ; u8
G_USES          equ 18              ; u8, of a gathering place
G_AREA          equ 19              ; u8
G_SIZE          equ 20
FILE_ID         equ 0x5A           ; of a quest's file
GIFT_SIZE       equ 10
KIND_QUEST      equ 0               ; tables of chance, item, how many
KIND_ONE        equ 1
KIND_CARVE      equ 2               ; from here of chance, item
KIND_PLACES     equ 3
KIND_FALLEN     equ 4
KIND_POINT      equ 5               ; + the kind of a gathering place

PLACED_SIZE     equ 20
RULE_SIZE       equ 12
RULE_POINTS     equ 0xFFFF
TAILS_1         equ 0x04424802      ; the monsters with a tail to carve: 1, 11, 14, 17, 22, 26,
TAILS_2         equ 0x00029F20      ; 37, 40 to 44, 47, 49

; At the counter, in place of the call that handles the quest's page: (a0 = page): v0 = 2 to stay
QuestPageHook:
    li      v0, SettingValues
    lbu     v0, OPT_DROPS(v0)
    bnez    v0, @@ours
    nop
    j       QuestPageInput
    nop
@@ours:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    move    s0, a0
    lb      v0, PAGE_STEP(s0)
    li      v1, 1
    bne     v0, v1, @@game          ; it is just opening, or asking something
    nop
    li      v0, PageShown
    sw      v1, 0(v0)
    lui     v0, hi(SAVE_PTR)
    jal     GetButtons
    lw      a0, lo(SAVE_PTR)(v0)
    move    s1, v0
    li      v0, DropsOpen
    lw      v0, D_OPEN(v0)
    bnez    v0, @@open
    andi    v0, s1, BUTTON_TRIANGLE
    beqz    v0, @@game
    nop
    jal     LoadQuest
    lhu     a0, PAGE_QUEST(s0)
    jal     OpenDrops
    li      a1, AT_COUNTER
    b       @@return
    li      v0, 2
@@open:
    move    a1, s1
    lui     v0, hi(HUD_PTR)
    jal     DropsInput
    lw      a0, lo(HUD_PTR)(v0)
    b       @@return
    li      v0, 2
@@game:
    jal     QuestPageInput
    move    a0, s0
@@return:
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; In place of the call that draws the counter's pages: (a0 = page)
QuestPageDraw:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     DrawQuestPage
    nop
    li      v1, PageShown
    lw      v0, 0(v1)
    sw      zero, 0(v1)
    li      t0, DropsOpen
    bnez    v0, @@shown
    lw      v1, D_OPEN(t0)
    li      v0, AT_COUNTER          ; the page was left some other way
    bne     v1, v0, @@return
    nop
    sw      zero, D_OPEN(t0)
    b       @@return
    nop
@@shown:
    lui     v0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(v0)
    beqz    v1, @@hint
    nop
    jal     DrawDrops
    nop
    b       @@return
    nop
@@hint:
    li      a1, DROPS_HINT_X
    jal     DrawDropsHint
    li      a2, DROPS_HINT_Y
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In place of the call that handles the START menu in quests: (a0 = hud, a1 = buttons)
QuestMenuHook:
    li      v0, SettingValues
    lbu     v0, OPT_DROPS(v0)
    beqz    v0, @@game
    nop
    li      v0, DropsOpen
    lw      v0, D_OPEN(v0)
    bnez    v0, DropsInput
    andi    v0, a1, BUTTON_TRIANGLE
    beqz    v0, @@game
    lbu     v0, HUD_MENU_DEPTH(a0)
    bnez    v0, @@game
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    beqz    v0, @@game
    nop
    li      v1, QUEST_FILE
    lw      v0, QUEST_FILE_PTR(v0)
    bne     v0, v1, @@game
    nop
    j       OpenDrops
    li      a1, IN_QUEST
@@game:
    j       QuestMenuInput
    nop

; Once a frame in quests. s0 = hud
DropsInQuest:
    li      t0, DropsOpen
    lbu     v0, HUD_MENU(s0)
    li      v1, 1
    beq     v0, v1, @@menu
    lw      v1, D_OPEN(t0)
    li      v0, IN_QUEST
    bne     v1, v0, @@none
    nop
    sw      zero, D_OPEN(t0)
@@none:
    jr      ra
    nop
@@menu:
    li      v0, SettingValues
    lbu     v0, OPT_DROPS(v0)
    beqz    v0, @@none
    move    a0, s0
    bnez    v1, @@open
    lbu     v0, HUD_MENU_DEPTH(s0)
    bnez    v0, @@none
    nop
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     WishHint
    nop
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
    move    a0, s0
    li      a1, DROPS_HINT_QUEST_X
    j       DrawDropsHint
    li      a2, DROPS_HINT_QUEST_Y
@@open:
    li      v1, OptionsShown        ; hides the mod's own displays
    li      v0, 2
    j       DrawDrops
    sw      v0, 0(v1)

; (v0 = the quest's file or 0, a1 = where)
OpenDrops:
    beqz    v0, @@failed
    nop
    li      v1, DropsOpen
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      v0, D_FILE(v1)
    sw      a1, D_OPEN(v1)
    jal     BuildDrops
    sw      zero, D_TAB(v1)
    jal     MenuSound
    li      a2, SOUND_OK
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
@@failed:
    j       MenuSound
    li      a2, SOUND_NO

; (a0 = hud, a1 = buttons)
DropsInput:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s0, 0x08(sp)
    li      s0, DropsOpen
    andi    v0, a1, BUTTON_CIRCLE | BUTTON_START
    bnez    v0, @@close
    andi    v0, a1, BUTTON_R
    bnez    v0, @@tab
    li      v1, 1
    andi    v0, a1, BUTTON_L
    bnez    v0, @@tab
    li      v1, DROP_TABS - 1
    lw      a3, D_COUNT(s0)
    beqz    a3, @@return
    andi    v0, a1, BUTTON_SQUARE
    bnez    v0, @@status
    andi    v0, a1, BUTTON_SIDES
    bnez    v0, @@sides
    move    a2, a1
    jal     MoveRow
    addiu   a1, s0, D_ROW
    b       @@return
    nop
@@status:
    lw      v0, D_TAB(s0)
    li      v1, TAB_WEAKNESS
    bne     v0, v1, @@page
    lw      v0, D_STATUS(s0)
    xori    v0, v0, 1
    b       @@changed
    sw      v0, D_STATUS(s0)
@@page:                             ; to the first row of the next page, or of the first one
    sltiu   v0, a3, DROP_ROWS + 1
    bnez    v0, @@return
    lw      v0, D_ROW(s0)
    li      v1, DROP_ROWS
    divu    v0, v1
    mflo    v0
    addiu   v0, v0, 1
    mult    v0, v1
    mflo    v0
    slt     v1, v0, a3
    bnez    v1, @@changed
    sw      v0, D_ROW(s0)
    b       @@changed
    sw      zero, D_ROW(s0)
@@sides:
    lw      v0, D_TAB(s0)
    li      v1, TAB_WEAKNESS
    beq     v0, v1, @@column
    li      v1, TAB_GATHERING
    bne     v0, v1, @@return
    nop
    jal     NextArea
    nop
@@changed:
    jal     MenuSound
    li      a2, SOUND_TAB
    b       @@return
    nop
@@column:
    lw      v0, D_COLUMN(s0)
    andi    v1, a1, BUTTON_LEFT
    beqz    v1, @@add_column
    li      v1, 1
    li      v1, 6
@@add_column:
    addu    v0, v0, v1
    sltiu   v1, v0, 7
    bnez    v1, @@changed
    sw      v0, D_COLUMN(s0)
    addiu   v0, v0, -7
    b       @@changed
    sw      v0, D_COLUMN(s0)
@@tab:
    lw      v0, D_TAB(s0)
    addu    v0, v0, v1
    sltiu   v1, v0, DROP_TABS
    bnez    v1, @@set
    nop
    addiu   v0, v0, -DROP_TABS
@@set:
    jal     BuildDrops
    sw      v0, D_TAB(s0)
    jal     MenuSound
    li      a2, SOUND_TAB
    b       @@return
    nop
@@close:
    sw      zero, D_OPEN(s0)
    jal     MenuSound
    li      a2, SOUND_BACK
@@return:
    lw      s0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Lists the groups of the current tab. In the function: s0 = DropsOpen, s1 = the quest's file.
BuildDrops:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    li      s0, DropsOpen
    lw      s1, D_FILE(s0)
    lbu     v0, FILE_LEVEL(s1)
    sw      v0, D_LEVEL(s0)
    sw      zero, D_ROW(s0)
    sw      zero, D_COUNT(s0)
    sw      zero, D_SEEN(s0)
    sw      zero, D_SEEN+4(s0)
    lw      v0, D_TAB(s0)
    beqz    v0, @@rewards
    li      v1, 1
    beq     v0, v1, @@large
    li      v1, TAB_GATHERING
    beq     v0, v1, @@gathering
    li      v1, TAB_WEAKNESS
    beq     v0, v1, @@weakness
    nop

    lw      s2, FILE_SMALL(s1)      ; a list of areas
    addu    s2, s2, s1
    lw      s2, 0(s2)
    beqz    s2, @@return
    addu    s2, s2, s1
@@area:
    lw      v0, 4(s2)
    bnez    v0, @@return
    lw      a0, 12(s2)
    sltiu   v0, a0, 0x40
    bnez    v0, @@return
    sltiu   v0, a0, QUEST_MOST
    beqz    v0, @@return
    nop
    jal     AddMonsters
    addu    a0, a0, s1
    b       @@area
    addiu   s2, s2, 16

@@gathering:
    jal     AddPlaces
    nop
    b       @@return
    nop

@@weakness:
    jal     ReadWeakness
    nop
    beqz    v0, @@return
    nop
@@large:
    lw      v0, FILE_LARGE(s1)
    beqz    v0, @@return
    addu    v0, v0, s1
    lw      a0, 12(v0)
    beqz    a0, @@return
    nop
    jal     AddMonsters
    addu    a0, a0, s1
    b       @@return
    nop

@@rewards:
    lw      s2, FILE_REWARDS(s1)
    addu    s2, s2, s1
@@reward:
    lhu     a0, 0(s2)
    li      v0, 0xFFFF
    beq     a0, v0, @@gift
    lw      t5, 4(s2)
    jal     AddReward
    addu    t5, t5, s1
    b       @@reward
    addiu   s2, s2, 8
@@gift:                             ; not in the quest's file: the chief gives it afterwards
    lhu     a0, FILE_ID(s1)
    li      t5, ChiefGifts
@@next_gift:
    lhu     v0, 0(t5)
    beqz    v0, @@return
    nop
    bne     v0, a0, @@next_gift
    addiu   t5, t5, GIFT_SIZE
    addiu   t5, t5, 2 - GIFT_SIZE
    li      a1, RChief
    jal     AddGroup
    li      t7, KIND_ONE
@@return:
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; s1 = the quest's file: the gathering places of its map by area and kind, equal ones in one group. The file
; has the places of all maps, by room. In the function: t0 = area, t9 = kind, t3 = place.
AddPlaces:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, 0
@@area:
    lw      v0, FILE_PLACE(s1)
    sll     v0, v0, 3
    li      v1, MapRooms
    addu    v1, v1, v0
    lw      v0, 0(v1)               ; how many
    slt     v0, t0, v0
    beqz    v0, @@return
    li      t9, 0
@@kind:
    lw      v0, 4(v1)
    addu    v0, v0, t0
    lbu     v0, 0(v0)               ; its room
    sll     v0, v0, 2
    lw      t3, FILE_PLACES(s1)
    addu    t3, t3, s1
    addu    t3, t3, v0
    lw      t3, 0(t3)
    beqz    t3, @@next_area
    addu    t3, t3, s1
@@place:
    lw      v0, 0(t3)
    li      v1, 0xBF800000          ; float -1 ends the list
    beq     v0, v1, @@next_kind
    lhu     v0, 20(t3)
    bne     v0, t9, @@next_place
    lhu     t5, 16(t3)              ; its table
    sll     t5, t5, 2
    li      v0, DropTables
    addu    t5, t5, v0
    lw      t5, 0(t5)
    lbu     t6, 18(t3)              ; how many times
    li      v0, DropsOpen
    lw      t1, D_COUNT(v0)
    li      t2, DropGroups
@@group:
    beqz    t1, @@new
    lw      v0, G_TABLE(t2)
    bne     v0, t5, @@next_group
    lbu     v0, G_USES(t2)
    bne     v0, t6, @@next_group
    lbu     v0, G_AREA(t2)
    bne     v0, t0, @@next_group
    lbu     v0, G_KIND(t2)
    addiu   v0, v0, -KIND_POINT
    bne     v0, t9, @@next_group
    lbu     v0, G_MANY(t2)
    addiu   v0, v0, 1
    b       @@next_place
    sb      v0, G_MANY(t2)
@@next_group:
    addiu   t1, t1, -1
    b       @@group
    addiu   t2, t2, G_SIZE
@@new:
    sll     v0, t9, 2
    li      v1, PlaceKinds
    addu    v1, v1, v0
    lw      a3, 0(v1)
    li      a1, FormatArea
    bnez    t0, @@named
    move    a2, t0
    li      a1, FormatCamp
    move    a2, a3
@@named:
    jal     AddGroup
    addiu   t7, t9, KIND_POINT | 1 << 8
    beqz    t8, @@next_place        ; no room
    nop
    sb      t6, G_USES(t8)
    sb      t0, G_AREA(t8)
@@next_place:
    b       @@place
    addiu   t3, t3, 24
@@next_kind:
    addiu   t9, t9, 1
    sltiu   v0, t9, 5
    beqz    v0, @@next_area
    lw      v0, FILE_PLACE(s1)
    sll     v0, v0, 3
    li      v1, MapRooms
    b       @@kind
    addu    v1, v1, v0
@@next_area:
    b       @@area
    addiu   t0, t0, 1
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a1 = buttons), s0 = DropsOpen: to the first place of the next or last area
NextArea:
    move    t7, ra
    lw      t0, D_ROW(s0)
    move    t5, t0
    lw      t1, D_COUNT(s0)
    jal     GetDropGroup
    move    a0, t0
    lbu     t2, G_AREA(v0)          ; the area to leave
    li      t3, 1
    andi    v0, a1, BUTTON_LEFT
    beqz    v0, @@step
    move    t4, t1                  ; steps left
    li      t3, -1
@@step:
    addiu   t4, t4, -1
    beqzl   t4, @@done              ; there is only one: stay
    move    t0, t5
    addu    t0, t0, t3
    bgez    t0, @@not_first
    slt     v0, t0, t1
    addiu   t0, t1, -1
    li      v0, 1
@@not_first:
    bnez    v0, @@look
    nop
    li      t0, 0
@@look:
    jal     GetDropGroup
    move    a0, t0
    lbu     v0, G_AREA(v0)
    beq     v0, t2, @@step
    nop
    bgtz    t3, @@done
    move    t2, v0
@@back:
    beqz    t0, @@done              ; from its last place to its first
    nop
    jal     GetDropGroup
    addiu   a0, t0, -1
    lbu     v0, G_AREA(v0)
    beql    v0, t2, @@back
    addiu   t0, t0, -1
@@done:
    jr      t7
    sw      t0, D_ROW(s0)

; (a0 = when the quest gives it, t5 = table)
AddReward:
    li      t0, RewardRules
@@rule:
    lhu     v0, 0(t0)
    lhu     v1, 2(t0)
    sltu    v0, a0, v0
    bnez    v0, @@next
    sltu    v1, v1, a0
    beqz    v1, @@found
    nop
@@next:
    b       @@rule                  ; the last one fits all
    addiu   t0, t0, RULE_SIZE
@@found:
    lhu     v0, 4(t0)
    li      v1, RULE_POINTS
    bne     v0, v1, @@value
    subu    a2, a0, v0
    lhu     v0, 0(t0)
    subu    v0, a0, v0
    sll     v0, v0, 1
    li      v1, RewardPoints
    addu    v1, v1, v0
    lhu     a2, 0(v1)
@@value:
    li      v0, 0x8000
    beq     a0, v0, @@kind
    li      t7, KIND_QUEST
    li      t7, KIND_ONE
@@kind:
    b       AddGroup
    lw      a1, 8(t0)

; (a0 = records of a quest's monsters, each with its ID first)
AddMonsters:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    move    s2, a0
@@next:
    lhu     a0, 0(s2)
    addiu   v0, a0, -1
    sltiu   v0, v0, DROP_LAST_ID
    beqz    v0, @@return            ; the end
    nop
    jal     AddMonster
    addiu   s2, s2, SPAWN_SIZE
    b       @@next
    nop
@@return:
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = ID): each only once
AddMonster:
    li      t0, DropsOpen
    srl     v0, a0, 5
    sll     t2, v0, 2
    addu    t1, t0, t2
    lw      v1, D_SEEN(t1)
    li      v0, 1
    sllv    t3, v0, a0              ; the lowest 5 bits count
    and     v0, v1, t3
    bnez    v0, @@none
    or      v1, v1, t3
    sw      v1, D_SEEN(t1)
    lw      t6, D_LEVEL(t0)
    sll     v0, a0, 2
    li      v1, DropNames
    addu    v1, v1, v0
    lw      a2, 0(v1)
    lw      v0, D_TAB(t0)
    li      v1, TAB_WEAKNESS
    beq     v0, v1, AddWeakness
    sll     v0, a0, 2
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      t4, PlacedCarves        ; those with places of their own to carve
@@placed:
    lw      v1, 0(t4)
    beqz    v1, @@table
    nop
    bne     v1, a0, @@placed
    addiu   t4, t4, PLACED_SIZE
    sltiu   v1, t6, 4
    beqz    v1, @@return
    sll     v1, t6, 1
    addu    t4, t4, v1
    lhu     t5, 4 - PLACED_SIZE(t4)
    li      a1, FormatText
    jal     AddDropTable
    li      t7, KIND_PLACES | 3 << 8
    lhu     t5, 12 - PLACED_SIZE(t4)
    beqz    t5, @@return
    nop
    li      a1, FormatShell
    jal     AddDropTable
    li      t7, KIND_FALLEN
    b       @@return
    nop

@@table:
    li      v1, TailMasks
    addu    v1, v1, t2
    lw      v1, 0(v1)
    and     t3, t3, v1              ; has a tail
    sll     v1, t6, 2
    li      t4, MonsterCarves
    addu    t4, t4, v1
    lw      t4, 0(t4)               ; by level,
    addu    t4, t4, v0
    lw      t4, 0(t4)               ; and by monster
    beqz    t4, @@return
    nop
    lhu     t5, 0(t4)
    lbu     t7, 2(t4)
    sll     t7, t7, 8
    li      a1, FormatText
    jal     AddDropTable
    ori     t7, t7, KIND_CARVE
    beqz    t3, @@return
    nop
    lhu     t5, 12(t4)
    lbu     t7, 14(t4)
    sll     t7, t7, 8
    li      a1, FormatTail
    jal     AddDropTable
    ori     t7, t7, KIND_CARVE
@@return:
    lw      ra, 0x1C(sp)
    addiu   sp, sp, 0x20
@@none:
    jr      ra
    nop

; (t5 = number of a drop table, the rest as AddGroup)
AddDropTable:
    sll     t5, t5, 2
    li      v0, DropTables
    addu    t5, t5, v0
    lw      t5, 0(t5)
; (t5 = table, a1 = name, a2 and a3 = the values in it, t7 = kind, and how many << 8): t8 = the new
; group, or 0. Changes v0 and v1.
AddGroup:
    li      v1, DropsOpen
    lw      v0, D_COUNT(v1)
    sltiu   t8, v0, DROP_GROUPS
    beqz    t8, @@full
    addiu   t8, v0, 1
    sw      t8, D_COUNT(v1)
    sll     t8, v0, 2
    addu    t8, t8, v0
    sll     t8, t8, 2
    li      v0, DropGroups
    addu    t8, t8, v0
    sw      t5, G_TABLE(t8)
    sw      a1, G_FORMAT(t8)
    sw      a2, G_A(t8)
    sw      a3, G_B(t8)
    sh      t7, G_KIND(t8)
@@full:
    jr      ra
    nop

; (a0 = hud, a1 = x, a2 = y): the button that opens the list
DrawDropsHint:
    li      a3, TextDropsHint
; the same, a3 = text
DrawHint:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    move    s0, a0
    sw      a1, 0x04(sp)
    sw      a2, 0x08(sp)
    sw      a3, 0x00(sp)
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x10(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x0C(sp)
    li      a3, DROPS_HINT_W
    li      t0, DROPS_HINT_H
    jal     DrawCardBox
    li      t1, 0xFF
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    lw      a3, 0x00(sp)
    lw      a1, 0x04(sp)
    addiu   a1, a1, (DROPS_HINT_W - 14 + 4*7) / 2
    move    v1, a3
@@centre:                           ; half of 7 pixels per letter to the left
    lbu     v0, 0(v1)
    beqz    v0, @@centred
    addiu   v1, v1, 2
    lbu     v0, -1(v1)
    bnez    v0, @@centre
    addiu   a1, a1, -7
@@centred:
    lw      a2, 0x08(sp)
    addiu   a2, a2, 5
    jal     DrawColoured
    li      t4, C_WHITE
    lw      v0, 0x10(sp)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 0x0C(sp)
    sb      v0, FONT_LINE(s1)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = hud). In the function: s0 = hud, s1 = font, s2 = DropsOpen, s3 = line, s4 = group or entry,
; s5 = y, s6 = sum of the table's chances, s7 = size of its entries.
DrawDrops:
    addiu   sp, sp, -0x90
    sw      ra, 0x8C(sp)
    sw      s0, 0x88(sp)
    sw      s1, 0x84(sp)
    sw      s2, 0x80(sp)
    sw      s3, 0x7C(sp)
    sw      s4, 0x78(sp)
    sw      s5, 0x74(sp)
    sw      s6, 0x70(sp)
    sw      s7, 0x6C(sp)
    move    s0, a0
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x68(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x64(sp)
    lbu     v0, HUD_LAYER(s0)
    sw      v0, 0x60(sp)
    li      v0, LAYER_HUD + DROPS_LAYER
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER
    sb      v0, FONT_LAYER(s1)
    li      s2, DropsOpen
    jal     LoadColours
    nop

    ; The windows let the game shine through, which makes small text hard to read
    li      s4, DropBacks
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

    ; Tabs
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
    li      s4, DropTabs
@@tab:
    lw      v0, D_TAB(s2)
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
    sltiu   v0, s3, DROP_TABS
    bnez    v0, @@tab
    addiu   s4, s4, 8

    ; The groups: the page that has the chosen one
    lw      v0, D_COUNT(s2)
    lw      v1, D_ROW(s2)
    li      t0, DROP_ROWS
    divu    v1, t0
    mflo    s3
    mult    s3, t0
    mflo    s3
    li      a1, DropListWindow
    li      a2, 0
    subu    a3, v1, s3
    bnez    v0, @@chosen
    nop
    li      a3, -1
@@chosen:
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    jal     GetDropGroup
    move    a0, s3
    move    s4, v0
    li      s5, DROPS_LIST_Y
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
@@group:
    lw      v0, D_COUNT(s2)
    slt     v0, s3, v0
    beqz    v0, @@groups_done
    li      v0, C_LIGHT
    lw      v1, D_ROW(s2)
    bne     v1, s3, @@group_colour
    nop
    li      v0, C_WHITE
@@group_colour:
    sb      v0, FONT_STYLE+2(s1)
    li      a1, DROPS_X + 14
    move    a2, s5
    lw      a3, G_FORMAT(s4)
    lw      t0, G_A(s4)
    lw      t1, G_B(s4)
    jal     DrawText
    move    a0, s1
    addiu   s3, s3, 1
    addiu   s4, s4, G_SIZE
    addiu   s5, s5, DROPS_LIST_STEP
    slti    v0, s5, DROPS_LIST_Y + DROP_ROWS*DROPS_LIST_STEP
    bnez    v0, @@group
    nop
@@groups_done:

    ; The items of the chosen one
    jal     GetDropGroup
    lw      a0, D_ROW(s2)
    move    s4, v0
    lw      v0, D_COUNT(s2)
    bnez    v0, @@any
    nop
    li      a1, TextNoDrops
    jal     Sprintf
    addiu   a0, sp, 0x20
    b       @@title
    nop
@@any:
    lw      a1, G_FORMAT(s4)
    lw      a2, G_A(s4)
    lw      a3, G_B(s4)
    jal     Sprintf
    addiu   a0, sp, 0x20
@@title:
    li      a1, DropItemsWindow
    addiu   a2, sp, 0x20
    li      a3, -1
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    lw      v0, D_COUNT(s2)
    beqz    v0, @@keys
    lw      v0, D_TAB(s2)
    li      v1, TAB_WEAKNESS
    bne     v0, v1, @@items
    nop
    jal     DrawWeakness
    nop
    b       @@keys
    nop
@@items:
    lbu     v0, G_KIND(s4)
    li      s7, 6
    sltiu   v1, v0, KIND_CARVE
    bnez    v1, @@size_set
    lbu     t0, G_MANY(s4)
    li      s7, 4
    sltiu   v1, v0, KIND_POINT
    bnez    v1, @@size_set
    lbu     t1, G_USES(s4)
    li      v0, KIND_POINT
    li      v1, PLACE_ENDLESS
    bne     t1, v1, @@size_set
    nop
    li      v0, KIND_POINT + 1
@@size_set:
    sll     v0, v0, 2
    li      v1, DropKinds
    addu    v1, v1, v0
    lw      a3, 0(v1)
    lbu     v0, G_KIND(s4)
    lw      v1, G_TABLE(s4)
    li      t2, ChiefGifts
    sltu    t3, v1, t2
    bnez    t3, @@not_gift
    nop
    li      t2, ChiefGiftsEnd
    sltu    t3, v1, t2
    beqz    t3, @@not_gift
    nop
    li      a3, TextKindGift
    b       @@heading
    nop
@@not_gift:
    li      t2, KIND_QUEST
    bne     v0, t2, @@heading
    nop
    lhu     a1, 2(v1)               ; the first item is certain, whatever its chance says
    li      a3, TextKindEmpty
    beqz    a1, @@heading
    nop
    lui     v0, hi(SAVE_PTR)
    jal     GetItemName
    lw      a0, lo(SAVE_PTR)(v0)
    move    t0, v0
    lw      v1, G_TABLE(s4)
    lhu     t1, 4(v1)
    li      a3, TextKindQuest
@@heading:
    li      v0, C_YELLOW
    sb      v0, FONT_STYLE+2(s1)
    li      a1, DROPS_ITEMS_X + 14
    li      a2, DROPS_Y + 28
    jal     DrawText
    move    a0, s1

    lbu     v0, G_KIND(s4)
    lw      s4, G_TABLE(s4)
    li      v1, KIND_QUEST
    bne     v0, v1, @@listed
    sw      s4, 0x5C(sp)
    lhu     v0, 2(s4)
    beqz    v0, @@keys              ; a treasure hunt: only the points pay
    nop
@@listed:
    move    v1, s4
    li      s6, 0
    li      t0, 0xFFFF
@@sum:
    lhu     v0, 0(v1)
    beq     v0, t0, @@summed
    addu    v1, v1, s7
    b       @@sum
    addu    s6, s6, v0
@@summed:
    beqz    s6, @@keys
    li      s5, DROPS_ITEM_Y
@@item:
    lhu     v0, 0(s4)
    li      v1, 0xFFFF
    beq     v0, v1, @@keys
    nop
    jal     DropWeight
    lw      a0, 0x5C(sp)
    beqz    v0, @@next_item         ; listed before
    li      v1, 100
    mult    v0, v1
    mflo    v0
    srl     v1, s6, 1
    addu    v0, v0, v1
    divu    v0, s6
    mflo    v0
    bnez    v0, @@chance_set
    nop
    li      v0, 1
@@chance_set:
    sw      v0, 0x58(sp)

    lhu     a1, 2(s4)
    li      t0, TextNothing
    beqz    a1, @@name
    li      v1, 0xFFFF
    beq     a1, v1, @@name
    nop
    lui     v0, hi(SAVE_PTR)
    jal     GetItemName
    lw      a0, lo(SAVE_PTR)(v0)
    move    t0, v0
    li      v0, C_WHITE
    b       @@draw_name
    nop
@@name:
    li      v0, C_GREY
@@draw_name:
    sb      v0, FONT_STYLE+2(s1)
    li      a1, DROPS_ITEMS_X + 14
    move    a2, s5
    li      a3, FormatText
    jal     DrawText
    move    a0, s1

    li      v0, 6
    bne     s7, v0, @@bar
    lhu     t0, 4(s4)
    sltiu   v0, t0, 2
    bnez    v0, @@bar
    li      a1, DROPS_ITEMS_X + 14 + DROPS_MANY_DX
    move    a2, s5
    li      a3, FormatDropMany
    jal     DrawText
    move    a0, s1

@@bar:
    li      a1, DROPS_ITEMS_X + 14 + DROPS_BAR_DX - 1
    addiu   a2, s5, 4
    li      a3, DROPS_BAR_W + 2
    li      t0, 6
    li      t1, 24
    li      t2, 20
    li      t3, 16
    jal     FillRect
    move    a0, s0
    lw      v0, 0x58(sp)
    li      t4, DropColours
    slti    v1, v0, DROP_COMMON
    beqz    v1, @@rated
    slti    v1, v0, DROP_FAIR
    addiu   t4, t4, 4
    beqz    v1, @@rated
    slti    v1, v0, DROP_UNCOMMON
    addiu   t4, t4, 4
    beqz    v1, @@rated
    nop
    addiu   t4, t4, 4
@@rated:
    sw      t4, 0x54(sp)
    li      v1, DROPS_BAR_W
    mult    v0, v1
    mflo    a3
    li      v1, 100
    divu    a3, v1
    mflo    a3
    bnez    a3, @@width_set
    nop
    li      a3, 1
@@width_set:
    li      a1, DROPS_ITEMS_X + 14 + DROPS_BAR_DX
    addiu   a2, s5, 5
    li      t0, 4
    lbu     t1, 0(t4)
    lbu     t2, 1(t4)
    lbu     t3, 2(t4)
    jal     FillRect
    move    a0, s0
    lw      t4, 0x54(sp)
    lbu     v0, 3(t4)
    sb      v0, FONT_STYLE+2(s1)
    li      a1, DROPS_ITEMS_X + 14 + DROPS_CHANCE_DX
    move    a2, s5
    li      a3, FormatChance
    lw      t0, 0x58(sp)
    jal     DrawText
    move    a0, s1
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    addiu   s5, s5, DROPS_ROW_STEP
    slti    v0, s5, DROPS_ITEM_Y + DROP_ROWS*DROPS_ROW_STEP
    beqz    v0, @@keys
    nop
@@next_item:
    b       @@item
    addu    s4, s4, s7

@@keys:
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
    lw      v0, D_TAB(s2)
    sll     v0, v0, 2
    li      v1, DropKeys
    addu    v1, v1, v0
    lw      a3, 0(v1)
    li      v1, TAB_WEAKNESS*4
    bne     v0, v1, @@keys_set
    lw      v0, D_STATUS(s2)
    beqz    v0, @@keys_set
    nop
    li      a3, TextStatusKeys
@@keys_set:
    jal     DrawColoured
    li      t4, C_WHITE
    lw      t1, D_COUNT(s2)
    beqz    t1, @@done
    lw      t0, D_ROW(s2)
    addiu   t0, t0, 1
    li      a1, DROPS_X + DROPS_TABS_W - 54
    li      a2, DROPS_KEYS_Y + 6
    li      a3, FormatDropRow
    jal     DrawText
    move    a0, s1
    lw      v0, D_COUNT(s2)
    sltiu   v1, v0, DROP_ROWS + 1
    bnez    v1, @@done
    li      v1, DROP_ROWS
    addiu   v0, v0, DROP_ROWS - 1
    divu    v0, v1
    mflo    t1
    lw      v0, D_ROW(s2)
    divu    v0, v1
    mflo    t0
    addiu   t0, t0, 1
    li      a1, DROPS_PAGE_X + 56
    li      a2, DROPS_KEYS_Y + 6
    li      a3, FormatPage
    jal     DrawText
    move    a0, s1
    li      a1, DROPS_PAGE_X
    li      a2, DROPS_KEYS_Y + 6
    li      a3, TextDropPage
    jal     DrawColoured
    li      t4, C_WHITE
@@done:
    lw      v0, 0x60(sp)
    sb      v0, HUD_LAYER(s0)
    lw      v0, 0x64(sp)
    sb      v0, FONT_LINE(s1)
    lw      v0, 0x68(sp)
    sw      v0, FONT_STYLE(s1)
    lw      s7, 0x6C(sp)
    lw      s6, 0x70(sp)
    lw      s5, 0x74(sp)
    lw      s4, 0x78(sp)
    lw      s3, 0x7C(sp)
    lw      s2, 0x80(sp)
    lw      s1, 0x84(sp)
    lw      s0, 0x88(sp)
    lw      ra, 0x8C(sp)
    jr      ra
    addiu   sp, sp, 0x90

; (a0 = number): v0 = its entry in DropGroups
GetDropGroup:
    sll     v0, a0, 2
    addu    v0, v0, a0
    sll     v0, v0, 2
    li      v1, DropGroups
    jr      ra
    addu    v0, v0, v1

; (a0 = table), s4 = an entry of it, s7 = size of an entry: v0 = the chances of its item, which can be in
; the table more than once, added up; 0 if it is there before s4
DropWeight:
    li      v0, 0
    lhu     t0, 2(s4)
    lhu     t1, 4(s4)
    sltiu   t2, s7, 6               ; without how many
    li      t4, 0xFFFF
@@next:
    lhu     t3, 0(a0)
    beq     t3, t4, @@return
    lhu     t5, 2(a0)
    bne     t5, t0, @@other
    lhu     t6, 4(a0)
    bnez    t2, @@same
    nop
    bne     t6, t1, @@other
    nop
@@same:
    sltu    t7, a0, s4
    bnez    t7, @@before
    nop
    addu    v0, v0, t3
@@other:
    b       @@next
    addu    a0, a0, s7
@@before:
    li      v0, 0
@@return:
    jr      ra
    nop

.align 4
DropsOpen:      .word 0             ; as laid out above
                .word 0, 0, 0, 0, 0, 0, 0, 0, 0
PageShown:      .word 0             ; the counter shows a quest in this frame
DropGroups:     .fill DROP_GROUPS*G_SIZE
TailMasks:      .word TAILS_1, TAILS_2
DropBacks:                          ; x, y, w, h
    .halfword DROPS_X + 4, DROPS_TABS_Y + 4, DROPS_TABS_W - 8, DROPS_TABS_H - 8
    .halfword DROPS_X + 4, DROPS_Y + 4, DROPS_LIST_W - 8, DROPS_H - 8
    .halfword DROPS_ITEMS_X + 4, DROPS_Y + 4, DROPS_ITEMS_W - 8, DROPS_H - 8
    .halfword DROPS_X + 4, DROPS_KEYS_Y + 4, DROPS_TABS_W - 8, 26 - 8
DropBacksEnd:
DropTabs:
    .word TabRewards
    .halfword 44, 42
    .word TabLarge
    .halfword 113, 66
    .word TabSmall
    .halfword 206, 66
    .word TabGathering
    .halfword 299, 54
    .word TabWeakness
    .halfword 380, 48
DropKeys:       .word TextDropsKeys, TextDropsKeys, TextDropsKeys, TextPlaceKeys, TextWeakKeys
PlaceKinds:     .word PGathering, PGathering, PGathering, PMining, PBugs
ChiefGifts:                         ; quest, then a table: chance, item, how many, end. Given once
    .halfword 10501, 100, 483, 1, 0xFFFF    ; Hunter Citation
    .halfword 10506, 100, 505, 1, 0xFFFF    ; Chief's Old Swrd
    .halfword 10507, 100, 484, 1, 0xFFFF    ; Heaven&EarthCrst
ChiefGiftsEnd:
    .halfword 0
.align 4
DropKinds:      .word TextKindQuest, TextKindOne, TextKindCarve, TextKindPlaces, TextKindFallen
                .word TextKindPoint, TextKindEndless
DropColours:                        ; the bar, and the text's: common, fair, uncommon, rare
    .byte 200, 200, 190, C_WHITE
    .byte 96, 200, 96, C_GREEN
    .byte 240, 208, 64, C_YELLOW
    .byte 248, 136, 40, C_ORANGE

; The tables are in the game's code: ID; the body's by level, then those of what falls off
PlacedCarves:
    .word 7
    .halfword 447, 487, 559, 525, 610, 611, 612, 614
    .word 50
    .halfword 447, 559, 609, 525, 610, 612, 613, 614
    .word 2
    .halfword 442, 482, 554, 520, 0, 0, 0, 0
    .word ID_FATALIS_2
    .halfword 442, 482, 587, 520, 0, 0, 0, 0
    .word 0

.macro rule, first, last, base, name
    .halfword first, last, base, 0
    .word name
.endmacro
RewardRules:                        ; from and to which number, what to take from it, text
    rule    0x8000, 0x8000, 0, RQuest
    rule    0x01, 0x01, 0, RAny
    rule    0x02, 0x02, 0, RRathianHead
    rule    0x03, 0x03, 0, RRathianWings
    rule    0x04, 0x04, 0, RRathalosHead
    rule    0x05, 0x05, 0, RRathalosWings
    rule    0x06, 0x06, 0, RGravios
    rule    0x07, 0x07, 0, RBasarios
    rule    0x0B, 0x0B, 0, RHealth16
    rule    0x0C, 0x0C, 0, RHealth12
    rule    0x0D, 0x0D, 0, RHealth8
    rule    0x0E, 0x0F, 0, RHealth4
    rule    0x10, 0x10, 0, RLaoHead
    rule    0x11, 0x11, 0, RLaoHead2
    rule    0x12, 0x12, 0, RLaoBack
    rule    0x13, 0x13, 0, RLaoLeft
    rule    0x14, 0x14, 0, RLaoRight
    rule    0x15, 0x15, 0, RDelivered0
    rule    0x16, 0x16, 0, RDelivered15
    rule    0x17, 0x17, 0, RDelivered25
    rule    0x18, 0x18, 0, RDelivered40
    rule    0x19, 0x19, 0, RDelivered50
    rule    0x1A, 0x22, 0x19, RSlainExact
    rule    0x23, 0x23, 0x19, RSlain
    rule    0x24, 0x24, 0, RFatalisHead3
    rule    0x25, 0x25, 0, RFatalisHead2
    rule    0x26, 0x26, 0, RFatalisHead
    rule    0x27, 0x27, 0, RFatalisWing
    rule    0x28, 0x28, 0, RFatalisChest
    rule    0x29, 0x29, 0, RGarugaLeft
    rule    0x2A, 0x2A, 0, RGarugaRight
    rule    0x2B, 0x2B, 0, RGarugaHead
    rule    0x2C, 0x2C, 0, RGarugaHead2
    rule    0x2D, 0x2D, 0, RGarugaBack
    rule    0x2F, 0x92, 0x2F, RSlain
    rule    0x93, 0xF6, 0x93, RDelivered
    rule    0xF7, 0x10B, 0xF7, RSlain
    rule    0x10C, 0x119, RULE_POINTS, RPoints
    rule    0, 0xFFFF, 0, ROther
RewardPoints:   .halfword 2000, 5000, 10000, 13000, 15000, 20000, 23000
                .halfword 25000, 30000, 33000, 35000, 37000, 40000, 45000
.align 4
DropNames:                          ; by ID, up to DROP_LAST_ID
    .word NUnknown, NRathian, NFatalis, DKelbi, DMosswine, DBullfango, NKutKu, NLao, NCephadrome
    .word NUnknown, NUnknown, NRathalos, DAptonoth, DGenprey, NDiablos, NKhezu, DVelociprey, NGravios
    .word NUnknown, DVespoid, NGypceros, NPlesioth, NBasarios, NUnknown, DHornetaur, DApceros
    .word NMonoblos, NVelocidrome, NGendrome, NUnknown, DIoprey, NIodrome, NUnknown, NKirin
    .word DCephalos, DWhiteVelociprey, DCrimsonFatalis, DPinkRathian, DBlueKutKu, DPurpleGypceros
    .word NGaruga, DSilverRathalos, DGoldRathian, DBlackDiablos, DWhiteMonoblos, DRedKhezu
    .word DGreenPlesioth, DBlackGravios, NUnknown, DAzureRathalos, DAzureLao

; As OptionsWindow in settings.asm
DropListWindow:
    .halfword DROPS_X, DROPS_Y, DROPS_LIST_W, DROPS_H
    .byte 12, 14, C_WHITE, 3
    .halfword DROPS_X + 14, DROPS_LIST_Y, DROPS_LIST_STEP, 1
    .word 0, 0x8000C040
    .halfword DROPS_X + 8, DROPS_LIST_Y - 1, DROPS_LIST_W - 16, DROPS_LIST_STEP, 0, 0
DropItemsWindow:
    .halfword DROPS_ITEMS_X, DROPS_Y, DROPS_ITEMS_W, DROPS_H
    .byte 14, 14, C_WHITE, 3
    .halfword DROPS_ITEMS_X + 14, DROPS_ROW_Y, DROPS_ROW_STEP, 1
    .word 0, 0x8000C040
    .halfword DROPS_ITEMS_X + 8, DROPS_ROW_Y, DROPS_ITEMS_W - 16, DROPS_ROW_STEP, DROPS_ITEMS_X + 14, DROPS_Y + 9

; Quests' files on the disc, scripts/drops.py: ID, sector from the first one's
QuestSectors:   .incbin SECTORS_PATH
                .word 0
QuestsPath:     .asciiz QUESTS_PATH

TextDropsHint:  .asciiz "~B02 Drops"
TextDropPage:   .asciiz "~B03 Page"
FormatPage:     .asciiz "%d/%d"
TextDropsKeys:  .asciiz "~B04~B05 Tab   ~B00 Back"
TextPlaceKeys:  .asciiz "~B04~B05 Tab   ~B00 Back   Left, right: Area"
TextWeakKeys:   .asciiz "~B04~B05 Tab  ~B00 Back  ~B03 Status  Left, right: Damage"
TextStatusKeys: .asciiz "~B04~B05 Tab  ~B00 Back  ~B03 Damage"
FormatDropRow:  .asciiz "%2d/%2d"
FormatDropMany: .asciiz "x%d"
FormatChance:   .asciiz "%3d%%"
FormatTail:     .asciiz "%s tail"
FormatShell:    .asciiz "%s, fallen"
FormatArea:     .asciiz "Area %d: %s"
FormatCamp:     .asciiz "Camp: %s"
TabRewards:     .asciiz "Rewards"
TabLarge:       .asciiz "Large drops"
TabSmall:       .asciiz "Small drops"
TabGathering:   .asciiz "Gathering"
TabWeakness:    .asciiz "Weakness"
PGathering:     .asciiz "Gathering"
PMining:        .asciiz "Mining"
PBugs:          .asciiz "Bug catching"
TextNoDrops:    .asciiz "None in this quest"
TextNothing:    .asciiz "Nothing"
; 44 letters at most
TextKindQuest:  .asciiz "First: %s x%d, then 3 to 9 of:"
TextKindGift:   .asciiz "A gift, if you talk to the Village Chief."
TextKindEmpty:  .asciiz "Nothing. Each points row reached pays out."
TextKindOne:    .asciiz "One of these, besides the quest reward."
TextKindCarve:  .asciiz "Carves: %d, one item each."
TextKindPlaces: .asciiz "Carves: %d at each of 3 places."
TextKindFallen: .asciiz "From each piece that falls off."
TextKindPoint:  .asciiz "Places: %d.  Uses of each: %d."
TextKindEndless: .asciiz "Places: %d.  Uses of each: no limit."
; 24 letters at most
RQuest:         .asciiz "Quest completed"
RChief:         .asciiz "Talk to the Chief (once)"
RAny:           .asciiz "Any part broken"
RRathianHead:   .asciiz "Rathian head broken"
RRathianWings:  .asciiz "Rathian wings broken"
RRathalosHead:  .asciiz "Rathalos head broken"
RRathalosWings: .asciiz "Rathalos wings broken"
RGravios:       .asciiz "Gravios chest broken"
RBasarios:      .asciiz "Basarios chest broken"
RHealth16:      .asciiz "HP at 16000 or less"
RHealth12:      .asciiz "HP at 12000 or less"
RHealth8:       .asciiz "HP at 8000 or less"
RHealth4:       .asciiz "HP at 4000 or less"
RLaoHead:       .asciiz "Head broken"
RLaoHead2:      .asciiz "Head broken twice"
RLaoBack:       .asciiz "Back broken"
RLaoLeft:       .asciiz "Left shoulder broken"
RLaoRight:      .asciiz "Right shoulder broken"
RFatalisHead3:  .asciiz "Head broken 3 times"
.definelabel RFatalisHead2, RLaoHead2
.definelabel RFatalisHead, RLaoHead
RFatalisWing:   .asciiz "Wing broken"
RFatalisChest:  .asciiz "Chest broken"
RGarugaLeft:    .asciiz "Garuga left wing broken"
RGarugaRight:   .asciiz "Garuga right wing broken"
RGarugaHead:    .asciiz "Garuga head broken"
RGarugaHead2:   .asciiz "Garuga head broken twice"
RGarugaBack:    .asciiz "Garuga back broken"
RDelivered0:    .asciiz "0 to 14 delivered"
RDelivered15:   .asciiz "15 to 24 delivered"
RDelivered25:   .asciiz "25 to 39 delivered"
RDelivered40:   .asciiz "40 to 49 delivered"
RDelivered50:   .asciiz "50 or more delivered"
RSlainExact:    .asciiz "%d slain"
RSlain:         .asciiz "%d or more slain"
RDelivered:     .asciiz "%d or more delivered"
RPoints:        .asciiz "%d points or more"
ROther:         .asciiz "Something else"
DKelbi:         .asciiz "Kelbi"
DMosswine:      .asciiz "Mosswine"
DBullfango:     .asciiz "Bullfango"
DAptonoth:      .asciiz "Aptonoth"
DGenprey:       .asciiz "Genprey"
DVelociprey:    .asciiz "Velociprey"
DVespoid:       .asciiz "Vespoid"
DHornetaur:     .asciiz "Hornetaur"
DApceros:       .asciiz "Apceros"
DIoprey:        .asciiz "Ioprey"
DCephalos:      .asciiz "Cephalos"
DWhiteVelociprey: .asciiz "White Velociprey"
DCrimsonFatalis: .asciiz "Crimson Fatalis"
DPinkRathian:   .asciiz "Pink Rathian"
DBlueKutKu:     .asciiz "Blue Yian Kut-Ku"
DPurpleGypceros: .asciiz "Purple Gypceros"
DSilverRathalos: .asciiz "Silver Rathalos"
DGoldRathian:   .asciiz "Gold Rathian"
DBlackDiablos:  .asciiz "Black Diablos"
DWhiteMonoblos: .asciiz "White Monoblos"
DRedKhezu:      .asciiz "Red Khezu"
DGreenPlesioth: .asciiz "Green Plesioth"
DBlackGravios:  .asciiz "Black Gravios"
DAzureRathalos: .asciiz "Azure Rathalos"
DAzureLao:      .asciiz "Azure Lao-Shan"
.align 4
