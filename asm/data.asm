; Variables, colours, statuses and texts.

.align 16
ProjectIn:      .fill 16
ProjectOut:     .fill 16
PopList:        .fill POPS*POP_SIZE
HpTrails:       .fill MONSTER_SLOTS*8       ; monster, HP shown by the trail
PopNext:        .word 0
HitCount:       .word 0
PopArea:        .word 0

; R, G, B, 0 from C_CUSTOM on
CustomColours:
    .byte 165, 165, 175, 0          ; poor hitzone
    .byte 255, 225,  70, 0          ; good hitzone
    .byte 255, 135,  20, 0          ; weak point
    .byte 255,  70,  45, 0          ; fire
    .byte  80, 150, 255, 0          ; water
    .byte 255, 255, 150, 0          ; thunder
    .byte 235,  50, 140, 0          ; dragon
    .byte 130, 230, 255, 0          ; sleep
    .byte 195, 105, 255, 0          ; poison
    .byte 220, 200,  40, 0          ; paralysis
    .byte 150, 255, 170, 0          ; tranquilizer
    .byte 208, 208, 214, 0          ; parts

PlateAlphas:    .byte 0, PLATE_LOW, PLATE_MID, PLATE_HIGH
ColourFrame:    .byte 184, 160, 104, 0
ColourBack:     .byte  24,  24,  24, 0
ColourTrail:    .byte 240, 240, 224, 0
ColourPart:     .byte 208, 208, 214, 0
ColourBroken:   .byte  96,  92,  92, 0
ColourSeparator: .byte 144, 144, 150, 0
ColourShadow:   .byte   8,   8,   8, 0
; Each with its lighter top
ColourGreen:    .byte  32, 152,  40, 0,  112, 224,  96, 0
ColourYellow:   .byte 192, 144,  16, 0,  248, 216,  80, 0
ColourRed:      .byte 176,  24,  24, 0,  248,  96,  72, 0

Statuses:
    .byte 2, 4, C_POISON, 10
    .halfword 0x3A8, 0x46C
    .word LPoison, LPoisonOn
    .byte 4, 8, C_PARALYSIS, 13
    .halfword 0x474, 0x472
    .word LParalysis, LParalysisOn
    .byte 1, 2, C_SLEEP, 9
    .halfword 0x462, 0x460
    .word LSleep, LSleepOn
    .byte 8, 1, C_TRANQ, 9
    .halfword 0x468, 0x466
    .word LTranq, LTranqOn
StatusesEnd:

Fan:            .byte 0, 14, -14, 7
