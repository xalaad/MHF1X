; The quest board of the village, beside the elder: the one of the Gathering Hall, cut out of the hall's model (village_board.py). Its
; sign says what is open now, and it opens the same lists as the hall's (board.asm). Sign and spot are among those of hall.asm.

; Village
V_ROOM          equ 0                   ; where we were last
V_SHOWN         equ 4                   ; what the sign says: quests * 256 + flares, -1 for nothing yet

; Once a frame: s2 = Board
VillageFrame:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    beqz    v0, @@return
    nop
    lbu     v0, SAVE_ROOM(v0)
    li      t1, Village
    lw      t0, V_ROOM(t1)
    sw      v0, V_ROOM(t1)
    li      v1, ROOM_HALL
    beq     v0, v1, @@sign          ; the board there has the same sign (halls.asm)
    li      v1, ROOM_VILLAGE
    bne     v0, v1, @@return
    nop
    beq     v0, t0, @@sign
    nop
    li      t0, VillageSign
    sh      v0, 0(t0)
    li      t0, VillageSpot
    sh      v0, 0(t0)
    jal     BoardRead               ; without the quests of the hall that we have left
    nop
@@sign:
    li      t0, BoardCounts
    lw      a2, 0(t0)
    lw      a3, 4(t0)
    li      v1, Report
    lw      v1, RP_FAILED(v1)
    bnezl   v1, @@counted           ; nobody knows
    li      a2, 0
    b       @@say
    nop
@@counted:
    li      a3, 0
@@say:
    sll     v0, a2, 8
    or      v0, v0, a3
    li      t1, Village
    lw      v1, V_SHOWN(t1)
    beq     v0, v1, @@return
    sw      v0, V_SHOWN(t1)
    li      a1, FormatVillage
    bnez    a2, @@quests
    nop
    li      a1, FormatFlares
    bnez    a3, @@write
    move    a2, a3
    li      a1, TextVillage
    b       @@write
    nop
@@quests:
    bnez    a3, @@write
    nop
    li      a1, FormatQuests
@@write:
    li      a0, VillageText
    jal     Sprintf
    nop
    li      a0, VillageText
    jal     RpEnd
    nop
    li      v1, VillageText
    subu    v0, v0, v1
    sll     v1, v0, 3
    subu    v0, v1, v0              ; 7 for each letter, half of that to each side
    mtc1    v0, f0
    cvt.s.w f0, f0
    lui     v0, 0x3F00
    mtc1    v0, f1
    mul.s   f0, f0, f1
    li      v0, VillageSign
    swc1    f0, 20(v0)
    li      v0, BoardSign
    swc1    f0, 20(v0)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Circle in front of it: s1 = menu
VillageOpen:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    li      s2, Board
    lw      v0, B_PHASE(s2)
    sltiu   v1, v0, 3
    beqz    v1, @@free              ; it only looks for a quest: that can wait no longer
    nop
    bnez    v0, @@return
    nop
@@free:
    li      v0, Late
    sw      zero, LT_WANT(v0)
    sw      zero, B_PHASE(s2)
    jal     BoardStart
    nop
    jal     BoardStartGame
    nop
    li      t0, BoardCounts         ; only calls for help? Then those
    lw      v0, 0(t0)
    lw      v1, 4(t0)
    sltiu   v0, v0, 1
    sltu    v1, zero, v1
    and     v0, v0, v1
    sw      v0, B_TAB(s2)
    jal     MenuSound
    li      a2, SOUND_OK
@@return:
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In place of the chest: (a0 = the drawing lists)
VillageDraw:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s3, 0x10(sp)
    move    s0, a0
    li      s3, VillageModel
    lw      s3, 0(s3)
    beqz    s3, @@return
    nop
    jal     BeginList
    li      a1, LAYER_WORLD
    beqz    v0, @@return
    move    a0, s0
    li      a1, VillageMatrix
    jal     SetWorldMatrix
    nop
    li      s1, VillageStates
@@state:
    lw      a1, 0(s1)
    jal     AddCommand
    move    a0, s0
    addiu   s1, s1, 4
    li      v0, VillageStatesEnd
    bne     s1, v0, @@state
    nop
    li      t0, VillageModel
    lw      t0, 4(t0)
    lui     a2, 0x0100
    jal     VillageAt
    li      a3, 0
    li      s1, VillageModel + 16
@@part:
    lw      t0, 0(s1)
    lui     a2, 0xA000
    lui     a3, 0xA800
    lw      v0, 20(s1)
    jal     VillageAt
    or      a3, a3, v0
    lw      a1, 16(s1)
    jal     AddCommand
    move    a0, s0
    lw      t0, 4(s1)
    lui     a2, 0xB000
    jal     VillageAt
    lui     a3, 0xB100
    li      a1, 0xC4000020          ; all 256 colours
    jal     AddCommand
    move    a0, s0
    lui     a1, 0xCB00
    jal     AddCommand
    move    a0, s0
    lw      a1, 24(s1)
    jal     AddCommand
    move    a0, s0
    lw      a1, 28(s1)
    jal     AddCommand
    move    a0, s0
    lw      t0, 8(s1)
    lui     a2, 0x0200
    jal     VillageAt
    li      a3, 0
    lw      a1, 12(s1)
    lui     v0, 0x0403              ; triangles
    jal     VillageWord
    or      a1, a1, v0
    addiu   s3, s3, -1
    bnez    s3, @@part
    addiu   s1, s1, 32
    jal     EndList
    move    a0, s0
@@return:
    lw      s3, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

VillageWord:
    j       AddCommand
    move    a0, s0

; (t0 = place in the model, a2 = command for the lower 24 bits of its address, a3 = the one for the rest, or 0)
VillageAt:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, VillageModel
    addu    t0, t0, v0
    sll     a1, t0, 8
    srl     a1, a1, 8
    or      a1, a1, a2
    srl     t0, t0, 24
    sll     t0, t0, 16
    or      t0, t0, a3
    sw      t0, 0x08(sp)
    sw      a3, 0x04(sp)
    jal     AddCommand
    move    a0, s0
    lw      v0, 0x04(sp)
    beqz    v0, @@return
    lw      a1, 0x08(sp)
    jal     AddCommand
    move    a0, s0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

.align 16
VillageMatrix:                      ; its right, up and front, and its place
    .float  VILLAGE_FRONT_Z * VILLAGE_UNIT, 0.0, -VILLAGE_FRONT_X * VILLAGE_UNIT, 0.0
    .float  0.0, VILLAGE_UNIT, 0.0, 0.0
    .float  VILLAGE_FRONT_X * VILLAGE_UNIT, 0.0, VILLAGE_FRONT_Z * VILLAGE_UNIT, 0.0
    .float  VILLAGE_BOARD_X, VILLAGE_BOARD_Y, VILLAGE_BOARD_Z, 1.0
; Textures of 256 colours, no light, blending for the notes; corners as on the disc, their numbers in 16 bits
VillageStates:
    .word   0x17000000, 0x1F000001, 0x21000001, 0xDF000032, 0x1E000001, 0xC2000001, 0xC3000005, 0xC500FF03, 0x1200111A
    .word   0x10000000 | (VillageModel >> 24) << 16, 0x13000000
VillageStatesEnd:
Village:        .word 0, -1
VillageText:    .fill 32
FormatVillage:  .asciiz "Quests %d, SOS %d"
TextVillage:    .asciiz "Quest Board"
.align 16
.if VILLAGE_READ
VillageModel:   .incbin VILLAGE_PATH
.align 4
.else
VillageModel:   .word 0, 0, 0, 0
.endif
