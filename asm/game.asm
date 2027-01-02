; Addresses and structures of the game (ULUS-10084 only).

ELF_BASE        equ 0x0880326C      ; RAM address of file offset 0 of BOOT.BIN
OVL_BASE        equ 0x09A5AB80      ; game_sub.ovl
TASK_BASE       equ 0x098D4F80      ; game_task.ovl, in quests
TITLE_BASE      equ 0x098D4F80      ; option_task.ovl, the Options of the title menu

; The game's table from JIS codes to Unicode, 0x088B2CB4, is zero for codes without a letter. The mod
; is in the two longest runs of those. LetterOf (fixes.asm) keeps the game from looking there.
MOD_START       equ 0x088C1510      ; codes 0x742E to 0xFFFD: code, data and the item box
MOD_SIZE        equ 0x117A0
EVENT_AREA      equ 0x088B2E80      ; codes 0xE6 to 0x2116: the event quest that was read last
EVENT_AREA_SIZE equ 0x4070
LETTERS         equ 0x088B2CB4
HOOK_LETTER     equ 0x08818C04      ; (font, JIS code): v0 = Unicode, 0x3F when it has none

; Game code
Sprintf         equ 0x08810E9C      ; (out, format, ...)
SetTextColour   equ 0x08871760      ; (font, colour)
DrawText        equ 0x08871B50      ; (font, x, y, format, ...), without ~ codes
DrawTextCodes   equ 0x088724F4      ; (font, format, ...), with them, at FONT_X and FONT_Y
NewRect         equ 0x088326EC      ; (packet): starts the packet FillRect draws with
AddPacket       equ 0x088325B0      ; (graphics, packet, layer)
FillRect        equ 0x088324A0      ; (hud, x, y, w, h, r, g, b), opaque
Project         equ 0x0881746C      ; (camera, out vec4, in vec4): screen x, y, depth
DrawHudItemBar  equ 0x08819C74      ; (hud)
AddStatusBuild  equ 0x09A71ED8      ; (target, attack)
HOOK_HUD        equ 0x088198B8      ; jal DrawHudItemBar
HOOK_HIT        equ 0x09A71D28      ; jal AddStatusBuild, at the end of the hit calculation

; Options screens, one in the START menu of quests and one in that of towns
MoveRow         equ 0x0882590C      ; (hud, u8 *cursor, buttons, rows): up and down
DrawWindow      equ 0x088338E4      ; (hud, window, title, chosen row, alpha, 0)
DrawArrows      equ 0x08833614      ; (hud, x, y, distance, r, g, b, alpha)
GetText         equ 0x08846548      ; (texts, id)
GetLobbyText    equ 0x098E92D8      ; (texts, id), in lobby_task.ovl
PlaySound       equ 0x088692FC      ; (sounds, bank, id, 0, 0, 0, 0, 0)
HOOK_QUEST_OPT_DRAW equ 0x08819DF8  ; jal to the game's screen
HOOK_QUEST_OPT_INPUT equ 0x08826128 ; jal to its input
HOOK_TITLE_INPUT equ 0x098D50FC     ; lui v0, hi(PRESSED); lw v1, lo(PRESSED)(v0)
HOOK_TITLE_DRAW equ 0x098D54AC      ; jal TitleRows
TitleRows       equ 0x098D5778      ; (task): draws them
TitleFont       equ 0x08871710      ; (font, width, height)
TitleText       equ 0x08871C84      ; (font, x, y, colour, format, ...)
HOOK_TOWN_OPT_DRAW_1 equ 0x08837884 ; jal to the game's screen
HOOK_TOWN_OPT_DRAW_2 equ 0x0883796C
HOOK_TOWN_OPT_INPUT equ 0x088384E8  ; andi v0, s0, 0x20; bnez v0, ...
TOWN_INPUT_DONE equ 0x08838570
HOOK_QUEST_ROW  equ 0x0881D4A4      ; jal GetText, for a row of the START menu
HOOK_QUEST_HELP equ 0x08821A90      ; jal GetText
HOOK_TOWN_ROW   equ 0x08837D70      ; jal GetLobbyText
HOOK_TOWN_HELP  equ 0x08821AE0      ; jal GetLobbyText
TEXT_QUEST_OPTIONS equ 0x20
TEXT_QUEST_OPTIONS_HELP equ 0x436
TEXT_TOWN_OPTIONS equ 0x1BE
TEXT_TOWN_OPTIONS_HELP equ 0x1CC
HOOK_HALL_OPTION equ 0x098E3A3C     ; lui v0; lw v0, hud; lb v0, 0x2D3(v0): AUTO or MANUAL

; The game's bugs
GetNetworkAddress equ 0x088B081C    ; (u8 *6 bytes), sceWlanGetEtherAddr
HOOK_CARD       equ 0x08847E74      ; lbu v0, 0x295(a0), on updating the guild card
HOOK_GARUGA     equ 0x099D70C0      ; lh v0, SAVE_GARUGA_HP(v0); bnez v0, GARUGA_CAME_BACK; nop
GARUGA_CAME_BACK equ 0x099D70EC
HOOK_PRESS      equ 0x098D928C      ; jal 0x098DC0C8, its choice between triangle, circle and both; the delay slot sets a0 = hunter

; The kitchen (game_sub.ovl), in the village and the Gathering Hall
HOOK_MEAL       equ 0x09A5C2D8      ; jal DrawBox, for the box of meal A; s3 = menu
DrawBox         equ 0x08834048      ; (hud, box, text, alpha)
MEAL_STAGE      equ 0x4C            ; 0 choosing the first food, 1 the second, 2 confirming
MEAL_A          equ 0x50            ; the foods chosen, 0 to 14, or -1
MEAL_B          equ 0x54
MEAL_PAGE       equ 0x58            ; of 10 foods
MEAL_CHEFS      equ 0x5C            ; chefs at work, less 1
MEAL_ROW        equ 0x60
MEAL_FOODS      equ 0x68            ; u32 x 15, the foods in the order of the list
FoodGroups      equ 0x09AC8CD8      ; u8 [chefs][15]: meat, vegetable, fish, bran, oil, milk, drink
FoodEffects     equ 0x09AC8D28      ; [chefs][28 pairs of groups]: twice u8 stat, s8 amount; u16 text
ChefTastes      equ 0x09AC8700      ; s8 [taste][8], points per group
ChefSkills      equ 0x09AC8840      ; [set]: u8 skill x 3, u8 row of SkillWeights x 3 (level 1-3, 4-6, 7-9)
SkillWeights    equ 0x09AC8810      ; u8 x 3, percent
TastePoints     equ 0x09AC9190      ; u16, by points
LevelPoints     equ 0x09AC919E      ; u16, by level
SkillTexts      equ 0x0891689C      ; u16 text id, by skill
SAVE_CHEFS      equ 0x10B8          ; 5 of 16 bytes
CHEF_SIZE       equ 16
CHEF_STATE      equ 0               ; s8, 0 none, 3 at work
CHEF_WORKING    equ 3
CHEF_LEVEL      equ 3               ; s8, 1 to 9
CHEF_EXP        equ 4               ; s16
MEAL_EXP        equ 10              ; what each chef at work gains from a meal
LevelExp        equ 0x09AC8C20      ; s16, experience needed, from level 1
CHEF_TASTE      equ 6               ; s8
CHEF_SKILLS     equ 7               ; s8, set

; The cards of cats (lobby_task.ovl): in the kitchen's Felyne Shift, and at the lady who hires
HOOK_KITCHEN_CAT equ 0x098D9B34     ; jal DrawCardBox; s5 = cat, laid out as at SAVE_CHEFS
HOOK_LADY_CAT   equ 0x09930B4C      ; jal DrawCardBox; s0 = menu
DrawCardBox     equ 0x08832B4C      ; (hud, x, y, w, h, alpha)
LADY_ROW        equ 9               ; s8
LADY_CATS       equ 0x14            ; 5 of 24 bytes: u32 fee, u32 state, cat
LADY_CAT_STATE  equ 4
LADY_CAT        equ 8
LADY_NO_CAT     equ 2

; Spots, where circle does something in a town, and the menu they open (lobby_task.ovl)
HOOK_HINT_1     equ 0x08839C90      ; jal GetLobbyText, for the name of a seat at the top
HOOK_HINT_2     equ 0x08839CC8
HOOK_SPOT       equ 0x099049BC      ; jal FindSpot
FindSpot        equ 0x0990A940      ; (player): sets PLAYER_SPOT
SPOT_KINDS      equ 0x0993A7F8      ; code address per kind; s1 = menu, s3 = player
SPOT_DONE       equ 0x0990A020
SPOT_BOARD      equ 0x09909CA4      ; the code for the quest board
HOOK_BOARD_HINT equ 0x08839CDC      ; jal IsOnlineToo: the text at the quest board
IsOnlineToo     equ 0x08819A40
HOOK_REWARD_KEYS equ 0x08863298     ; jal GetButtons, on the screen with a quest's rewards; s4 = its state
HOOK_REWARD_MOVE equ 0x088632DC     ; jal MoveRow, of two rows
HOOK_REWARD_ROWS equ 0x0882B830     ; jal DrawHallWindow
HOOK_REWARD_GRID equ 0x0882B790     ; jal DrawRewards, while one is chosen; s0 = the screen's state
DrawRewards     equ 0x0882BA64      ; (hud, chosen, 0 or 1 = dark, not below 0: no room)
HOOK_REWARD_HELP equ 0x0882B61C     ; jal DrawHelp, below the items; s0 = the screen's state
DrawHelp        equ 0x0882BF40      ; (hud, which kind, which)
HELP_BOX        equ 0x088F0320      ; its box
HOOK_REWARD_TIME equ 0x0882B88C     ; jal DrawBox, with the time that is left
GetQuestText    equ 0x098D7A00      ; (*QUEST_TEXTS, id), only in quests
QUEST_TEXTS     equ 0x09892734
KnowItem        equ 0x0884C420      ; (*POUCH_PTR, item): the hunter has had it
HOOK_ASK_POSTED equ 0x098F46F8      ; jal GameAskPosted, when the game's own quest board opens (lobby_task.ovl)
GameAskPosted   equ 0x0887E040      ; (network): asks the hall for its quests, which takes 1.5 seconds
GameAskHall     equ 0x08894738      ; (what to call, a value for it): the same without the network's sign of waiting
GamePosted      equ 0x0887E8E8      ; what the game calls then: puts the answers in place of the quests it knew
ASK_RUNS        equ 0x09891B8C      ; u8: 1 while such a question runs. There is room for one
HOOK_GOLD_FRAME equ 0x088369C4      ; the game's other frame, with the values of DrawCardBox
HOOK_HALL_LOG   equ 0x088422D4      ; jal GameHallLog, while the lines of a hall are shown
GameHallLog     equ 0x08842404      ; (hud): who entered, left, went on a quest or came back
HOOK_TIME_LIMIT equ 0x0885D578      ; jal ShowCopy: "Time limit: %d min.", at the start of a quest
HOOK_TIME_LEFT  equ 0x0885CCC8      ; jal ShowCopy: "Time left: %d min."
ShowCopy        equ 0x08834B20      ; (hud, text): as ShowMessage, with a copy of the text
SPOT_SIT        equ 0x09909BC8      ; the code for seats; 0x90(sp) = place, s2 = angle
MENU_PTR        equ 0x09942138      ; its state is its first word
PLAYER_ACTION   equ 0x2C9           ; u8
HOOK_DRAW_SCENE equ 0x08870BD0      ; jal DrawScene, after the scene's update
DrawScene       equ 0x088433CC      ; (lists)
BeginList       equ 0x088439FC      ; (lists, layer): v0 = 0 if it cannot
SetWorldMatrix  equ 0x088517A4      ; (lists, 4x4 floats): adds the camera; 16-byte aligned, also sp
AddCommand      equ 0x08843000      ; (lists, GPU command)
EndList         equ 0x08843A78      ; (lists)
DEPTH_FAR       equ 65000
LAYER_WORLD     equ 4               ; of the 20 drawing layers: 2 to 8 the world, from 9 the HUD's 6
LAYER_HUD       equ 9
LAYER_LABELS    equ 10
HUD_START       equ 0x9A3           ; u8, a town's START menu is open
QUESTION_PTR    equ 0x09AE1528      ; the window that asks, in game_sub.ovl; its first byte: open
QUESTION_ROW    equ 4               ; u8, 0 left, 1 right
QUESTION_TEXT   equ 0x14
OpenQuestion    equ 0x09A5F438      ; (question, kind, text, size)
RunQuestion     equ 0x09A5F6A8      ; once a frame: 1 left, 2 right
HOOK_ANSWER_1   equ 0x09A5F220      ; jal GetText
HOOK_ANSWER_2   equ 0x09A5F330
PRESSED         equ 0x0897A6B8      ; the buttons pressed in this frame
MENU_STATES     equ 0x09939FE8      ; code address per state; s0 = menu
MENU_DONE       equ 0x098E8E58
STATE_HALL_MEAL equ 0x1E            ; does nothing in the game, and is never set
PLAYER_X        equ 0x230           ; float x, y, z
PLAYER_SPOT     equ 0x534           ; spot or 0
SAVE_ROOM       equ 0x4998          ; u8
SAVE_TOWN       equ 0x49A0          ; bit 0: in a town
SAVE_ROOM_NONE  equ 0xFF            ; no character is loaded
ROOM_HALL       equ 0x18
ROOM_VILLAGE    equ 0x57
SetUpKitchen    equ 0x09A5AEC0      ; these take the kitchen, *KITCHEN_PTR
CountChefs      equ 0x09A5B5D8
MealPrice       equ 0x09A5B618      ; (kitchen, chefs)
StartMealMenu   equ 0x09A5BD78
MealMenu        equ 0x09A5BDC0      ; once a frame: 1 chosen, -1 cancelled
ConfirmMeal     equ 0x09A5C5A8      ; once a frame: 1 paid, -1 no
HasChef         equ 0x09A5D2E0      ; (kitchen, n)
ChefSucceeds    equ 0x09A5CD00      ; (kitchen, n), random
MarkCook        equ 0x09A5B738      ; (kitchen, n)
ClearCooks      equ 0x09A5B758
ShowMessage     equ 0x08834A88      ; (hud, text)
KITCHEN_PTR     equ 0x09AE14C0
TEXT_NO_CHEFS   equ 0x09935220      ; u16 text ids
TEXT_NO_MONEY   equ 0x0993521E
SAVE_EATEN      equ 0x210           ; u8
SAVE_KITCHEN    equ 0x10B0          ; u32, 0 without one
SAVE_MONEY      equ 0x2BC

; Kokoto Farm (game_sub.ovl and lobby_task.ovl)
ROOM_FARM       equ 0x11
SAVE_FARM       equ 0x4730          ; u8 levels: field, pier, mining, insects, mushrooms; then bits: 1 casting
                                    ; machine, 2 mining bomb, 4 bug tree, 8 bee hive
SAVE_ORE        equ 0x4736          ; u16 items, 0 when taken: 3 places of 4
SAVE_INSECTS    equ 0x474E          ; the same
SAVE_MUSHROOMS  equ 0x4766          ; 6 per level of the tree
SAVE_HONEY      equ 0x478A          ; 5
SAVE_CROPS      equ 0x4794          ; 3 ridges: u16 seed, u16 fertilizer, 12 items
CROPS_GROWN     equ 4
CROPS_SIZE      equ 0x1C
FED_MOST        equ 2               ; of the fertilizer
ITEM_DUNG       equ 54              ; counts 1
ITEM_DROPPINGS  equ 55              ; counts 2
SAVE_CASTS      equ 0x47E8          ; u8, how often one can still fish
SAVE_REWARDS    equ 0x14A           ; what the functions below fill: u16 item, u16 1
REWARDS         equ 32
FARM_PTR        equ 0x09AE14F0
HarvestCrops    equ 0x09A5EDA8      ; (pointer to the ridge's number)
DrawTree        equ 0x09A5E8B8      ; (*FARM_PTR)
DrawNet         equ 0x09A5EB70
DrawBomb        equ 0x09A5E520
TREE_PTR        equ 0x099427B8      ; the menus of the machines, where those three look
TREE_HAMMER     equ 3               ; s8: 0 white, 1 black, 2 gold
TREE_HIT        equ 4               ; s8, 0 to 3: 0, 3, 5 or 8 items, and perhaps one more
TREE_GOLD       equ 2
TREE_BEST       equ 3
TREE_PRICE      equ 300
NET_PTR         equ 0x099427C0
NET_THROW       equ 8               ; s8, 0 to 3: 8, 5, 2 or 0
ITEM_NET        equ 61
NET_PRICE       equ 3
BOMB_PTR        equ 0x099427C8
BOMB_ITEM       equ 0x0A            ; u16
DrawFish        equ 0x09AAC168      ; (fish): v0 = its kind
FISH_PLACE      equ 0x24            ; u8, in the farm the place on the pier
FishData        equ 0x09ADC820      ; 20 bytes per kind, starting with the item
TestFlag        equ 0x08845434      ; (save, flag)
SetFlag         equ 0x088453C0
AddMoney        equ 0x088454C0      ; (save, how much)
POUCH_PTR       equ 0x0897A2DC
CountPouch      equ 0x0884C974      ; (pouch, item)
ChangePouch     equ 0x0884C708      ; (pouch, item, how many)

; The online Gathering Hall (BOOT.BIN and lobby_task.ovl)
HOOK_LOOK       equ 0x098EB5A0      ; jal MakeLook, the last step of loading the changed player
HOOK_LOADED     equ 0x098EB1C0      ; jal SendMessage, the last step of loading another player
HOOK_RECEIVE    equ 0x0887F2C8      ; sltiu at, v1, 16; beqz at, RECEIVE_DONE; nop
RECEIVE_KNOWN   equ 0x0887F2D4      ; v1 = type, under 16
RECEIVE_DONE    equ 0x0887F74C
MakeLook        equ 0x088471B0      ; (save)
SendMessage     equ 0x08880864      ; (network, address or 0, type, data)
SendToAll       equ 0x08891A84      ; (packet)
IsOnline        equ 0x098E1368      ; (*ONLINE_PTR)
FindMember      equ 0x098E2E70      ; (network, address): member or 0
LoadPlayer      equ 0x098EACE8      ; (loader, slot, look): queues it
UnloadPlayer    equ 0x098EADF0      ; (loader, slot): queues it, if the hunter is there or being loaded
LoadOwn         equ 0x098EAFA0      ; (loader): queues our own hunter after a change of equipment
HOOK_LOAD_OWN   equ 0x099010DC      ; jal LoadOwn
LOADER_JOBS     equ 8               ; u32 kind: 1 = load, 2 = unload, 3 = our own; u32 slot; the look. The first one is at work
LOADER_JOB      equ 0x28
CopyBytes       equ 0x0880E724      ; (to, from, size)
ClearBytes      equ 0x0880EB40      ; (to, byte, size)
CompareBytes    equ 0x0880E6A0      ; (a, b, size): 0 if the same
ONLINE_PTR      equ 0x0897AB40
NETWORK_PTR     equ 0x098598C4
SCENE_PTR       equ 0x0985DD04
QUEST_MEMBERS   equ 0x6D0           ; the hunters of a quest by place, MEMBER_SIZE each; their number is before them
SCENE_HUNTERS   equ 0x4C            ; network addresses of the 4 hunters drawn, 8 bytes apart
LOADER_PTR      equ 0x09942690
NETWORK_STATE   equ 0xC61           ; u8: 2 in the hall, 3 in a quest that waits, 4 and 5 leaving
NETWORK_IN_HALL equ 2
NW_OWN_SECRET   equ 0x874               ; the password of the quest that we posted
NW_GIVEN_SECRET equ 0xC34               ; and the one we gave to join
MEMBERS         equ 0x2BC           ; everybody in the hall
MEMBER_COUNT    equ 0x873           ; s8
MEMBER_SIZE     equ 0x68            ; starts with the network address
MEMBER_PARTY    equ 0x58            ; address of the one who posted the quest, or 0
MEMBER_STATE    equ 0x5F            ; u8: 1 in the hall, then as NETWORK_STATE
MEMBER_LEAVING  equ 5
HOOK_SHOW       equ 0x098E2B30      ; jal ShowParty, for the hunters to draw in a hall
ShowParty       equ 0x0887DA00      ; (network, addresses): bits of the new ones
HOOK_HALL_SEND  equ 0x09904A04      ; jal HallSendPlace, each tick for each hunter in a hall
HallSendPlace   equ 0x0990BFB0      ; (hunter): sends our own place when its timer is over
HALL_SEND_TIMER equ 0x2E            ; s16 in *MENU_PTR
HALL_GAME_TICKS equ 20              ; the timer, and the ticks to get to a place that came
HOOK_HALL_DISTANCE equ 0x0990A1A0   ; jal Distance, by which another hunter stands, walks or runs
Distance        equ 0x0884A5A4      ; (point, point): f0
HOOK_HALL_GLIDE equ 0x0990C098      ; jal GlideHunter, when a place has come
GlideHunter     equ 0x088A82E0      ; (hunter, ticks): to the point at +0x640
MEMBER_LOOK     equ 0x20
SAVE_LOOK       equ 0x38

; Going online: the online menu's state machine at 0x098E3708 (lobby_task.ovl), and the internet functions,
; which the game has but does not use
HOOK_BOARD      equ 0x098E8908      ; jal: the quest board of the online hall
HOOK_ONLINE     equ 0x098E3940      ; state 1: lui v0; jal OneMoreOnline
OneMoreOnline   equ 0x098E3EF8      ; (*ONLINE_PTR)
MENU_CONNECT    equ 0x098E394C      ; the rest of state 1: connects
MENU_NEXT_FRAME equ 0x098E3EC4
MENU_LEAVE      equ 0x098E3E74      ; back to the counter, with one less online
HOOK_HALLS_INPUT equ 0x098E3A64     ; state 5: lui v0; lw v1, REPEATED
HOOK_HALLS_DRAW equ 0x098E3BC0      ; jal: the game's own list
REPEATED        equ 0x0897A6C0      ; the buttons pressed, again and again while held
MENU_STATE      equ 0x18
MENU_CURSOR     equ 0x35            ; s8
STATE_LIST      equ 5               ; the next one joins the hall at the cursor
HALL_PREFIX     equ 0x08918580      ; "MHPSP0": the names of the halls are this, 0 and their number
SOUND_CURSOR    equ 0x17
NET_NAME_ID     equ 0x088B1100      ; the ID of a function PPSSPP does not have, for NetOwnName instead
NetSetOption    equ 0x088B05F4      ; (socket, level, option, value, size)
NetBind         equ 0x088B05EC      ; (socket, address, 16)
NetConnect      equ 0x088B05FC      ; (socket, address, 16)
NetSend         equ 0x088B0604      ; (socket, data, size, 0)
NetSocket       equ 0x088B0614      ; (2, 1 stream or 2 datagrams, 0)
NetError        equ 0x088B061C
NetClose        equ 0x088B0624
NetOwnName      equ 0x088B0634      ; (socket, address, size)
NetAddress      equ 0x088B063C      ; (text): address or -1
NetRecv         equ 0x088B0644      ; (socket, data, size, 0)
MicroTime       equ 0x088B0124

; The save, and the copies of its options in the HUD object
SAVE_PTR        equ 0x08923AC0
SAVE_ADDRESS    equ 0x4710          ; 6 bytes
SAVE_GARUGA_PARTS equ 0x4718        ; u32, broken parts
SAVE_GARUGA_HP  equ 0x471C          ; s16
SAVE_TARGETING  equ 0x492C          ; u8
SAVE_CAMERA_TYPE equ 0x492D
SAVE_CAMERA     equ 0x492F
HUD_GAME_HUD    equ 0x2AC           ; u8, 1 = off
HUD_MAP         equ 0x2AD
HUD_TARGETING   equ 0x2AE
HUD_CAMERA_TYPE equ 0x2AF
HUD_CAMERA      equ 0x2B0
SOUNDS_PTR      equ 0x0897A728
MENU_ROWS       equ 6
BUTTON_START    equ 8
BUTTON_L        equ 0x100
BUTTON_R        equ 0x200
BUTTON_X        equ 0x4000
BUTTON_SQUARE   equ 0x8000
BUTTON_TRIANGLE equ 0x1000
BUTTON_UP       equ 0x10
BUTTON_DOWN     equ 0x40
BUTTON_CIRCLE   equ 0x2000
BUTTON_LEFT     equ 0x80
BUTTON_RIGHT    equ 0x20
BUTTON_SIDES    equ 0xA0            ; right 0x20, left 0x80

; Files
IoWrite         equ 0x088AFFBC
IoRead          equ 0x088AFFD4
DcacheWriteback equ 0x088B020C      ; (address, size): so that the GPU sees it
IoClose         equ 0x088AFFEC
IoOpen          equ 0x088B0004      ; (path, flags, mode)
IoLseek         equ 0x088B000C      ; (file, 64-bit offset in a2 and a3, from t0)

; Game data
FONT_PTR        equ 0x0897AB48
CAMERA_PTR      equ 0x08922A84
MONSTER_LIST    equ 0x09A53F70      ; 20 pointers, 0 = empty slot
MONSTER_SLOTS   equ 20
MONSTER_HITZONE equ 0x099FF1D8      ; pointer in each 400-byte record per ID
MONSTER_STATS   equ 0x099FF208
STATS_TAIL_CUT  equ 4               ; u8, nonzero if the tail can be cut
STATS_LARGE     equ 7               ; u8, nonzero for large monsters
STATS_PART_HEALTH equ 0x50          ; pointer to s16 x 9
BASE_IDS        equ 0x0890A9E4      ; pointer per ID to the ID it is a variant of (u8)
MAX_ID          equ 51
ID_ITEM_TAKER   equ 48              ; borrows Basarios' name and data, but is not hunted
ID_FATALIS_2    equ 36

GRAPHICS_PTR    equ 0x0897A2D0
GRAPHICS_NEXT   equ 0x198           ; + 0x80000: the free part of the buffer. +4: which of the two
LinkPacket      equ 0x088498CC      ; (graphics, its commands, how many, layer)
SharpLimits     equ 0x0890A6D0      ; pointer per kind of weapon to [row]: s16 x 6, up to where a colour goes
WeaponSharpness equ 0x088FE19E      ; u8 in each 20 bytes: the row
HUNTERS_PTR     equ 0x098D4EC4
GetHunter       equ 0x088162A4      ; (hunters, place 0 to 3): or 0
SAVE_OWN_PLACE  equ 0x28            ; u8
SAVE_PLACE_USED equ 0x2C            ; u8, each 44 bytes
QUEST_PTR       equ 0x0897A6E4
QUEST_BREAKS    equ 0x140           ; bits, set by a monster when a part really breaks

HUD_HUNTER      equ 0x230
HUD_LAYER       equ 0x234           ; u8
HUD_TIME_LEFT   equ 0x248           ; frames, 30 a second
HUD_TIME_ALL    equ 0x24C
HUD_HIDDEN      equ 0x2AB           ; u8, the game's displays are off
HUD_FLAGS       equ 0x2B4           ; u32
HUD_SHOW_HELP   equ 4
UNIT_CLOCK      equ 0xB0            ; float, the frame of its movement, 60 a second; + 4: how many it goes on by, 2
UNIT_PLACE      equ 0x20E           ; u16, a hunter's place, 0 to 3
UNIT_CLASS      equ 0x2C8           ; u8, what it does: a kind of action,
UNIT_ACTION     equ 0x2C9           ; u8, the action
UNIT_MOVEMENT   equ 0x354           ; u16, the movement for it
UNIT_SAFE       equ 0x37E           ; u16, frames left in which nothing can hit it
; Where the three dodges have just set UNIT_SAFE to 6, in game_task.ovl, and what they call there
HOOK_DODGE_1    equ 0x098F39BC      ; the roll
HOOK_DODGE_2    equ 0x098F50F8
HOOK_DODGE_3    equ 0x098F8B90
DODGE_1_NEXT    equ 0x098DBA38
DODGE_2_NEXT    equ 0x098DA700
DODGE_3_NEXT    equ 0x088A91AC      ; (hunter, stamina)
HOOK_ATTACKS    equ 0x09A70700      ; jal AttackHits, in game_sub.ovl
HOOK_TOUCH_1    equ 0x09A70874      ; in it, jal AttackTouch1: does the attack touch the hunter's body?
HOOK_TOUCH_2    equ 0x09A70890      ; the same for attacks of another shape
AttackTouch1    equ 0x09A64E80
AttackTouch2    equ 0x09A64A40
AttackHits      equ 0x09A70720      ; (attack, who attacks, hunter), while the attack can hit
UNIT_ID         equ 0x210
UNIT_TYPE       equ 0x211           ; u8, 0 = hunter
UNIT_AREA       equ 0x2CA
UNIT_HP         equ 0x312
UNIT_PART_HITS  equ 0x3D4           ; s16 x 8, damage per part so far this frame
UNIT_DAMAGE_MUL equ 0x3A4           ; float
UNIT_MAX_HP     equ 0x43C
UNIT_ZONE_SET   equ 0x4A1           ; s8, which hitzone table is in use
UNIT_PART_LEVEL equ 0x4DC           ; s8 and u16 bits: extra part health in some quests
UNIT_PART_BONUS equ 0x586
UNIT_TAIL_IS_CUT equ 0x58D          ; s8
UNIT_HORNS_LOST equ 0x76A           ; u8, only Diablos and Monoblos
UNIT_HAS_CREST  equ 0x79B           ; u8, only Yian Kut-Ku (ears) and Gypceros
PART_ACTIVE     equ 0x590           ; 9 parts of 8 bytes: u8 in use,
PART_LEFT       equ 0x594           ;   s16 health left before the next flinch,
PART_COUNT      equ 0x596           ;   u8 times it ran out
TAIL_CUT_PART   equ 8               ; the part that only cutting damage to the tail wears down
UNIT_MINE       equ 0x748           ; u8, a monster: 1 = this device leads it
UNIT_LEADER     equ 0x749           ; u8, the place of the one who does
UNIT_FLAGS      equ 0x640           ; bits
UNIT_SHARED     equ 2               ; the game tells the others what it does
SMALL_SEEN      equ 0x40000000      ; ours, the game does not use it (small.asm)
UNIT_PENDING    equ 0x6F0           ; s16, steps until an action starts, 0 = none; two of them, 0x2C apart
UNIT_SPOT       equ 0x230           ; 3 floats
UNIT_MOVES      equ 0x2D0           ; u8: on the way to another area, and not put there yet
UNIT_TURN       equ 0x220           ; 3 words, 0x10000 = all around
UNIT_TARGET     equ 0x528           ; 3 bytes: kind, which, hunter
UNIT_SEED       equ 0x352           ; u16
UNIT_MOOD       equ 0x4D9
UNIT_4D6        equ 0x4D6
UNIT_430        equ 0x430
ACTION_DEAD     equ 5               ; UNIT_CLASS
MONSTER_SHARED  equ 0x099FF12C      ; u8 in each 400-byte record per ID: bit 0 = shared online. Only large ones have it
MONSTERS_PTR    equ 0x09A53FD0
MONSTERS_FIRST  equ 0x1660          ; the 20 pointers in there
QUEST_STEPS     equ 0x10            ; what is left of the time, 30 a second
ID_ELDER        equ 10
ID_ROCK         equ 29
ID_CART         equ 0x12                ; the cats' cart, which brings a hunter who fainted
InOnlinePlay    equ 0x098D5378      ; (*ONLINE_PTR)
HOOK_LEADER     equ 0x0990BC30      ; jal MonsterLeader, each step for each monster
MonsterLeader   equ 0x0990CC90      ; (unit): who leads it now
HOOK_MONSTER_SEND equ 0x09911000    ; jal SendInQuest, s4 = unit
SendInQuest     equ 0x0888C6F4      ; (8, kind, size, 0, message)
HOOK_LAST_HIT   equ 0x0990D5E0      ; jal OwnArea, s1 = unit without health: the game kills it only in the own area
OwnArea         equ 0x098D5AA0      ; (save)
MonsterApply    equ 0x099111F8      ; (unit, -, message)
MonsterParts    equ 0x09910828      ; (unit): bits of the broken parts
UNIT_STATUS_ON  equ 0x53E           ; u8, statuses in effect
HUNTER_WEAPON   equ 0x50A           ; u16, in WeaponSharpness
HUNTER_SHARP    equ 0x10F4          ; s16, then the weapon's maximum
HUNTER_SHARP_MAX equ 0x10F6
HUNTER_CUT      equ 0x10F1          ; u8, how much of the weapon is cutting
HUNTER_IMPACT   equ 0x10F2          ; u8, how much of it is impact

ATK_ELEMENT     equ 0x25            ; u8: 1 sleep 2 poison 4 paralysis 8 tranquilizer
                                    ;     10 fire 20 water 40 thunder 80 dragon
ATK_ELEMENT_VAL equ 0x26            ; u8
ATK_FLAGS       equ 0xC0            ; u16
ATK_IS_SHOT     equ 0x08
ATK_IS_MELEE    equ 0x40

FONT_X          equ 0x120           ; s16, then y
FONT_Y          equ 0x122
FONT_STYLE      equ 0x12C           ; u8 width, u8 height, u8 colour, u8 layer
FONT_LAYER      equ 0x12F
FONT_COUNTS     equ 0x134           ; u8 per layer, texts queued (128 at most)
FONT_LINE       equ 0x15F
FONT_PEN        equ 0x126           ; s16 x, y of the next letter
FONT_QUEUES     equ 0x140           ; per layer: s16 x, y, u8 w, h, colour, line, u16 letters pointer
FONT_NOW        equ 0x15D           ; u8, the layer being drawn
LetterWidth     equ 0x08874720      ; (font, letter): 1 if it is half as wide
DrawLetter      equ 0x08873900      ; (font, letter, LetterWidth, queued text): one packet at the pen
LetterStep      equ 0x08874E30      ; (font, letter, LetterWidth, w): u8 to the next
FONT_PALETTE    equ 0x168           ; RGBA per colour; 20-31 are unused by the game

; Text colours. 0-19 are the game's own; the others are set from CustomColours.
C_WHITE         equ 0
C_BLACK         equ 1
C_YELLOW        equ 5
C_GREY          equ 10
C_RED           equ 2
C_ORANGE        equ 11
C_GREEN         equ 3
C_SKY           equ 4
C_LIGHT         equ 9
C_CUSTOM        equ 20
C_POOR          equ 20
C_GOOD          equ 21
C_WEAK          equ 22
C_FIRE          equ 23
C_WATER         equ 24
C_THUNDER       equ 25
C_DRAGON        equ 26
C_SLEEP         equ 27
C_POISON        equ 28
C_PARALYSIS     equ 29
C_TRANQ         equ 30
C_PART          equ 31
CUSTOM_COLOURS  equ 12

; Quest counter (lobby_task.ovl). The Japanese version's Event page is still in the code,
; but its list never offers it.
LOBBY_BASE      equ 0x098D4F80
HOOK_EVENT_ROWS_1 equ 0x098EE7E8    ; jal CountStars, for the cursor's range
HOOK_EVENT_ROWS_2 equ 0x098EE810
HOOK_EVENT_DRAW equ 0x098F24DC      ; the end of the function that draws the list
EVENT_DRAW_DONE equ 0x098F24E4
HOOK_EVENT_LOAD equ 0x098EDFB0      ; jal: has the save with the downloaded quests been read?
HOOK_EVENT_SLOT equ 0x098EE000      ; jal: (page, slot) quest header or 0
EVENT_SLOTS     equ 0x098EE024      ; slti v0, s3, 3
HOOK_EVENT_FIND equ 0x098EF190      ; (page, quest ID): quest header or 0
CountStars      equ 0x098EE850      ; (page): the quest levels it lists
DrawTexture     equ 0x08831510      ; (textures, x, y, w, h, id)
DrawTextureTint equ 0x08831760      ; (textures, x, y, r, g, b, a, id)
CentreText      equ 0x08847488      ; (texts, text, x, size): the x to start at
DrawTextShadow  equ 0x08871DCC      ; (font, x, y, 1, colour, text)
HUD_PTR         equ 0x08923A8C
TEXTS_PTR       equ 0x08923AC0
PAGE_CURSOR     equ 0x62            ; s16
PAGE_KIND       equ 0x69            ; s8: 0 village, 1 and 2 the Gathering Hall's girls, 3 events
PAGE_SLOT       equ 0x7C            ; the slot of the quest shown

; The end of a quest, and the screen after it
QuestEnded      equ 0x08859FA8      ; (quest, 1): 0 while it goes on
ResultLine      equ 0x08863C00      ; (screen, y, text): in the middle
HOOK_MONEY_1    equ 0x08861C84      ; jal ResultLine, for "Current Money", on both screens with the reward
HOOK_MONEY_2    equ 0x08862420

; The item box (lobby_task.ovl)
SAVE_BOX        equ 0x49A8          ; BOX_MOST places: u16 item, s16 how many. See boxes.asm
SAVE_POUCH      equ 0xEE0           ; 20 of them
BoxSlots        equ 0x0884621C      ; (save): 300, 400 or 500, of items and of equipment
BOX_MOST        equ 500
OLD_PLACES      equ 300             ; as many as the unmodded game has
MORE_PLACES     equ (BOX_MOST - OLD_PLACES)
SAVE_SLOT       equ 0x288           ; from here the save is a character, as in the file
BOX_FROM_SLOT   equ (SAVE_BOX - SAVE_SLOT)
SLOT_NAME       equ 0x1C            ; from SAVE_SLOT, in memory and in the file
SLOT_ITEMS      equ 0x780           ; the items in the file; in memory equipment from place 300
SLOT_MORE       equ 0x46A0          ; in the file: BOX_MARK with the name, then the other places
SLOT_MORE_GEAR  equ (SLOT_MORE + 4)
SLOT_MORE_ITEMS equ (SLOT_MORE_GEAR + MORE_PLACES*6)
BOX_MARK        equ 0x3158424D
HOOK_PAGES      equ 0x08846210      ; addiu: 1 page without the books
HOOK_SLOTS      equ 0x08846230      ; addiu: the same
HOOK_LAST_PAGE  equ 0x0884629C      ; andi: a0 = the last page when turning them, 0 without the books
HOOK_SAVE_1     equ 0x0889B960      ; jal CopyBytes, of a character to the file
HOOK_SAVE_2     equ 0x0889C3D4
HOOK_LOAD_1     equ 0x0889CDE8      ; jal CopyBytes, of a character from the file
HOOK_LOAD_2     equ 0x0889D028
HOOK_CLEAR      equ 0x08845230      ; jal ClearBytes, of the character when the game starts
HOOK_NEW        equ 0x08848E74      ; jr ra, of a function that only a new character needs
HOOK_HUD_1      equ 0x0887BF4C      ; lui, ori, addu: a0 = the HUD object
HOOK_HUD_2      equ 0x0887CD3C      ; lui, ori, jal, addu
HudSetup        equ 0x08818F40      ; (hud)
HUD_SIZE        equ 0xA08
HOOK_SORT       equ 0x0992AD34      ; jal ClearBytes
SORT_LIST       equ 0x64
HOOK_TREASURE   equ 0x09908E80      ; jal IsOnline, when Treshi is asked for a quest
GetItemName     equ 0x08846554      ; (texts, item)
PouchToHunter   equ 0x088AA8FC      ; (hunter): from the save
CountHunterItems equ 0x088AA914     ; (hunter)
ItemData        equ 0x0890B454      ; 20 bytes per item
ITEM_STACK      equ 3               ; u8, the most in one place
ITEMS           equ 670
BOX_MENU        equ 0x09939738      ; its window, in the format of OptionsWindow
BOX_KEYS_Y      equ 0x2A            ; from BOX_MENU: s16, where the strip with Rotate and Menu OFF is
BOX_MENU_ROWS   equ 0x09935398      ; u16 text ids
TEXT_SETS       equ 0x7FF0          ; not one of the game's
TEXT_BOX_COMBINE equ 0x7FF1
HOOK_BOX_MENU   equ 0x09925190      ; jal MoveRow
HOOK_BOX_INPUT  equ 0x099252BC      ; what follows if the row is none of the five; s2 = menu, s0 = buttons
BOX_INPUT_DONE  equ 0x0992530C
HOOK_BOX_DRAW   equ 0x0992929C      ; the same
BOX_DRAW_DONE   equ 0x099292EC
HOOK_BOX_TEXT   equ 0x08833C60      ; jal GetLobbyText, for the rows of a window
SOUND_TAB       equ 0x11
SOUND_OK        equ 0x13
SOUND_BACK      equ 0x14
SOUND_NO        equ 0x15
SOUND_ITEM      equ 0x2C
STAR_LAYOUTS    equ 0x099331A0      ; 72 bytes per PAGE_KIND: 6 x (s16 x, y, w, h, s32 step)
QUEST_ID        equ 0x1E            ; u16 in a quest's header

; The drop list
HOOK_PAGE_INPUT equ 0x098ED838      ; jal QuestPageInput
QuestPageInput  equ 0x098EF2A8      ; (page): 0 accepted, 2 nothing, 3 back
HOOK_PAGE_DRAW  equ 0x098EE0DC      ; jal DrawQuestPage
DrawQuestPage   equ 0x098F1D98      ; (page)
PAGE_QUEST      equ 0x58            ; u16, the ID of the quest shown
PAGE_STEP       equ 0x67            ; s8: 0 opening, 1 open, 2 a message over it
GetButtons      equ 0x08845468      ; (save): pressed, and up to right again while held
HOOK_TOWN_MOVE  equ 0x08837F10      ; jal MenuMove
HOOK_QUEST_MOVE equ 0x0882561C      ; jal MenuMove
HOOK_TOWN_BOX   equ 0x08837C00      ; jal DrawMenuBox
HOOK_QUEST_BOX  equ 0x0881D340      ; jal DrawMenuBox
HOOK_TOWN_HUD   equ 0x08819A14      ; jal DrawTownHud
MenuMove        equ 0x088257F8      ; (hud, where the row is, buttons, rows)
DrawMenuBox     equ 0x088338E4      ; (hud, window, title, row, 0xFF, ...)
DrawTownHud     equ 0x088376DC      ; (hud)
MENU_WINDOW_TOWN  equ 0x088F1FF0    ; u16 x, y, w, h; letters; +0xC u16 text x, y, step, rows; +0x1C the bar, +0x24 the title
MENU_WINDOW_QUEST equ 0x088EFDC0
MENU_ARROW_TOWN   equ 0x088F2018    ; s16 x, y, w
MENU_ARROW_QUEST  equ 0x088EFDB8
MW_TEXT_X       equ 0x0C
MW_TEXT_Y       equ 0x0E
MW_STEP         equ 0x10
MW_ROWS         equ 0x12
HUD_TOWN_ROW    equ 0x9A2           ; u8, 0 to 11
HUD_QUEST_ROW   equ 0x26D
SetFontColour   equ 0x08871760      ; (font, colour)
DrawFontText    equ 0x08871B50      ; (font, x, y, format, ...)
HOOK_QUEST_MENU equ 0x08819858      ; jal QuestMenuInput
QuestMenuInput  equ 0x088255E4      ; (hud, buttons)
HUD_MENU        equ 0x22D           ; u8, 1 = the START menu is open in a quest
HUD_MENU_DEPTH  equ 0x26C           ; u8, 0 = its list
QUEST_FILE      equ 0x08973AD0      ; the file of the quest that was accepted
QUEST_FILE_PTR  equ 0x64            ; in the quest
QUEST_MOST      equ 0x6800
FILE_PLACES     equ 0x20            ; per room: gathering places, or 0. 24 bytes each: float x, y, z, how near,
                                    ; u16 drop table, u16 uses, u16 kind (3 mining, 4 bugs), u16 0; ends with -1.0
FILE_PLACE      equ 0x50            ; the map
MapRooms        equ 0x09ACF970      ; per map: how many areas, pointer to their rooms; the first is the camp
PLACE_ENDLESS   equ 255
FILE_REWARDS    equ 0x0C            ; offsets in it: list of u16 when, u16 0, u32 table
FILE_SMALL      equ 0x14            ; list of areas: u32 area, u32 0, u32, u32 monsters
FILE_LARGE      equ 0x18            ; u32 x 3, u32 monsters
FILE_LEVEL      equ 0x36            ; u8, which tables its monsters use
SPAWN_SIZE      equ 60              ; a monster of the lists: u32 ID, ...
DROP_LAST_ID    equ 50
DropTables      equ 0x09ACD5B0      ; pointers to pairs of u16 chance, item
MonsterCarves   equ 0x09ACF0F8      ; by level, by ID: u16 table, u8 carves, ... of 12 bytes; body, tail

; gather.asm
QUEST_PTR_      equ 0x0897A6E4
QUEST_BASE      equ 0x68            ; added to the offsets in its file,
QUEST_PLACES    equ 0x90            ; as in this one: FILE_PLACES
PLACE_TABLE     equ 16
PLACE_USES      equ 18
UNIT_TOWN_SPOT  equ PLAYER_SPOT
FARM_SPOT_FIRST equ 13              ; kinds of its places: ore, bugs, mushrooms, honey, fishing, crops
SAVE_HARVEST    equ 0x4736          ; u16 items, 0 = taken: 3*4 ores, 3*4 bugs, 18 mushrooms, 5 honey, then the crops
PLACE_KIND      equ 20
PLACE_SIZE      equ 24
CARCASSES       equ 0x098D4E60      ; pointer; from +4 on 20 of 28 bytes: float x, y, z, how near, u16 what (0xFFFF none), ... u8 area
CARCASS_AREA    equ 0x18
FindRoomPlace   equ 0x088A9038      ; (hunter, out x y z, out u16 angle, out u8): v0 = the kind of the room's own place there, or 0
MAP_ORIGINS     equ 0x08919C74      ; per room 32 bytes: float x, z of its corner on the map, ...
HOOK_MAP_SPOTS  equ 0x0881F4B8      ; in DrawMap: jal, which gives the map's number
HOOK_ZOOM_SPOTS equ 0x0881FE88      ; the same in the zoomed map
SAVE_MAP        equ 0x499A          ; u8
HUD_MAP_SCALE   equ 0x258           ; 2 floats
HasMap          equ 0x0882D4B4      ; (hud, hunter): v0 = 1, or only the piece around the hunter is drawn
UNIT_ON_MAP     equ 0x290           ; floats x, y, z
UNIT_CLOCK_STEP equ 0xB4            ; float
UNIT_ACTION_KIND equ 0x2C8
UNIT_PHASE      equ 0x1F5           ; u8 of an action
SetTexture      equ 0x08835670      ; (hud, two numbers of a sprite's entry)
SPRITES         equ 0x088F0B80      ; 12 bytes: s16 x, y, w, h, u16 texture, u16
LIST_NEXT       equ 0x198           ; + 0x80000: where the next word goes

; play.asm
HOOK_GATHER     equ 0x098FA2BC      ; jal CirclePressed (game_task.ovl)
CirclePressed   equ 0x098F1508      ; (hunter, buttons)
HUNTER_HELD     equ 0x4A0           ; buttons, and those just pressed at 0x4A4
HOOK_SUPPLY     equ 0x0882CF08      ; jal StartSupply
StartSupply     equ 0x0882CECC      ; (?, hunter)
HUNTER_WAIT     equ 0x53E           ; u8 frames
HOOK_CARVE      equ 0x0885A864      ; jal GetText
QUEST_PHASE     equ 0x00            ; u8: 0 while it goes on, then the steps of its end
QUEST_TIMER     equ 0x10            ; s32 frames until the end
GOAL_HUNT       equ 2               ; the kind of a goal: slay or repel a monster
CARVE_FRAMES    equ 2250            ; 75 seconds; the game gives 1800
HOOK_CAMERA     equ 0x08816218      ; li v1, 3; sb v1, CAMERA_HEIGHT(s0)
CAMERA_HEIGHT   equ 0x14
HOOK_CAMERA_PLACE equ 0x0886B110    ; lbu v1, 0x2CB(s3); li v0, 3. s4 = camera
CAMERA_TABLE    equ 0x6C            ; of s4 there
CAMERA_ENTRY    equ 0x70
CAMERA_ENTRIES  equ 0xC0            ; bytes, 32 each
HOOK_TURN       equ 0x0886AE14      ; jal CameraWay, then li v1, -0x47E and li v1, 0x47E
CameraWay       equ 0x088193A4
HOOK_BUTTONS    equ 0x088AC150      ; jal GiveButtons, once a step
HUNTER_DECIDED  equ 0x1100          ; 1 circle, 2 triangle, 3 both, for this step
HUNTER_WAITS    equ 0x1108          ; 1: a press waits for the other button,
HUNTER_WAITED   equ 0x110C          ; this one
GiveButtons     equ 0x088A7F28      ; (hunter): from the pad to HUNTER_HELD
HOOK_ANGLE_1    equ 0x08816038      ; v0 = a float: the angle, in radians
HOOK_ANGLE_2    equ 0x088161D4
HOOK_ANGLE_3    equ 0x088162E8
HOOK_ANGLE_4    equ 0x0886AD48      ; and another if the camera is at the top
HOOK_ANGLE_5    equ 0x0886D2D8
HOOK_MAP        equ 0x0881D618      ; jal DrawMap
DrawMap         equ 0x0881EF34      ; (hud, x, y, 1; f12 = size)
ATTACK_FACTORS  equ 0x088F1D1C      ; u32 percent for each kind of weapon
HOOK_ATTACK_1   equ 0x088285C0      ; jal DrawText: a bowgun in a window
HOOK_ATTACK_2   equ 0x08828968      ; another weapon
HOOK_ATTACK_3   equ 0x08824760      ; the hunter's status
HOOK_ATTACK_4   equ 0x0992E720      ; the same in towns (lobby_task.ovl)
STATUS_LAYOUT   equ 0x088F0156      ; u16 x of the resistances' names
CARD_LAYOUT     equ 0x09939A58      ; u16 the same, from the left column (lobby_task.ovl)
HOOK_LINK       equ 0x08848DD4      ; jr ra
SAVE_LINK       equ 0x4728          ; bits
LINK_GIFT       equ 0x2
LINK_GEAR_1     equ 0x20
LINK_GEAR_2     equ 0x40
LINK_GEAR_3     equ 0x80
LINK_FARM       equ 0x700
LINK_COOK       equ 0x800
LINK_SHOP       equ 0x1000
SAVE_LINKS      equ 0x4724          ; how many links there were
QuestDone       equ 0x088456A0      ; (save, quest ID)
QUEST_GEAR_2    equ 10501           ; Horn of the Monoblos
QUEST_GEAR_3    equ 3002            ; A Giant Dragon Invades!
RANDOM_PTR      equ 0x0897AB40
Random          equ 0x08870F00      ; (*RANDOM_PTR, 1): u16
; The smith (lobby_task.ovl), and its card (BOOT.BIN)
HOOK_MAKE_INPUT equ 0x0990169C      ; jal MakeListInput
HOOK_UPGRADE_INPUT equ 0x09901774   ; jal UpgradeListInput
MakeListInput   equ 0x099024A0      ; (menu): 0 chosen, 2 nothing, 3 back
UpgradeListInput equ 0x099033E8
; Frames and pictures (smooth.asm)
HOOK_PIC_SHOW equ 0x08849350      ; jal ShowPicture
HOOK_PIC_CLEAR equ 0x08849464      ; jal GeListEnQueue
HOOK_PIC_START equ 0x08849374      ; jal StartList
HOOK_PIC_FINISH equ 0x088499BC      ; in the function called when a list is finished
HOOK_PIC_REFRESH equ 0x088493A0      ; the handler of the refresh interrupt
SMOOTH_REFRESH_DONE equ 0x088493A8
GFX_PTR         equ 0x0897A2D0
GFX_LIST        equ 4               ; the list that is being filled, 0 or 1
GFX_END         equ 0x80198         ; behind both lists
GFX_MOVIE       equ 0x801A0         ; u8, 1 = a movie is on the screen
; The game numbers what it sends to a hall, and drops what has a lower number than the last from that hunter. On entering a hall
; it cleared its own number, so who came back at once was not heard for minutes: alone in the hall, no quests, nobody lets them in.
NUMBER_CLEAR    equ 0x0888E468          ; the table of hunters, whose first is our own: addiu a0
NUMBER_SIZE     equ 0x0888E474          ; addiu a2
NUMBER_START    equ 0x0888E4B4          ; the number becomes 1
OwnNumber       equ 0x0986DBA4
HOOK_WINDOW_1   equ 0x0888D30C      ; jal UpdateNetWindow
HOOK_WINDOW_2   equ 0x0888D39C      ; jal UpdateNetWindow
HOOK_WINDOW_3   equ 0x0889E454      ; jal UpdateSaveWindow
HOOK_WINDOW_4   equ 0x0889E4D4      ; jal UpdateMessageWindow
HOOK_WINDOW_5   equ 0x08858624      ; jal UpdateKeyboardWindow
UpdateNetWindow equ 0x088B07DC      ; sceUtilityNetconfUpdate
UpdateSaveWindow equ 0x088B07FC     ; sceUtilitySavedataUpdate
UpdateMessageWindow equ 0x088B07E4  ; sceUtilityMsgDialogUpdate
UpdateKeyboardWindow equ 0x088B07A4 ; sceUtilityOskUpdate
CLEAR_LISTS     equ 0x0890AFFC      ; choose and clear a picture buffer; 48 bytes each
FRAME_DONE      equ 0x0897A2D5      ; u8, 1 = the graphics chip has finished
REFRESHES       equ 0x0897A2D8      ; since the last frame
ShowPicture     equ 0x088494AC      ; (object): the buffer of its list
StartList       equ 0x08849978      ; (object): draws the finished list, FRAME_DONE afterwards
GeListEnQueue   equ 0x088B0304      ; (list, stall, callback, options)

; A matrix: 64 bytes
M_KEY           equ 0               ; what is drawn next: the same thing has the same one in every frame
M_AT            equ 4               ; where the 12 numbers are in the list
M_COMMAND       equ 8               ; the command that starts the matrix
M_CHANGED       equ 12              ; 1 = the list has the one in between
M_NUMBERS       equ 16              ; 12 commands with a float's upper 24 bits
M_SIZE          equ 64
MATRICES_MOST   equ 2000
; A flat piece: 64 bytes
PIECE_KEY equ 0               ; kind of corners, shape and number of corners
PIECE_TEXTURE equ 4
PIECE_PART_1 equ 8               ; which part of the texture: at the first corner
PIECE_PART_2 equ 12              ; and at the last
PIECE_AT equ 16              ; the first place in the list
PIECE_STEP equ 20              ; u8 bytes from corner to corner
PIECE_FLOATS equ 22              ; u8, 1 = places are floats, 0 = s16
PIECE_CORNERS equ 23              ; u8
PIECE_MATCH equ 24              ; the same piece of the last frame, or 0
PIECE_MOVED equ 28              ; s16 x, y of its first corner since then
PIECE_PLACES equ 32              ; 4 times float x, y
PIECE_SIZE equ 64
FLAT_MOST       equ 1500
FLAT_CORNERS    equ 4               ; pieces with more are left alone
FLAT_WINDOW     equ 24
CHANGES_MOST    equ 4000            ; of 16 bytes: where, u32 floats, x, y
; Something in the world, to find it again: 48 bytes
W_RECORD        equ 0
W_KEY           equ 4
W_LENGTH        equ 8               ; float, its size
W_PLACE         equ 12              ; 3 floats, from the camera
W_MOVED         equ 24              ; 3 floats, after the camera's way
W_SIZE          equ 48
WORLD_MOST      equ 250
BONE_BUCKETS    equ 256             ; bones of the last frame, by what is drawn with them
BONE_NEAR       equ 40.0            ; a step of a frame: nobody else with the same model is that near
REST_LEAST      equ 2               ; frames without it after one that took too long
REST_MOST       equ 90
REST_FORGET     equ 120             ; after so many frames in time the next rest is a short one again
REST_WINDOW     equ 4

HOOK_SMITH_END  equ 0x0883AE50      ; lw ra, 0x0C(sp), at the end of the function that draws the card
HOOK_BUY_INPUT  equ 0x098FF9BC      ; jal BuyListInput, in the shop for ready-made equipment
BuyListInput    equ 0x09900770
HOOK_PAD        equ 0x088589F8      ; jal ReadPad, with room for one sample
ReadPad         equ 0x088B02B4      ; sceCtrlReadBufferPositive (samples of 16 bytes, how many)
HOOK_PICTURE    equ 0x08872900      ; jal AddPicture, in DrawTextCodes: s3 = the text behind it, fp = its own place
AddPicture      equ 0x08874DC4      ; (font, x, y, size, colour, which)
HOOK_SAVE_OPENS_1 equ 0x0889E0A0    ; jal StartSaveWindow
HOOK_SAVE_OPENS_2 equ 0x0889E214
HOOK_MESSAGE_OPENS_1 equ 0x0889E2A8 ; jal StartMessageWindow
HOOK_MESSAGE_OPENS_2 equ 0x0889E3C4
HOOK_KEYBOARD_OPENS equ 0x088586D8  ; jal StartKeyboardWindow
HOOK_NET_OPENS  equ 0x0888D2B8      ; jal StartNetWindow
StartMessageWindow equ 0x088B0794   ; sceUtilityMsgDialogInitStart: (what it shall be), +8 = 1 if X confirms
StartNetWindow  equ 0x088B07AC      ; sceUtilityNetconfInitStart
StartSaveWindow equ 0x088B07B4      ; sceUtilitySavedataInitStart
StartKeyboardWindow equ 0x088B080C  ; sceUtilityOskInitStart
PAD_HELD        equ 0x0897A6B4      ; u32: held in the last frame, the stick as directions above bit 16
GetPieceName    equ 0x0884DB44      ; (?, kind, ID)
GetPiecePrice   equ 0x0884DD44      ; (?, kind, ID): the smith takes half
CREATE_WEAPON   equ 0x088FA44C      ; 24 bytes: u8 kind, 1, u16 ID, 4 x (u16 item, how many); ends with 0xFF
CREATE_ARMOR    equ 0x088F2604
UPGRADES        equ 0x088FB874      ; 24 bytes per melee weapon: 3 x (u16 item, how many), what it can become
SAVE_GEAR       equ 0x300           ; the equipment box: 500 places of u8, u8 kind, u16 ID, u16
SAVE_FEMALE     equ 0x289           ; u8
HUNTER_ITEMS    equ 0x5AA           ; the pouch in quests, as SAVE_POUCH
ARMOR_SIZE      equ 28
ARMOR_USE       equ 2               ; u8: 1 male, 2 female, 4 melee weapons, 8 bowguns
ARMOR_RARITY    equ 3               ; u8, less 1
ARMOR_DEFENSE   equ 8               ; u8
ARMOR_SKILLS    equ 16              ; 5 x (u8 tree, s8 points)
SKILL_TREES     equ 0x0891DAC0      ; 16 bytes: u16 tree, 6 x (s8 points, u8 skill)
TEXT_SKILLS     equ 752
TREE_TORSO_INC  equ 43              ; the chest's points count once more
DcacheWritebackAll equ 0x088B01E4
CreateThread    equ 0x088B0154      ; (name, code, priority, stack, 0, 0)
StartThread     equ 0x088B0104      ; (thread, 0, 0)
DelayThread     equ 0x088B01D4      ; (microseconds)
HOOK_FILES      equ 0x08844958      ; the jump to QueueFrame, once per frame for the queue of files to read
HOOK_VIEW       equ 0x0886B6C8      ; the camera looks for bodies in its way
CameraBodies    equ 0x09A63FE0      ; (, its place): reads MONSTERS_PTR, also where there is none
QueueFrame      equ 0x08899528      ; (queue): one step, and the disc sign
QueueStep       equ 0x08844960      ; (queue): one step of the file that is next
QUEUE_NEXT      equ 0x504           ; u32 which of the 64 entries is next
QUEUE_STEP      equ 0x50C           ; u32 0 = nothing begun
QUEUE_FIRST     equ 4               ; the entries: u16 1 = to read, u16 file, u32 to, s32 bytes, u32 from, u8
QUEUE_ENTRY     equ 20
SystemTimeLow   equ 0x088B0124      ; microseconds
AdhocInit       equ 0x088B0564
AdhocTerm       equ 0x088B053C
GetLocalAddress equ 0x088B0664      ; (room for the network address)
PdpCreate       equ 0x088B0514      ; (own address, port, room, 0): the channel, or below 0
PdpDelete       equ 0x088B051C      ; (channel, 0)
PdpSend         equ 0x088B0544      ; (channel, address, port, data, length, 0, 1 = do not wait)
PtpSend         equ 0x088B050C      ; (channel, data, *length, 0, 1)
PtpRecv         equ 0x088B052C      ; (channel, room, *length in and out, 0, 1)
HOOK_PTP_SEND   equ 0x0888C018      ; the only calls of the game that send and receive
HOOK_PTP_RECV   equ 0x0888BF54
HOOK_PDP_SEND   equ 0x0888C23C
HOOK_PDP_RECV   equ 0x0888C194
PtpAccept       equ 0x088B0534      ; (channel, room for the address, room for the port, 0, 1)
HOOK_PTP_ACCEPT equ 0x0888BBA0
PdpRecv         equ 0x088B0554      ; (channel, address, port, room, length in and out, 0, 1 = do not wait)
HOOK_BROKE_OFF  equ 0x0888CDCC      ; jal AddMessage, "broke off from the group!"
HOOK_GONE       equ 0x08889B68      ; jal LinkGone, with each word of another hunter
LinkGone        equ 0x0888977C      ; (link, what the other thinks of each place): who is gone there is gone here too
LinkPeer        equ 0x088896C0      ; (link, place, state)
HOOK_ADHOC_INIT equ 0x0888D538      ; jal AdhocInit
HOOK_ADHOC_TERM equ 0x0888D8B8      ; jal AdhocTerm
HOOK_PARTY      equ 0x08819B74      ; jal DrawPartyRows, the delay slot sets a0 = hud
DrawPartyRows   equ 0x0881B21C
PARTY_ROW_X     equ 0x088EFB64      ; s16, where the rows of the party start
HOOK_HALL_WINDOW equ 0x0883A884     ; jal DrawHallWindow, the delay slot sets t1
DrawHallWindow  equ 0x088338E4      ; (hud, layout: u16 x, y, width, height, ...)
HOOK_HALL_ROW_1 equ 0x0883A8DC      ; jal DrawHallRow for our own name, the delay slot sets t0
HOOK_HALL_ROW_2 equ 0x0883A960      ; and for the others, the delay slot finishes a2
DrawHallRow     equ 0x08841C4C      ; (hud, x, y, member, t0)
IcacheInvalidateAll equ 0x088B01F4
PROGRAM_SIZE    equ 0x088032B4      ; in the head of the file: how much memory the game's program asks for
PROGRAM_START   equ 0x08804000
EXTRA_START     equ 0x09AF8980      ; where the game's program ended. From here on it is ours, as we ask for more
GAPS            equ 0x088B6FB4      ; the first gap of the table of letters (settings_texts.asm), one every 512 bytes
GAP_SIZE        equ 320

; Quick combine (combine.asm)
HOOK_BAR_STEP   equ 0x098D9B30      ; jal BarStep, the delay slot sets a0 (game_task.ovl)
HOOK_BAR_PLACE_1 equ 0x08819598     ; jal to what gives HUNTER_ITEM_PLACE, in the step that starts the bar's slide
HOOK_BAR_PLACE_2 equ 0x088195AC
HOOK_BAR_PLACE_3 equ 0x088195B8
HOOK_BAR_USABLE equ 0x088195C8      ; jal BarUsable
HOOK_BAR_DRAW   equ 0x08819E9C      ; jal BarDraw, the delay slot sets a0
HOOK_BAR_NAME_1 equ 0x0881D83C      ; jal GetItemName
HOOK_BAR_NAME_2 equ 0x0881D88C
BarStep         equ 0x098DD690      ; (hunter): the item bar opens, moves and closes
BarUsable       equ 0x0882D128      ; (hud, hunter, place): 1 if the item there can be used
BarDraw         equ 0x0881D688      ; (hud): the item bar, open or closed
HUD_BAR_PLACE   equ 0x284           ; u16, the place shown last: the bar slides when it changes
HUD_BAR_SLIDE   equ 0x282           ; u8 frames left of the slide, and 1 or -1 for its way
HUD_BAR_WAY     equ 0x283
SOUND_BAR       equ 0x12
HUNTER_KIND     equ 0x210           ; u8, 1 and 5 = bowguns
HUNTER_RAW      equ 0x4AC           ; buttons held, pressed, let go, also while the bar keeps them from the hunter
HUNTER_BARS     equ 0x5FC           ; u32 flags
BAR_ITEMS       equ 1               ; the item bar is open
BAR_FORCED      equ 0x8000          ; it has to close
HUNTER_ITEM_PLACE equ 0x62E         ; u16
BUTTON_SPRITES  equ 0x088F0DD8          ; O and X in the table of the sprites (0x088F0B80, 12 bytes each: place, size, page)
DrawSprite      equ 0x088310D4      ; (hud, x, y, sprite), in its own size
DrawHudBox      equ 0x08832B4C      ; (hud, x, y, w, h, t1 = alpha)
BAR_SLOT_SPRITE equ 0x9B            ; 32 pixels, the icons in it 24
ICON_SPRITES    equ 0x4A            ; the first
ICON_RAW_SPRITE equ 0x84            ; the lines around what can be eaten raw
ICON_TINTS      equ 0x088F1CA8      ; u8 red, green, blue, 0
DrawSpriteTint  equ 0x088318A4      ; (hud, x, y, w, h, red, green, blue; sprite on the stack)
DrawItemIcon    equ 0x08832F7C      ; (hud, item, x, y, w, h, t2 = way it slides)
BAR_NUMBER      equ 0x088EFC58      ; "%d"
BAR_NUMBER_X    equ 0x088EFE08      ; s16
BAR_NUMBER_Y    equ 0x088EFE0A
BAR_NAME_Y      equ 0x088EFE06
BAR_PLACES      equ 0x088EFE3C      ; 38 of s16: where the parts of the open bar are
HUD_AMMO_SLIDE  equ 0x286           ; u8, as HUD_BAR_SLIDE
AddMessage      equ 0x088349F0      ; (hud, 1, kind, item): kind 0 = obtained
ITEM_RECORDS    equ 0x0890B454
ITEM_SIZE       equ 20
ITEM_USABLE     equ 1               ; u8, 1 = stands in the item bar
ITEM_CARRY      equ 3               ; u8
ITEM_FLAGS      equ 4
ITEM_ICON       equ 5
ITEM_TINT       equ 6
ChangeItem      equ 0x088A9664      ; (hunter, item, how many more): also in the save's pouch
RoomFor         equ 0x088A8800      ; (hunter, item): how many more fit, -1 without a free place
RECIPE_ORDER    equ 0x0890F1B4      ; u16 item, u16 item, as the game lists them
RECIPES         equ 124
RECIPE_RESULT   equ 2               ; u16
FindCombination equ 0x0884CEC0      ; (pouch, item, item): 0 if there is none or a skill is missing
IsRecipeKnown   equ 0x0884CF98      ; (pouch, recipe): made before
CombineChance   equ 0x0884D3C4      ; (pouch, item, item, 0): of 100, with books and skills. 1 instead of 0: 100
RECIPE_AMOUNT   equ 5               ; u8, a row of the amounts,
RECIPE_MOST     equ 0x0890F3E0      ; and the most of each row: what the skill makes
LearnRecipe     equ 0x0884D5F8      ; (pouch, recipe)
CombineItems    equ 0x0884D07C      ; (pouch, u8 *how many, hunter, item, item, 0): takes both, v0 = result or -1
ITEM_SOUNDS_PTR equ 0x0897A72C
ItemSound       equ 0x0886A100      ; (sounds, item): it was obtained
WorldSound      equ 0x08869EC8      ; (sounds, id)
SOUND_COMBINE_FAIL equ 0x165B
