; Data per monster.

; What breaks, from each monster's own code: the counts it compares and how it notes
; the break. The tail is not listed; see DrawParts.
; Parts of the wyverns: 0 body, 1-2 wings, 3-4 legs, 5 neck, 6 head, 7 tail.
PartRules:
    ; Rathian
    .byte 1, 6, ICON_HEAD, 2, BY_QUEST + 0, 0, 0, 0, 0
    .byte 1, 1, ICON_WING_L, 1, BY_COUNT, 0, 0, 0, 0
    .byte 1, 2, ICON_WING_R, 1, BY_COUNT, 0, 0, 0, 0
    ; Rathalos
    .byte 11, 6, ICON_HEAD, 2, BY_QUEST + 2, 0, 0, 0, 0
    .byte 11, 1, ICON_WING_L, 1, BY_COUNT, 0, 0, 0, 0
    .byte 11, 2, ICON_WING_R, 1, BY_COUNT, 0, 0, 0, 0
    ; Yian Kut-Ku: ears
    .byte 6, 6, ICON_CREST, 2, BY_CREST, 0, 0, 0, 0
    ; Gypceros: crest
    .byte 20, 6, ICON_CREST, 2, BY_CREST, 0, 0, 0, 0
    ; Diablos: one horn, then the other
    .byte 14, 6, ICON_HORN, 1, BY_HORNS + 1, 2, BY_HORNS + 2, 0, 0
    ; Monoblos
    .byte 26, 6, ICON_HORN, 2, BY_HORNS + 1, 0, 0, 0, 0
    ; Gravios: in two steps
    .byte 17, 6, ICON_CHEST, 1, BY_COUNT, 2, BY_QUEST_ONCE + 4, 0, 0
    ; Basarios
    .byte 22, 6, ICON_CHEST, 1, BY_QUEST_ONCE + 5, 0, 0, 0, 0
    ; Yian Garuga
    .byte 40, 6, ICON_HEAD, 3, BY_QUEST + 21, 5, BY_QUEST + 22, 0, 0
    .byte 40, 1, ICON_WING_L, 2, BY_QUEST + 19, 0, 0, 0, 0
    .byte 40, 2, ICON_WING_R, 2, BY_QUEST + 20, 0, 0, 0, 0
    .byte 40, 0, ICON_BACK, 1, BY_QUEST + 23, 0, 0, 0, 0
    ; Lao-Shan Lung
    .byte 7, 0, ICON_HEAD, 1, BY_QUEST + 14, 2, BY_QUEST + 15, 0, 0
    .byte 7, 4, ICON_BACK, 3, BY_QUEST + 16, 0, 0, 0, 0
    .byte 7, 5, ICON_SHOULDER, 2, BY_QUEST + 17, 0, 0, 0, 0
    .byte 7, 6, ICON_SHOULDER, 2, BY_QUEST + 18, 0, 0, 0, 0
    ; Fatalis: breaks are not reported for this one
    .byte 2, 5, ICON_HEAD, 1, BY_COUNT, 2, BY_COUNT, 3, BY_COUNT
    .byte 2, 0, ICON_CHEST, 1, BY_COUNT, 0, 0, 0, 0
    .byte 2, 7, ICON_WING_L, 10, BY_COUNT, 0, 0, 0, 0
    ; Fatalis
    .byte ID_FATALIS_2, 5, ICON_HEAD, 1, BY_QUEST + 11, 2, BY_QUEST + 10, 3, BY_QUEST + 9
    .byte ID_FATALIS_2, 0, ICON_CHEST, 1, BY_QUEST + 13, 0, 0, 0, 0
    .byte ID_FATALIS_2, 7, ICON_WING_L, 10, BY_QUEST + 12, 0, 0, 0, 0
    .byte 0

; 8 x 8 pixels each
PartIcons:
    ; Head
    .byte 0b00000010
    .byte 0b00001100
    .byte 0b00111100
    .byte 0b01101111
    .byte 0b11111111
    .byte 0b10111111
    .byte 0b00110111
    .byte 0b00000111
    ; Horn
    .byte 0b10000000
    .byte 0b11000000
    .byte 0b01100000
    .byte 0b01110000
    .byte 0b00111000
    .byte 0b00111100
    .byte 0b00011111
    .byte 0b00001111
    ; Crest or ears
    .byte 0b10010010
    .byte 0b10010110
    .byte 0b11011110
    .byte 0b01111110
    .byte 0b01111111
    .byte 0b00111111
    .byte 0b00111110
    .byte 0b00011100
    ; Left wing
    .byte 0b00000011
    .byte 0b00001110
    .byte 0b00111110
    .byte 0b01111110
    .byte 0b11111110
    .byte 0b10110110
    .byte 0b00100010
    .byte 0b00100010
    ; Chest
    .byte 0b11111111
    .byte 0b10000001
    .byte 0b10111101
    .byte 0b10111101
    .byte 0b10111101
    .byte 0b01011010
    .byte 0b00100100
    .byte 0b00011000
    ; Back
    .byte 0b00010000
    .byte 0b01011010
    .byte 0b01111110
    .byte 0b11111111
    .byte 0b11111111
    .byte 0b11011011
    .byte 0b10000001
    .byte 0b00000000
    ; Shoulder
    .byte 0b00111100
    .byte 0b01111110
    .byte 0b01111110
    .byte 0b00111110
    .byte 0b00011110
    .byte 0b00111110
    .byte 0b01010110
    .byte 0b10101000
    ; Tail
    .byte 0b00000100
    .byte 0b00001110
    .byte 0b00011111
    .byte 0b00000100
    .byte 0b10000100
    .byte 0b11001100
    .byte 0b01111000
    .byte 0b00110000
    ; Right wing
    .byte 0b11000000
    .byte 0b01110000
    .byte 0b01111100
    .byte 0b01111110
    .byte 0b01111111
    .byte 0b01101101
    .byte 0b01000100
    .byte 0b01000100

; Names as the game spells them, by monster ID.
.align 4
MonsterNames:
    .word NUnknown, NRathian, NFatalis, NUnknown, NUnknown, NUnknown, NKutKu, NLao          ; 0-7
    .word NCephadrome, NUnknown, NUnknown, NRathalos, NUnknown, NUnknown, NDiablos, NKhezu  ; 8-15
    .word NUnknown, NGravios, NUnknown, NUnknown, NGypceros, NPlesioth, NBasarios, NUnknown ; 16-23
    .word NUnknown, NUnknown, NMonoblos, NVelocidrome, NGendrome, NUnknown, NUnknown, NIodrome ; 24-31
    .word NUnknown, NKirin, NUnknown, NUnknown, NFatalis, NRathian, NKutKu, NGypceros       ; 32-39
    .word NGaruga, NRathalos, NRathian, NDiablos, NMonoblos, NKhezu, NPlesioth, NGravios    ; 40-47
    .word NBasarios, NRathalos, NLao, NUnknown                                              ; 48-51

FormatText:     .asciiz "%s"
FormatHp:       .asciiz "%d/%d"
FormatNumber:   .asciiz "%d"
FormatPlus:     .asciiz "+%d"
FormatStatus:   .asciiz "%s %d%%"
LPoison:        .asciiz "Poison"
LPoisonOn:      .asciiz "Poisoned"
LParalysis:     .asciiz "Paralysis"
LParalysisOn:   .asciiz "Paralyzed"
LSleep:         .asciiz "Sleep"
LSleepOn:       .asciiz "Asleep"
LTranq:         .asciiz "Tranq"
LTranqOn:       .asciiz "Tranq OK"
NUnknown:       .asciiz "Monster"
NRathian:       .asciiz "Rathian"
NFatalis:       .asciiz "Fatalis"
NKutKu:         .asciiz "Yian Kut-Ku"
NLao:           .asciiz "Lao-Shan Lung"
NCephadrome:    .asciiz "Cephadrome"
NRathalos:      .asciiz "Rathalos"
NDiablos:       .asciiz "Diablos"
NKhezu:         .asciiz "Khezu"
NGravios:       .asciiz "Gravios"
NGypceros:      .asciiz "Gypceros"
NPlesioth:      .asciiz "Plesioth"
NBasarios:      .asciiz "Basarios"
NMonoblos:      .asciiz "Monoblos"
NVelocidrome:   .asciiz "Velocidrome"
NGendrome:      .asciiz "Gendrome"
NIodrome:       .asciiz "Iodrome"
NKirin:         .asciiz "Kirin"
NGaruga:        .asciiz "Yian Garuga"

; Lets the web patcher recognise a modded game. Must stay last.
ModVersion:     .asciiz "MHF1X " + MOD_VERSION
