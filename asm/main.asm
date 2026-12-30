; MHF1X, a mod for Monster Hunter Freedom (ULUS-10084).
; Assembled by scripts/build_patch.py, which passes ELF_PATH, OVL_PATH, LOBBY_PATH, TASK_PATH,
; MOD_VERSION, EVENTS (their number), EVENT_FIRST_ID, EVENT_SIZE, EVENT_PATH, ART_PATH and CHEST_* (chest.py),
; SECTORS_PATH, QUESTS_PATH and QUEST_READ (drops.py), WEAKNESS_PATH (weakness.py),
; SCREENS_FILE, SCREENS_PATH, MATERIALS_PATH and SKILLS_PATH (materials.py).
; How the game's side works is documented in SPEC.md, section 4.
.psp

.include "config.asm"
.include "game.asm"
.include "records.asm"

.open ELF_PATH, ELF_BASE

.org HOOK_HUD
    jal     HudHook                 ; the delay slot still sets a0 = hud

.org HOOK_QUEST_OPT_DRAW
    jal     DrawOptions
.org HOOK_QUEST_OPT_INPUT
    jal     QuestOptionsInput
.org HOOK_QUEST_MENU
    jal     ScreensMenuHook         ; the delay slot sets a0 = hud
.org HOOK_PIC_SHOW
    jal     SmoothShow
.org HOOK_PIC_CLEAR
    jal     SmoothClear             ; the delay slot is of no use
.org HOOK_PIC_START
    jal     SmoothStart             ; the delay slot sets a0 = object
.org HOOK_PIC_FINISH
    j       SmoothFinish            ; nothing but empty instructions here
.org HOOK_PIC_REFRESH
    j       SmoothRefresh
    nop
.org HOOK_SMITH_END
    j       SmithEnd                ; the delay slot restores s0
.org HOOK_PAD
    jal     PadSamples              ; the delay slot is of no use
.org HOOK_QUEST_ROW
    jal     QuestTextHook
.org HOOK_QUEST_HELP
    jal     QuestTextHook
.org HOOK_TOWN_OPT_DRAW_1
    jal     DrawOptions
.org HOOK_TOWN_OPT_DRAW_2
    jal     DrawOptions
.org HOOK_TOWN_OPT_INPUT
    j       TownOptionsInput
    nop
.org HOOK_TOWN_ROW
    jal     TownTextHook
.org HOOK_TOWN_HELP
    jal     TownTextHook
.org HOOK_RESULT_1
    jal     ResultHook
.org HOOK_RESULT_2
    jal     ResultHook
.org HOOK_RESULT_3
    jal     ResultHook
.org HOOK_RESULT_4
    jal     ResultHook
.org HOOK_BOX_TEXT
    jal     BoxTextHook
.org HOOK_HINT_1
    jal     SeatHint                ; the delay slot sets a1 = text id
.org HOOK_HINT_2
    jal     SeatHint
.org HOOK_CARD
    jal     CardHook                ; the delay slot sets s5 = save

.org HOOK_PAGES
    addiu   v0, v0, 3
.org HOOK_SLOTS
    addiu   v1, v0, 3
.org HOOK_LAST_PAGE
    addiu   a0, v0, 2
.org HOOK_SAVE_1
    jal     SaveBoxes
.org HOOK_SAVE_2
    jal     SaveBoxes
.org HOOK_LOAD_1
    jal     LoadBoxes
.org HOOK_LOAD_2
    jal     LoadBoxes
.org HOOK_CLEAR
    jal     ClearSave
.org HOOK_NEW
    j       NewBoxes
.org HOOK_SUPPLY
    jal     FastSupply
.org HOOK_CARVE
    jal     CarveTime               ; the delay slot sets a1 = text id
.org HOOK_CAMERA
    jal     CameraStart
    nop
.org HOOK_ANGLE_1
    lui     v0, hi(AngleNow)
    lw      v0, lo(AngleNow)(v0)
.org HOOK_ANGLE_2
    lui     v0, hi(AngleNow)
    lw      v0, lo(AngleNow)(v0)
.org HOOK_ANGLE_3
    lui     v0, hi(AngleNow)
    lw      v0, lo(AngleNow)(v0)
.org HOOK_ANGLE_4
    lui     v0, hi(AngleNow)
    lui     v0, hi(AngleNow + 4)
    lw      v0, lo(AngleNow + 4)(v0)
.org HOOK_ANGLE_4 + 0x14
    lw      v0, lo(AngleNow)(v0)
.org HOOK_ANGLE_5
    lui     v0, hi(AngleNow)
    lui     v0, hi(AngleNow + 4)
    lw      v0, lo(AngleNow + 4)(v0)
.org HOOK_ANGLE_5 + 0x14
    lw      v0, lo(AngleNow)(v0)
.org HOOK_MAP
    jal     MapSize
.org HOOK_ATTACK_1
    jal     AttackDetail            ; the delay slots finish a3 = format
.org HOOK_ATTACK_2
    jal     AttackDetail
.org HOOK_ATTACK_3
    jal     AttackStatus
.org STATUS_LAYOUT
    .halfword STATUS_RIGHT
.org HOOK_LINK
    j       LinkBonus
.org HOOK_HUD_1
    li      a0, HudObject
    nop
.org HOOK_HUD_2
    li      a0, HudObject
    jal     HudSetup
    nop
.include "boxes_boot.asm"

.org HOOK_RECEIVE
    j       ReceiveHook
    nop

.org HOOK_DRAW_SCENE
    jal     SpotsDraw               ; the delay slot sets a0

.org ADHOC_IMPORT + 8
    .halfword 5, 9
    .word   AdhocIds, AdhocCode
.org ADHOC_STUBS
    j       AdhocCode
    nop
    j       AdhocCode + 8
    nop
    j       AdhocCode + 16
    nop
    j       AdhocCode + 24
    nop
    j       AdhocCode + 32
    nop
    j       AdhocCode + 40
    nop
    j       AdhocCode + 48
    nop
    j       AdhocCode + 56
    nop

.org HOOK_LETTER
    j       LetterOf
    andi    v0, a1, 0xFFFF

.definelabel EventQuest, EVENT_AREA ; zero until one is read
.if EVENT_SIZE > QUEST_READ || QUEST_READ > EVENT_AREA_SIZE
    .error "no room for a quest"
.endif

; What the longest quest leaves of its room. The drop list reads any quest there, not only event quests
.org EVENT_AREA + QUEST_READ
.area EVENT_AREA_SIZE - QUEST_READ
.include "farm_menu.asm"
.endarea

.include "settings_texts.asm"

.org MOD_START
.area MOD_SIZE

ChestTexture:   .incbin ART_PATH
.definelabel ChestColours, ChestTexture + 128*128/2
.definelabel ChestVertices, ChestColours + 32
.definelabel ChestTriangles, ChestVertices + 12*CHEST_VERTICES
; The game does not import sceNetAdhocctlConnect. Its list of this library's functions is here
; with that one added, and the old places jump to the new ones.
.align 4
AdhocIds:       .word 0x08FFF7A0, 0x20B317A0, 0x34401D65, 0x6402490B
                .word 0x81AEE1BE, 0x9D689E13, 0xE162CB14, 0xE26F226E, 0x0AD043ED
AdhocCode:
                .word 0x03E00008, 0, 0x03E00008, 0, 0x03E00008, 0, 0x03E00008, 0, 0x03E00008, 0    ; jr ra; nop
                .word 0x03E00008, 0, 0x03E00008, 0, 0x03E00008, 0, 0x03E00008, 0
.definelabel AdhocConnect, AdhocCode + 8*8

.include "hud.asm"
.include "panel.asm"
.include "parts.asm"
.include "party.asm"
.include "sharpness.asm"
.include "result.asm"
.include "numbers.asm"
.include "settings.asm"
.include "kitchen.asm"
.include "cats.asm"
.include "sets.asm"
.include "boxes.asm"
.include "online.asm"
.include "hall.asm"
.include "farm.asm"
.include "play.asm"
.include "hunters.asm"
.include "players.asm"
.include "lobby.asm"
.include "fixes.asm"
.include "events.asm"
.include "drops.asm"
.include "weakness.asm"
.include "data.asm"
.include "monsters.asm"

.endarea

.include "smith.asm"
.include "smooth.asm"
.close

.open OVL_PATH, OVL_BASE

.org HOOK_HIT
    jal     HitHook                 ; the delay slot stores the damage first

.org HOOK_MEAL
    jal     MealHook

.org HOOK_ANSWER_1
    jal     AnswerLeft              ; the delay slot sets a1 = text id
.org HOOK_ANSWER_2
    jal     AnswerRight

.close

.open TASK_PATH, TASK_BASE

.org HOOK_GATHER
    jal     HoldGather              ; the delay slot sets a0 = hunter
.org HOOK_GARUGA
    jal     GarugaHook
    nop
    bnez    v0, GARUGA_CAME_BACK    ; the delay slot does no harm: a0 is set again there

; Triangle and circle wait two frames for each other, as both together are a move of their own.
; One let go on the last of these frames was dropped. Now it counts, like one let go before.
.org HOOK_PRESS
    beqz    v1, PRESS_REMEMBERED
    li      a2, 1

.close

.open LOBBY_PATH, LOBBY_BASE

.org HOOK_ATTACK_4
    jal     AttackCard              ; the delay slot finishes a3 = format
.org CARD_LAYOUT
    .halfword CARD_RIGHT
.org HOOK_TREASURE
    jal     TreasureHook            ; the delay slot sets a0
.org HOOK_SORT
    jal     SortStart
.include "boxes_lobby.asm"

.org HOOK_KITCHEN_CAT
    jal     KitchenCatHook
.org HOOK_LADY_CAT
    jal     LadyCatHook

.org HOOK_BOX_MENU
    jal     BoxMenuHook
.org HOOK_BOX_INPUT
    j       SetsInput
    nop
.org HOOK_BOX_DRAW
    j       SetsDraw
    nop
.org BOX_MENU_ROWS + 2*5
    .halfword TEXT_SETS

.org HOOK_SPOT
    jal     SpotHook                ; the delay slot sets a0 = player
.org SPOT_KINDS + 4*SPOT_SEAT
    .word   SeatSpot
.org MENU_STATES + 4*STATE_HALL_MEAL
    .word   HallMeal

.org HOOK_LOOK
    jal     LookHook                ; the delay slot sets a0 = save
.org HOOK_LOADED
    jal     LoadedHook              ; the delay slot sets a3

.org HOOK_HALL_OPTION
    jal     HallsStart
    nop
    nop
.org HOOK_HALLS_INPUT
    jal     HallsInput
    nop
.org HOOK_SHOW
    jal     ShowHunters
.org HOOK_HALL_ROW
    jal     HallRow                 ; the delay slot finishes a2 = y
.org HOOK_HALLS_WINDOW
    li      a1, HALLS_WINDOW_X
    li      a2, HALLS_WINDOW_Y
    li      a3, HALLS_WINDOW_W
    li      t0, HALLS_WINDOW_H
.org HALLS_LAYOUT
    .halfword HALLS_X - 28, HALLS_Y - 32, HALLS_X, HALLS_Y, 16, HALLS_X - 16

.org HOOK_MAKE_INPUT
    jal     MakeInput               ; a0 = menu
.org HOOK_UPGRADE_INPUT
    jal     UpgradeInput
.org HOOK_BUY_INPUT
    jal     BuyInput

.org HOOK_PAGE_INPUT
    jal     QuestPageHook           ; the delay slot sets a0 = page
.org HOOK_PAGE_DRAW
    jal     QuestPageDraw           ; so does this

.org HOOK_EVENT_ROWS_1
    jal     EventRows
.org HOOK_EVENT_ROWS_2
    jal     EventRows
.org HOOK_EVENT_DRAW
    j       DrawEventRow
    nop
.org HOOK_EVENT_LOAD
    li      v0, 1                   ; done: nothing to wait for
    nop
.org HOOK_EVENT_SLOT
    jal     EventSlot
.org EVENT_SLOTS
    slti    v0, s3, EVENTS
.org HOOK_EVENT_FIND
    j       EventFind
    nop

; Seven rows have to fit where there were six: they start 16 higher, 34 apart instead of 36.
.org STAR_LAYOUTS + 72
    .halfword 0x100, 0x18
    .word 0, 34
    .halfword 0x110, 0x10, 0xC8, 0x20
    .word 34
    .halfword 0x118, 0x11, 0, 0
    .word 34
    .halfword 0x118, 0x21, 0, 0
    .word 34
    .halfword 0x194, 0x21, 0, 0
    .word 34
    .halfword 0x118, 0x10 + 5*34 + 8

.close

; A file of its own on the disc, read to the room of the event quests when it is needed
.create SCREENS_FILE, EVENT_AREA
.area QUEST_READ
.include "screens.asm"
.definelabel ScreensEnd, .
.endarea
.close
