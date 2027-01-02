; MHF1X, a mod for Monster Hunter Freedom (ULUS-10084).
; Assembled by scripts/build_patch.py, which passes ELF_PATH, OVL_PATH, LOBBY_PATH, TASK_PATH,
; MOD_VERSION, EVENTS (their number), EVENT_FIRST_ID, EVENT_SIZE, EVENT_PATH, ART_PATH and CHEST_* (chest.py),
; SECTORS_PATH, QUESTS_PATH and QUEST_READ (drops.py), WEAKNESS_PATH (weakness.py),
; SCREENS_FILE, SCREENS_PATH, NET_FILE, NET_PATH, EXTRA_FILE, EXTRA_PATH, TEST_MEMORY, DEBUG_BUILD, MATERIALS_PATH and SKILLS_PATH (materials.py).
; How the game's side works is documented in docs/SPEC.md, section 4.
.psp

.include "config.asm"
.include "game.asm"
.include "records.asm"

.open ELF_PATH, ELF_BASE

.org PROGRAM_SIZE
    .word   EXTRA_START + EXTRA_SIZE - PROGRAM_START

.org HOOK_HUD
    jal     HudHook                 ; the delay slot still sets a0 = hud

.org HOOK_PARTY
    jal     PartyRows
.org HOOK_HALL_WINDOW
    jal     HallWindow
.org HOOK_HALL_ROW_1
    jal     NameRow
.org HOOK_HALL_ROW_2
    jal     NameRow
.org HOOK_REWARD_KEYS
    jal     RewardKeysGate          ; the delay slot sets a0
.org HOOK_REWARD_MOVE
    jal     RewardMoveGate          ; the delay slot sets a2
.org HOOK_REWARD_ROWS
    jal     RewardRowsGate          ; the delay slot sets t1
.org HOOK_REWARD_GRID
    jal     RewardGridGate          ; the delay slot sets a2
.org HOOK_REWARD_HELP
    jal     RewardHelpGate          ; the delay slot sets a0
.org HOOK_REWARD_TIME
    jal     RewardTimeGate          ; the delay slot sets a3
.org HOOK_GOLD_FRAME                     ; one frame for all boxes
    j       DrawCardBox
    nop
.org HOOK_HALL_LOG
    jal     HallLogGate             ; the delay slot sets a0
.org HOOK_BROKE_OFF
    jal     BrokeOffGate            ; the delay slot sets a2
.org HOOK_GONE
    jal     GoneGate
.org HOOK_ADHOC_INIT
    jal     PingOpen
.org HOOK_ADHOC_TERM
    jal     PingClose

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
.org HOOK_WINDOW_1
    jal     NetWindow               ; all the delay slots are empty
.org HOOK_WINDOW_2
    jal     NetWindow
.org HOOK_WINDOW_3
    jal     SaveWindow
.org HOOK_WINDOW_4
    jal     MessageWindow
.org HOOK_WINDOW_5
    jal     KeyboardWindow
.org HOOK_SMITH_END
    j       SmithEnd                ; the delay slot restores s0
.org HOOK_PICTURE
    jal     PictureGate             ; the delay slot sets a2
.org HOOK_SAVE_OPENS_1
    jal     SaveOpens               ; the delay slots set a0, or nothing of use
.org HOOK_SAVE_OPENS_2
    jal     SaveOpens
.org HOOK_MESSAGE_OPENS_1
    jal     MessageOpens
.org HOOK_MESSAGE_OPENS_2
    jal     MessageOpens
.org HOOK_KEYBOARD_OPENS
    jal     KeyboardOpens
.org HOOK_NET_OPENS
    jal     NetOpens
.org HOOK_PAD
    jal     ExtraPad                ; the delay slot is of no use
.org HOOK_QUEST_ROW
    jal     QuestTextHook
.org HOOK_QUEST_HELP
    jal     QuestHelpGate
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
    jal     TownHelpGate
.org NUMBER_CLEAR
    addiu   a0, a0, lo(OwnNumber + 8)
.org NUMBER_SIZE
    addiu   a2, zero, 0x168
.org NUMBER_START
    lui     v1, hi(OwnNumber)
    lw      a0, lo(OwnNumber)(v1)
    ori     a0, a0, 1               ; it goes on
    sw      a0, lo(OwnNumber)(v1)
    addiu   a0, zero, 2             ; the game's
.org HOOK_BOARD_HINT
    jal     VillageHint             ; the delay slot sets a0
.org HOOK_TIME_LIMIT
    jal     BeginsGate
.org HOOK_TIME_LEFT
    jal     TimeGate
.org HOOK_VIEW
    jal     CameraGate
.org HOOK_FILES
    j       FilesGate               ; the delay slot is empty
.org HOOK_TOWN_MOVE
    jal     TownMenuGate            ; the delay slot sets a3
.org HOOK_QUEST_MOVE
    jal     QuestMenuGate           ; the same
.org HOOK_TOWN_BOX
    jal     MenuBoxGate             ; the delay slot sets a3 = row
.org HOOK_QUEST_BOX
    jal     MenuBoxGate             ; the delay slot sets t1 = 0
.org HOOK_BAR_PLACE_1
    jal     BarPlaceGate            ; the delay slots set a0 = hunter
.org HOOK_BAR_PLACE_2
    jal     BarPlaceGate
.org HOOK_BAR_PLACE_3
    jal     BarPlaceGate
.org HOOK_BAR_USABLE
    jal     BarUsableGate           ; the delay slot sets a2 = place
.org HOOK_BAR_DRAW
    jal     BarDrawGate             ; the delay slot sets a0 = hud
.org HOOK_BAR_NAME_1
    jal     BarNameGate             ; the delay slot sets a1 = item
.org HOOK_BAR_NAME_2
    jal     BarNameGate
.org HOOK_TOWN_HUD
    jal     TownHudGate             ; the delay slot sets a0 = hud
; Two more rows: the window grows and starts higher, above the help
.org MENU_WINDOW_TOWN + 2
    .halfword 28
.org MENU_WINDOW_TOWN + 6
    .halfword 168
.org MENU_WINDOW_TOWN + MW_TEXT_Y
    .halfword 60
.org MENU_WINDOW_TOWN + 0x1E
    .halfword 58
.org MENU_WINDOW_TOWN + 0x26
    .halfword 38
.org MENU_ARROW_TOWN + 2
    .halfword 36
.org MENU_WINDOW_QUEST + 2
    .halfword 28
.org MENU_WINDOW_QUEST + 6
    .halfword 168
.org MENU_WINDOW_QUEST + MW_TEXT_Y
    .halfword 60
.org MENU_WINDOW_QUEST + 0x1E
    .halfword 58
.org MENU_WINDOW_QUEST + 0x26
    .halfword 38
.org MENU_ARROW_QUEST + 2
    .halfword 36
.org HOOK_MONEY_1
    jal     MoneyHook
.org HOOK_MONEY_2
    jal     MoneyHook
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
.org HOOK_CAMERA_PLACE
    jal     CameraPlace
    nop
.org HOOK_TURN
    jal     CameraTurn              ; the delay slot sets a0
.org HOOK_TURN + 0x10
    subu    v1, zero, t9
    move    v1, t9
.org HOOK_BUTTONS
    jal     ButtonsGate             ; a0 = hunter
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
.org HOOK_MAP_SPOTS
    jal     MapGate
.org HOOK_ZOOM_SPOTS
    jal     ZoomGate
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
    jal     FarmGate                ; the delay slot sets a0

.org NET_NAME_ID
    .word   0x162E6FD5              ; sceNetInetGetsockname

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
.align 4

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
.include "buffer.asm"
.include "dodge.asm"
.include "hunters.asm"
.include "hall_moves.asm"
.include "fixes.asm"
.include "events.asm"
.include "drops.asm"
.include "weakness.asm"
.include "data.asm"
.include "monsters.asm"

.align 4
WaysCode:       .fill WAYS_CODE         ; filled at the end

.endarea

.include "smith.asm"
.include "smooth.asm"
.include "extra_gate.asm"
.include "net_gate.asm"
.include "ping_gate.asm"
.include "small_gate.asm"
.if DEBUG_BUILD
.include "bugs_gate.asm"
.org HOOK_PTP_SEND
    jal     BugPtpSend
.org HOOK_PTP_RECV
    jal     BugPtpRecv
.org HOOK_PDP_SEND
    jal     BugPdpSend
.org HOOK_PDP_RECV
    jal     BugPdpRecv
.else
.org HOOK_PDP_RECV
    jal     FromPdp
.endif
.org HOOK_PTP_ACCEPT
    jal     FromPtp                 ; ping_gate.asm
.include "board_gate.asm"
.include "menu_gate.asm"
.include "village_gate.asm"
.include "combine_gate.asm"
.include "gather_gate.asm"
.include "confirm_gate.asm"
.include "title_gate.asm"
.close

.open TITLE_PATH, TITLE_BASE
.org HOOK_TITLE_INPUT
    jal     TitleInputGate
    nop
.org HOOK_TITLE_DRAW
    jal     TitleDrawGate           ; the delay slot sets a0 = task
.close

.open OVL_PATH, OVL_BASE

.org HOOK_HIT
    jal     HitHook                 ; the delay slot stores the damage first

.if DEBUG_BUILD
.org HOOK_ATTACKS
    jal     DebugAttack             ; the delay slot sets a2 = hunter
.org HOOK_TOUCH_1
    jal     DebugTouch1             ; delay slots set a2
.org HOOK_TOUCH_2
    jal     DebugTouch2
.endif

.org HOOK_MEAL
    jal     MealHook

.org HOOK_ANSWER_1
    jal     AnswerLeft              ; the delay slot sets a1 = text id
.org HOOK_ANSWER_2
    jal     AnswerRight

.close

.open TASK_PATH, TASK_BASE

.org HOOK_BAR_STEP
    jal     BarStepGate             ; the delay slot sets a0 = hunter
.org HOOK_GATHER
    jal     HoldGather              ; the delay slot sets a0 = hunter
.org HOOK_DODGE_1
    jal     DodgeRoll               ; a0 = hunter at all three
.org HOOK_DODGE_2
    jal     DodgeSecond
.org HOOK_DODGE_3
    jal     DodgeThird              ; the delay slot sets a1 = stamina
.org HOOK_LEADER
    jal     LeaderGate              ; small_gate.asm; the delay slot is of no use here
.org HOOK_MONSTER_SEND
    jal     SendGate                ; the delay slot sets t0 = message
.org HOOK_LAST_HIT
    jal     LastHitGate             ; the delay slot sets a0 = save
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

.org HOOK_ASK_POSTED
    jal     AskPostedGate           ; the delay slot sets a0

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
.org SPOT_KINDS + 4*SPOT_QUESTS
    .word   VillageGate
.org SPOT_KINDS + 4*SPOT_SEAT
    .word   SeatSpot
.org MENU_STATES + 4*STATE_HALL_MEAL
    .word   HallMeal

.org HOOK_LOOK
    jal     LookHook                ; the delay slot sets a0 = save
.org HOOK_LOAD_OWN
    jal     OwnHook                 ; the delay slot sets a0 = loader
.org HOOK_LOADED
    jal     LoadedHook              ; the delay slot sets a3

.org HOOK_HALL_OPTION
    jal     HallsStart
    nop
    nop
.org HOOK_BOARD
    jal     BoardGate               ; the delay slot sets a0
.org HOOK_ONLINE
    j       NetGate
    nop
.org HOOK_HALLS_INPUT
    li      v1, 0                   ; the hall was chosen before
    nop
.org HOOK_HALLS_DRAW
    nop
.org HOOK_SHOW
    jal     ShowHunters
.org HOOK_HALL_SEND
    jal     HallSend                ; a0 = hunter
.org HOOK_HALL_DISTANCE
    jal     HallDistance
.org HOOK_HALL_GLIDE
    jal     HallGlide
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

; What of the armor search has no room there is in the mod's own memory. It needs the names of that file
.open ELF_PATH, ELF_BASE
.org WaysCode
.area WAYS_CODE
.include "ways.asm"
.endarea
.close

; The online screen, the same way
.create NET_FILE, EVENT_AREA
.area QUEST_READ
.include "net.asm"
.endarea
.close

; What is read once, when the game starts, to the memory we ask for behind the game's
.create EXTRA_FILE, EXTRA_START
.area EXTRA_SIZE
.include "extra.asm"
.endarea
.close
