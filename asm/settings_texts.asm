; The texts of the options. They are in gaps of the game's table of letters: rows of 256 with 94 letters,
; so 324 bytes behind each are unused (LetterOf in fixes.asm answers for those codes). Each .area is one gap;
; the assembler stops if it is too full. The next gaps, up to number 82, are free.
; Names: 22 letters at most, options 13. Help: 2 lines of 46, with a 10 between them.
; ~B and a number is a button: 00 circle, 01 cross, 02 triangle, 03 square, 04 L, 05 R.
.org GAPS + 0*512
.area GAP_SIZE
ModName:        .asciiz "MHF1X Options"
ModHelp:        .ascii "Set up the MHF1X mod and the", 10, "game's own options.", 0
TextL:          .asciiz "~B04"
TextR:          .asciiz "~B05"
TextKeys:       .asciiz "~B04~B05 Tab   ~B01 Change   ~B00 Back"
TabHud:         .asciiz "HUD"
TabHunt:        .asciiz "Hunt"
TabGame:        .asciiz "Game"
TabTown:        .asciiz "Town"
SetHp:          .asciiz "Monster HP"
SetHpHelp:      .ascii "Show the name, HP and HP bar of large", 10, "monsters.", 0
SetStatus:      .asciiz "Ailments"
SetStatusHelp:  .ascii "Show how close a monster is to poison,", 10, "paralysis or sleep.", 0
SetParts:       .asciiz "Breakable parts"
.endarea
.org GAPS + 1*512
.area GAP_SIZE
SetPartsHelp:   .ascii "Show the damage that parts still need", 10, "before they break.", 0
SetDamage:      .asciiz "Damage numbers"
SetDamageHelp:  .asciiz "Show the damage of each hit."
SetBuildup:     .asciiz "Ailment numbers"
SetBuildupHelp: .ascii "Show the poison, paralysis or sleep that", 10, "each hit adds.", 0
SetBacking:     .asciiz "Panel background"
SetBackingHelp: .asciiz "How dark it is behind the monster panel."
SetGameHud:     .asciiz "Status Display"
SetGameHudHelp: .asciiz "Show the game's own displays in quests."
SetMap:         .asciiz "Map Display"
.endarea
.org GAPS + 2*512
.area GAP_SIZE
SetMapHelp:     .ascii "Show the map in quests. It needs the", 10, "Status Display.", 0
SetTargeting:   .asciiz "Targeting"
SetTargetingHelp: .asciiz "The direction of the aiming controls."
SetCamera:      .asciiz "Camera Type"
SetCameraHelp:  .asciiz "The game's two ways to move the camera."
SetCameraDir:   .asciiz "Camera Settings"
SetCameraDirHelp: .asciiz "The direction of the camera controls."
SetHall:        .asciiz "Online Gathering Hall"
SetHallHelp:    .ascii "Auto: the game picks the online hall.", 10, "Manual: halls, worlds and servers.", 0
.endarea
.org GAPS + 3*512
.area GAP_SIZE
SetMeal:        .asciiz "Meal Forecast"
SetMealHelp:    .ascii "Show the effect of a meal and the chance", 10, "of Felyne skills while you order.", 0
SetCats:        .asciiz "Felyne Skills"
SetCatsHelp:    .ascii "Show the skills of each cat, at the lady", 10, "who hires them and in the kitchen.", 0
SetSpots:       .asciiz "Item Box and Kitchen"
SetSpotsHelp:   .ascii "An item box by the elder, and one with", 10, "a kitchen in the Gathering Hall.", 0
SetParty:       .asciiz "Party Health"
.endarea
.org GAPS + 4*512
.area GAP_SIZE
SetPartyHelp:   .ascii "Show the health of the other hunters", 10, "next to their names.", 0
SetDrops:       .asciiz "Drop List"
SetDropsHelp:   .ascii "~B02 at a quest or in START: what it gives.", 10, "Also at the smith, and ~B03: a wishlist.", 0
SetSharp:       .asciiz "Sharpness Bar"
SetSharpHelp:   .ascii "A line in the blade that shortens with", 10, "each hit, until its color drops.", 0
SetQuestTime:   .asciiz "Quest Time"
SetQuestTimeHelp: .ascii "Show how long the quest took, under", 10, "the reward at its end.", 0
SetSets:        .asciiz "Item Sets"
.endarea
.org GAPS + 5*512
.area GAP_SIZE
SetSetsHelp:    .ascii "Five sets for your pouch, in the menu", 10, "of the item box.", 0
SetTreasure:    .asciiz "Treasure Hunts"
SetTreasureHelp: .ascii "Treshi in the Gathering Hall offers", 10, "treasure hunts offline too.", 0
SetFarm:        .asciiz "Farm Menu"
SetFarmHelp:    .ascii "A box at the farm and in the Gathering", 10, "Hall: harvest, plant and fertilize.", 0
SetGather:      .asciiz "Hold to Gather"
SetGatherHelp:  .ascii "Hold ~B00 to keep gathering or carving", 10, "instead of pressing it for each item.", 0
.endarea
.org GAPS + 6*512
.area GAP_SIZE
SetSupply:      .asciiz "Fast Supplies"
SetSupplyHelp:  .ascii "Take items from the supply box without", 10, "waiting.", 0
SetCarve:       .asciiz "Longer Carving"
SetCarveHelp:   .ascii "Alone, 15 more seconds to carve Lao-Shan", 10, "Lung and Fatalis.", 0
SetAngle:       .asciiz "View Angle"
SetAngleHelp:   .asciiz "How much of the hunt you see at once."
SetHeight:      .asciiz "Camera Height"
SetHeightHelp:  .ascii "How high the camera is at first. Up and", 10, "down still move it.", 0
SetMapSize:     .asciiz "Map Size"
SetMapSizeHelp: .asciiz "The size of the map in quests."
.endarea
.org GAPS + 25*512
.area GAP_SIZE
ModTitle:       .asciiz "MHF1X"
TabView:        .asciiz "View"
SetSmooth:      .asciiz "60 FPS (test)"
SetSmoothHelp:  .ascii "Draws a picture between every two of the", 10, "game's. Speed and hits stay the same.", 0
SetDodge:       .asciiz "Roll Protection"
SetDodgeHelp:   .ascii "How long a dodge is safe: 0.20, 0.27 or 0.33", 10, "seconds. Auto: Long with 60 FPS, else Normal.", 0
TLonger:        .asciiz "Longer"
TLong:          .asciiz "Long"
.endarea
.org GAPS + 7*512
.area GAP_SIZE
SetRaw:         .asciiz "True Attack"
SetRawHelp:     .ascii "Behind the attack of a weapon, in (), the", 10, "one the game really calculates with.", 0
SetLink:        .asciiz "PS2 Bonuses"
SetLinkHelp:    .ascii "What only a link to the PS2 game unlocked:", 10, "gear, a wandering cook, gifts, shop items.", 0
TOff:           .asciiz "Off"
TOn:            .asciiz "On"
TLow:           .asciiz "Low"
TMid:           .asciiz "Mid"
THigh:          .asciiz "High"
TNormal:        .asciiz "Normal"
TReverse1:      .asciiz "Reverse 1"
TReverse2:      .asciiz "Reverse 2"
TType1:         .asciiz "Type 1"
TType2:         .asciiz "Type 2"
TAuto:          .asciiz "Auto"
TManual:        .asciiz "Manual"
TWide:          .asciiz "Wide"
TWider:         .asciiz "Wider"
TMedium:        .asciiz "Medium"
TSmall:         .asciiz "Small"
TabPlay:        .asciiz "Play"
.endarea
