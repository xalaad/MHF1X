; What to change to taste: limits, positions, sizes and timing.
; The colours themselves are in data.asm.

; The settings a new player starts with. Everything here can be changed in the game,
; in the Options screen of the START menu; see settings.asm.
DEFAULT_HP      equ 1               ; 0 off, 1 on
DEFAULT_STATUS  equ 1
DEFAULT_PARTS   equ 1
DEFAULT_DAMAGE  equ 1
DEFAULT_BUILDUP equ 1
DEFAULT_BACKING equ 2               ; 0 off, 1 low, 2 mid, 3 high

; Hitzone values where the raw damage number changes colour
ZONE_FAIR       equ 25              ; under it: grey
ZONE_GOOD       equ 45              ; under it: white; the game's own weak point limit
ZONE_WEAK       equ 70              ; under it: gold; from it: orange

DEFAULT_MEAL    equ 1
DEFAULT_CATS    equ 1
DEFAULT_SPOTS   equ 1
DEFAULT_PARTY   equ 1
DEFAULT_DROPS   equ 1
DEFAULT_SHARP   equ 1
DEFAULT_QUEST_TIME equ 1
DEFAULT_SETS    equ 1
DEFAULT_TREASURE equ 1
DEFAULT_FARM    equ 1
DEFAULT_GATHER  equ 1
DEFAULT_SUPPLY  equ 1
DEFAULT_CARVE   equ 1
DEFAULT_ANGLE   equ 0               ; 0 the game's, 1 wide, 2 wider
DEFAULT_HEIGHT  equ 1               ; 0 low, 1 the game's, 2 high
DEFAULT_MAP_SIZE equ 0              ; 0 the game's, 1 medium, 2 small
DEFAULT_RAW     equ 1
DEFAULT_BUFFER  equ 2               ; 0 off, 1 short, 2 normal, 3 long: BufferSteps
DISTANCE_GAME   equ 1               ; of the camera: 0 close, 1 the game's, 2 far, 3 farther
DEFAULT_TURN    equ 1               ; of the camera: 0 slow, 1 the game's, 2 fast, 3 faster
DEFAULT_COMBINE equ 0               ; 1: quick combine goes on until the items are used up
DEFAULT_RING    equ 1                   ; gather.asm
DEFAULT_CONFIRM equ 0                   ; 0 = X confirms in menus, 1 = O
DEFAULT_NODES   equ 1
DEFAULT_LINK    equ 1
DEFAULT_SMOOTH  equ 0               ; 60 FPS
DODGE_AUTO      equ 3
DEFAULT_SHARE   equ 1                   ; other halls see our quests (report.asm)
DEFAULT_NOTICE  equ 1                   ; new SOS flares are told in towns (menu.asm)
DEFAULT_DODGE   equ DODGE_AUTO      ; roll protection: 0 the game's, 1 longer, 2 long, 3 long with 60 FPS, else the game's
DEBUG_LIVE_MOST equ 16              ; attacks seen in one frame (debug.asm)
DEFAULT_HALL    equ 1               ; 0 the game picks the online hall, 1 a list

; The list of online Gathering Halls

; The mod's item boxes. In the village, it is the barrel at the end of the fence by the elder; its
; place is reached from both sides of the fence. In the hall, it is the box of the player's house,
; at the wall to the right of the shop's lady (6000, 4680). BOX_ is where circle opens it.
BARREL_X        equ 10924.0
BARREL_Z        equ 12568.0
BARREL_TOP      equ 104.0
BOX_VILLAGE_X   equ BARREL_X
BOX_VILLAGE_Z   equ BARREL_Z
BOX_VILLAGE_R   equ 150.0
CHEST_HALL_X    equ 6021.0
CHEST_HALL_Y    equ 31.0
CHEST_HALL_Z    equ 5098.0
CHEST_FACES_X   equ (-0.719)
CHEST_FACES_Z   equ 0.695
CHEST_SIZE      equ 0.7             ; 1 as in the house
CHEST_UNIT      equ (256.0*CHEST_SIZE)
BOX_HALL_X      equ 5985.0
BOX_HALL_Z      equ 5130.0
BOX_HALL_R      equ 95.0
; The middles of the hall's two long tables
TABLE_1_X       equ 4436.0
TABLE_1_Z       equ 5300.0
TABLE_2_X       equ 4911.0
TABLE_2_Z       equ 5350.0
LABEL_RANGE     equ 0x4945C100      ; float 900 x 900: from how far the names show
; The Felyne who knows the other worlds (halls.asm), between the quest board and the shop, and its sign
CAT_X           equ 5785.0
CAT_Y           equ 25.0
CAT_Z           equ 4585.0
CAT_TURN        equ 0xE800
CAT_SIZE        equ 1.25
HALL_SIGN_X     equ 5785.0
HALL_SIGN_Y     equ 215.0
HALL_SIGN_Z     equ 4600.0
BOARD_SIGN_X    equ 5525.0              ; over the quest board, for SOS flares
BOARD_SIGN_Y    equ 260.0
BOARD_SIGN_Z    equ 4440.0
VILLAGE_BOARD_X equ 11490.0             ; the quest board of the village
VILLAGE_BOARD_Y equ 10.0
VILLAGE_BOARD_Z equ 12424.0
VILLAGE_FRONT_X equ (-0.682)
VILLAGE_FRONT_Z equ 0.731
VILLAGE_UNIT    equ (512.0 * 0.86)      ; village_board.py, UNIT
VILLAGE_SIGN_Y  equ 300.0
VILLAGE_SPOT_X  equ 11450.0
VILLAGE_SPOT_Z  equ 12500.0
VILLAGE_SPOT_R  equ 150.0
LABEL_ABOVE     equ 35.0            ; from the top of a thing to its name
TABLE_TOP       equ 120.0
SPOTS_HUNTER    equ 20              ; in SpotsSeen
SPOTS_FRAMES    equ 3               ; how long they stay after the player was last updated

; The box at the farm that opens its menu: beside the path, a step from where one arrives
; (6500, 7650). The way out is around (6450, 7900).
CHEST_FARM_X    equ 6690.0
CHEST_FARM_Y    equ 0.0
CHEST_FARM_Z    equ 7540.0
FARM_FACES_X    equ (-0.86)
FARM_FACES_Z    equ 0.51
BOX_FARM_X      equ 6590.0
BOX_FARM_Z      equ 7600.0
BOX_FARM_R      equ 160.0
; And another in the Gathering Hall, between the tables and the way in, open to the camera
CHEST_FARM2_X   equ 5312.0
CHEST_FARM2_Y   equ 34.9
CHEST_FARM2_Z   equ 5477.0
FARM2_FACES_X   equ (-0.28)
FARM2_FACES_Z   equ 0.96
BOX_FARM2_X     equ 5300.0
BOX_FARM2_Z     equ 5515.0
BOX_FARM2_R     equ 110.0

; The true attack behind the game's: size, and how far from it
RAW_SIZE        equ 10
RAW_NARROW      equ 8               ; their width on the status pages, where the next column is near:
STATUS_RIGHT    equ 360             ; it moves right for them, from 344 in quests
CARD_RIGHT      equ 130             ; and from 124 in towns
RAW_DX          equ 1
RAW_DY          equ 3

; Its window
FARM_X          equ 20
FARM_COLUMN     equ 150
FARM_MANY_DX    equ 106
FARM_Y          equ 48
FARM_STEP       equ 14
FARM_PAID_Y     equ 196
FARM_TEXT_Y     equ 235
FARM_KEYS_X     equ 396
FARM_STATE_X    equ 132
FARM_RIGHT_X    equ 372
FARM_ROW        equ 21
FARM_SAY_Y      equ 208

; Percent from which a skill in the meal forecast is green, and yellow
CHANCE_HIGH     equ 20
CHANCE_FAIR     equ 8

; Options screen
WIN_X           equ 116
WIN_Y           equ 34
WIN_W           equ 352
WIN_H           equ 224
ROWS_X          equ 130
ROWS_Y          equ 66
ROWS_STEP       equ 22
; The strip above the item bar with what is combined (combine.asm)
CB_STRIP_W      equ 66
CB_STRIP_X      equ 322                 ; the left end of the bar: at the right one is what R does
CB_STRIP_Y      equ 172
CB_STRIP_H      equ 28
CB_STRIP_EDGE   equ 2
CB_SLOT         equ 24
CB_ICON         equ 18
CB_SLOT_EDGE    equ 3
; What can be done here (gather.asm)
RING_W          equ 36              ; the clock is 52 * 48
RING_H          equ 33
RING_TINT_R     equ 255             ; its blue studs are greener
RING_TINT_G     equ 225
RING_TINT_B     equ 150
RING_IN         equ 36              ; quarters of a pixel
RING_OUT        equ 42
RING_ICON       equ 16
RING_ABOVE      equ 0x43520000      ; float 210, over the ground
RING_OVER_NAME  equ 0x42A00000      ; float 80, more in towns: the hunter's name is there
RING_BACK       equ 0xD0141614      ; colours: transparency, blue, green, red
RING_TRACK      equ 0xC0363A30
RING_FILL       equ 0xFFB4D6C8
RING_DONE       equ 0xFF96D6EC
MAP_ICON        equ 8               ; times the size of the map,
MAP_ICON_LEAST  equ 4               ; and this
MAP_ICON_ZOOMED equ 16
KEYS_Y          equ 236             ; the buttons at the bottom

; HP panel layout
PANEL_X         equ 10
PANEL_Y         equ 248             ; the lowest monster; the others go up from it
PANEL_MAX       equ 3
BAR_W           equ 104
BAR_H           equ 3
BAR_DY          equ 12
ROW_H           equ 19
STATUS_WRAP     equ 56              ; a status starting beyond this goes to a new line
STATUS_ROW      equ 10

; Dark see-through plate behind the panel: 0 (none) to 15 (solid)
PLATE_LOW       equ 4
PLATE_MID       equ 7
PLATE_HIGH      equ 11
PLATE_LEFT      equ 5               ; how far it starts left of the text
PLATE_RIGHT     equ (PANEL_X + BAR_W + 7)

; Signal bars and ping of the party, before the names. The game's rows start at the same place and move aside
PARTY_X         equ 8
PARTY_Y         equ 56
PARTY_STEP      equ 20
PARTY_ROOM      equ 18
HALL_ROOM       equ 20              ; the same in the table of a hall
PING_GOOD       equ 90              ; below: three green bars
PING_FAIR       equ 180             ; below: two yellow ones, else a red one

; The sharpness line. Colours are 0xAABBGGRR.
SHARP_FLASH     equ 48              ; frames, after losing a colour
SHARP_GLEAM     equ 20              ; frames, after sharpening
SHARP_LOST      equ 0xFF28A0FF      ; amber
SHARP_LOST_END  equ 0x2028A0FF
SHARP_SPARKS    equ 14              ; frames, after each hit that takes some
SPARKS          equ 5
SPARK_FALL      equ 0.06
SHARP_SHEEN     equ 24              ; frames, once in
SHARP_SHEEN_EVERY equ 120
SHEEN_HALF      equ 0.18            ; of the line
POINT_GLOW      equ 0.16
BLADE_X         equ 70.0            ; the inside of the game's blade
BLADE_Y         equ 33.0
BLADE_H         equ 5.0
BLADE_W         equ 31.0
BLADE_ROWS      equ 6
LINE_X          equ 73.0            ; the line in it, clear of the hilt and the tip
LINE_W          equ 21.0
LINE_Y          equ 35.0
LINE_H          equ 2.0

; Breakable parts, to the right of the bar
PARTS_X         equ 124
PARTS_DY        equ 6               ; from the monster's y
PARTS_GAP       equ 4               ; on each side of a separator

; Floating numbers
POP_LIFE        equ 34              ; frames

; The time a quest took, on the screen that ends it
RESULT_TIME_Y   equ 194             ; the line under "Current Money"

; The item sets
SETS_X          equ 28
SETS_STEP       equ 18
SETS_Y          equ 57
SET_ITEMS_X     equ 166
SET_ITEMS_Y     equ 54
SET_ITEMS_STEP  equ 14
SET_COLUMN      equ 152
SET_MANY_DX     equ 106
; Combine in the item box
BC_X            equ 28
BC_Y            equ 54
BC_STEP         equ 14
BC_MANY_DX      equ 124
BC_PART_X       equ 210
BC_PART_STEP    equ 32
BC_COUNT_DX     equ 208
SETS_HELP_X     equ 16
SETS_HELP_Y     equ 208
SETS_HELP_W     equ 448
SETS_HELP_H     equ 50

; The drop list, over the whole screen. Its list and its table have DROP_ROWS lines each.
DROPS_X         equ 10
DROPS_TABS_Y    equ 8
DROPS_TABS_H    equ 28
DROPS_TABS_W    equ 460
DROPS_Y         equ 38
DROPS_H         equ 190
DROPS_LIST_W    equ 168
DROPS_ITEMS_X   equ (DROPS_X + DROPS_LIST_W + 2)
DROPS_ITEMS_W   equ (DROPS_TABS_W - DROPS_LIST_W - 2)
DROPS_LIST_Y    equ (DROPS_Y + 12)
DROPS_LIST_STEP equ 15
DROPS_ROW_Y     equ (DROPS_Y + 45)
DROPS_ROW_STEP  equ 13
DROPS_ITEM_Y    equ (DROPS_Y + 42)      ; the first of up to 11 items
DROP_ROWS       equ 11
DROPS_PAGE_X    equ (DROPS_X + DROPS_TABS_W - 146)
DROPS_MANY_DX   equ 104             ; from the item's name
DROPS_BAR_DX    equ 134
DROPS_BAR_W     equ 88
DROPS_CHANCE_DX equ 230
DROPS_KEYS_Y    equ 230
DROPS_LAYER     equ 5               ; of the 6 for texts and windows: over everything
; Percent from which an item is common, fair and uncommon; under the last it is rare
DROP_COMMON     equ 30
DROP_FAIR       equ 15
DROP_UNCOMMON   equ 5
; The hint with the button: over the quest's paper at the counter, under the START menu in quests
DROPS_BACK_R    equ 6               ; behind its windows
DROPS_BACK_G    equ 22
DROPS_BACK_B    equ 20

; Its Weakness tab: the numbers in the window of the items, the drawing under the list
WEAK_X          equ (DROPS_ITEMS_X + 14)
WEAK_BEST_Y     equ (DROPS_Y + 27)
WEAK_WHEN_Y     equ (WEAK_BEST_Y + 13)
WEAK_HEAD_Y     equ (DROPS_Y + 56)
WEAK_ROW_DY     equ 15
WEAK_ROW_STEP   equ 13
WEAK_COLUMNS_X  equ (WEAK_X + 68)
WEAK_STEP       equ 28
WEAK_LEGEND_Y   equ (DROPS_Y + 167)
WEAK_KIND_Y     equ (DROPS_Y + 74)
STATUS_LIMIT_X  equ (WEAK_X + 80)   ; its other page, with poison, paralysis and sleep
STATUS_RISE_X   equ (WEAK_X + 128)
STATUS_MOST_X   equ (WEAK_X + 180)
STATUS_LASTS_X  equ (WEAK_X + 226)
STATUS_STEP     equ 20
STATUS_EASY     equ 100             ; limits up to these have the colours most, much and some
STATUS_FAIR     equ 150
STATUS_HARD     equ 200
PICTURE_X       equ (DROPS_X + 8)
PICTURE_Y       equ (DROPS_Y + 88)

DROPS_HINT_X    equ 306
DROPS_HINT_Y    equ 243
DROPS_HINT_QUEST_X equ 116          ; left of the help, where it covers no row
DROPS_HINT_QUEST_Y equ 240
DROPS_HINT_W    equ 96
DROPS_HINT_H    equ 23
; What the armor search lists (search.asm)
WAYS_MOST       equ 1000            ; the skill with the most has 932. In gaps of the table of letters:
WAY_SIZE        equ 8               ; u8 class x 5, u8 0, u16 its place: the lower the easier to get
W_ORDER         equ 6
EXTRA_SIZE      equ 0x300000        ; 3 MB. About 2 MB stay free behind it, for stacks and the network
EXTRA_TRIES     equ 60              ; frames in which it is tried to read what goes there
WAYS_GAP        equ 33              ; the first one, as in build_patch.py
WAYS_IN_GAP     equ 40
WAYS_CODE       equ 0x480           ; bytes of ways.asm
MATS_GAP        equ 58              ; for the materials of a piece, behind them
; Online halls: ticks (30 a second) between the places a moving hunter sends, and to glide to one
HALL_SEND       equ 4
HALL_GLIDE      equ 8               ; HallDistance has a number for it
; Lines that are too long for their place go to their end and back
SCROLL_SPEED    equ 17              ; a letter every 2^17 microseconds
SCROLL_WAIT     equ 12              ; so many steps at each end
SMITH_HINT_X    equ 378             ; in the piece's card, beside the amount
SMITH_HINT_Y    equ 184

; Debug builds: how long a button takes (debug.asm)
LAG_DODGE       equ 1               ; what happened: the dodge begins in the game
LAG_DRAWN       equ 2               ; the drawing of the finished list begins
LAG_BETWEEN     equ 3               ; the picture in between is handed over
LAG_FRAME       equ 4               ; the game's own is
LAG_REFRESH     equ 5
LAG_STAGE       equ 0               ; DebugTimes: 1 the dodge began, 2 its picture is being drawn
LAG_NEXT        equ 4               ; what the next refresh shows: 1 in between, 2 the game's own; + 2 with the dodge
LAG_FROM        equ 8               ; the time of the press
LAG_AT_DODGE    equ 12              ; microseconds from then on
LAG_AT_FIRST    equ 16
LAG_AT_FULL     equ 20
LAG_READY       equ 24
LAG_SHOWN       equ 28              ; how many pictures in between were seen, and how many of the game's own
LAG_MOST        equ 60000           ; a later dodge waited for another movement: not in the averages (30 to 53 ms are usual)
