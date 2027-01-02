; Layouts of the mod's own records.

; One floating number
POPS            equ 16              ; power of two
POP_SIZE        equ 32
POP_X           equ 0               ; float x, y, z
POP_VALUE       equ 12              ; s16
POP_LIVE        equ 14
POP_AGE         equ 15
POP_COLOUR      equ 16
POP_WIDTH       equ 17
POP_DX          equ 18              ; s8
POP_DY          equ 19              ; s8
POP_FORMAT      equ 20

; One entry of Statuses
ST_FLAG         equ 0               ; u8, in ATK_ELEMENT
ST_ON           equ 1               ; u8, in UNIT_STATUS_ON
ST_COLOUR       equ 2               ; u8
ST_LENGTH       equ 3               ; u8, characters in its text
ST_METER        equ 4               ; u16, offset in the monster
ST_LIMIT        equ 6               ; u16, offset in the monster; the limit is <= 0 if immune
ST_LABEL        equ 8
ST_LABEL_ON     equ 12
ST_SIZE         equ 16

; One entry of PartRules
PR_MONSTER      equ 0               ; u8, base ID; 0 ends the list
PR_PART         equ 1               ; u8
PR_ICON         equ 2               ; u8, ICON_...
PR_BREAKS       equ 3               ; 3 pairs of u8: how often its health runs out before the
                                    ; break (0 = no more breaks), and how to tell it happened
PR_MAX_BREAKS   equ 3
PR_SIZE         equ 9

; How to tell that a break happened. The game breaks a part in the monster's flinch,
; which can come later than the count, or be skipped until the next one.
BY_COUNT        equ 0
BY_QUEST        equ 0x01            ; + n: bit n of QUEST_BREAKS
BY_QUEST_ONCE   equ 0x21            ; + n: the same, but the game only looks at that exact count
BY_HORNS        equ 0x40            ; + n: n horns lost
BY_CREST        equ 0x80

; Icons, in the order of PartIcons
ICON_SIZE       equ 8
ICON_HEAD       equ 0
ICON_HORN       equ 1
ICON_CREST      equ 2
ICON_WING_L     equ 3               ; the monster's own left
ICON_CHEST      equ 4
ICON_BACK       equ 5
ICON_SHOULDER   equ 6
ICON_TAIL       equ 7
ICON_WING_R     equ 8

; One entry of Settings
SET_NAME        equ 0
SET_HELP        equ 4
SET_OPTIONS     equ 8               ; list of texts
SET_COUNT       equ 12              ; u8, how many
SET_SAVE        equ 14              ; u16, offset in the save, or 0 if it's in SettingValues
SET_SIZE        equ 16

; Settings, in the order of the menu, the file and the list in settings.asm.
; Add new ones at the end, or saved choices would move to other settings.
OPT_HP          equ 0
OPT_STATUS      equ 1
OPT_PARTS       equ 2
OPT_DAMAGE      equ 3
OPT_BUILDUP     equ 4
OPT_BACKING     equ 5
OPT_GAME_HUD    equ 6               ; the game's own from here: 0 = on
OPT_MAP         equ 7
OPT_TARGETING   equ 8               ; 8 to 10 are in the save
OPT_CAMERA_TYPE equ 9
OPT_CAMERA      equ 10
OPT_HALL        equ 11
OPT_MEAL        equ 12
OPT_CATS        equ 13
OPT_SPOTS       equ 14
OPT_PARTY       equ 15
OPT_DROPS       equ 16
OPT_SHARP       equ 17
OPT_QUEST_TIME  equ 18
OPT_SETS        equ 19
OPT_TREASURE    equ 20
OPT_FARM        equ 21
OPT_GATHER      equ 22
OPT_SUPPLY      equ 23
OPT_CARVE       equ 24
OPT_ANGLE       equ 25
OPT_HEIGHT      equ 26
OPT_MAP_SIZE    equ 27
OPT_RAW         equ 28
OPT_LINK        equ 29
OPT_SMOOTH      equ 30
OPT_DODGE       equ 31
OPT_SHARE       equ 32
OPT_NOTICE      equ 33
OPT_BUFFER      equ 34
OPT_DISTANCE    equ 35
OPT_TURN        equ 36
OPT_COMBINE     equ 37
OPT_RING        equ 38
OPT_NODES       equ 39
OPT_CONFIRM     equ 40
OPT_DEBUG       equ 41              ; only in builds made with --debug
SETTING_COUNT   equ (41 + DEBUG_BUILD)

; One entry of Groups
GROUP_NAME      equ 0
GROUP_ABOUT     equ 4
GROUP_FIRST     equ 8               ; u16, first setting, in SettingOrder
GROUP_COUNT     equ 10              ; u16
GROUP_SIZE      equ 12

; The farm (farm.asm, farm_menu.asm)
; HallMealStep
FARM_SHOW       equ 4               ; what the farm brought (farm.asm)
FARM_MENU       equ 5
FARM_NEW        equ 6               ; the menu, in the frame of the press that opened it
FARM_FREE       equ 12              ; places that have to be free: no source gives more items at once
FARM_LIST       equ 6               ; bytes of an entry of FarmLists
FARM_MACHINE    equ 16
FARM_LINES      equ 7               ; rows of the menu: harvest, 3 fields, 3 machines
FARM_SEEDS      equ 10
FARM_ROWS       equ 10
FARM_SHOWN      equ 30              ; different items in the window
; From FarmGot
FARM_PAID_AT    equ FARM_SHOWN*4    ; what to say about each machine, or 0
FARM_BOMB_AT    equ (FARM_PAID_AT + 12)
FARM_TOTAL_AT   equ (FARM_PAID_AT + 16)
FARM_FULL_AT    equ (FARM_PAID_AT + 20)
FARM_BYTES      equ (FARM_PAID_AT + 24)

; HookFrames: a call from the game to us that is on its way (bugs_gate.asm)
HF_TARGET       equ 0                   ; which function
HF_SP           equ 4
HF_RA           equ 8
HF_SAVED        equ 12                  ; s0 to s7, fp, gp
HF_SIZE         equ 52
