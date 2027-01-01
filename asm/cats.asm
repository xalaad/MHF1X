; The skills of one cat, under its card in the kitchen and beside the list of the lady who
; hires cats: what it can bring at each rank, in percent of the times one of its skills
; comes up, with the name in the colour of its rarity.

CATS_W          equ 224
CATS_H          equ 92

; In place of the call that draws the box of the card. s5 = cat
KitchenCatHook:
    addiu   sp, sp, -0x10
    sw      ra, 0xC(sp)
    jal     DrawCardBox
    nop
    move    a0, s5
    li      a1, KitchenCatWindow
    lw      ra, 0xC(sp)
    j       DrawCatSkills
    addiu   sp, sp, 0x10

; In place of the call that draws the box of the money. s0 = the lady's menu
LadyCatHook:
    addiu   sp, sp, -0x10
    sw      ra, 0xC(sp)
    jal     DrawCardBox
    nop
    lw      ra, 0xC(sp)
    addiu   sp, sp, 0x10
    lb      v0, LADY_ROW(s0)
    sll     v1, v0, 1
    addu    v0, v0, v1
    sll     v0, v0, 3               ; 24 bytes each
    addu    a0, s0, v0
    lw      v0, LADY_CATS + LADY_CAT_STATE(a0)
    li      v1, LADY_NO_CAT
    beq     v0, v1, @@none
    addiu   a0, a0, LADY_CATS + LADY_CAT
    li      a1, LadyCatWindow
    j       DrawCatSkills
    nop
@@none:
    jr      ra
    nop

; (a0 = cat, a1 = window)
; In the function: s0 = hud, s1 = font, s2 = the cat's set, s3 = x, s4 = y, s5 = skill, s6 = column
DrawCatSkills:
    li      v0, SettingValues
    lbu     v0, OPT_CATS(v0)
    bnez    v0, @@on
    nop
    jr      ra
    nop
@@on:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      s4, 0x28(sp)
    sw      s5, 0x24(sp)
    sw      s6, 0x20(sp)
    lui     v0, hi(HUD_PTR)
    lw      s0, lo(HUD_PTR)(v0)
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x10(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x14(sp)
    lb      v0, CHEF_SKILLS(a0)
    sll     v1, v0, 1
    addu    v0, v0, v1
    sll     v0, v0, 1               ; 6 bytes each
    li      s2, ChefSkills
    addu    s2, s2, v0
    lb      v1, CHEF_LEVEL(a0)      ; its column: from level 1, 4 or 7
    slti    v0, v1, 4
    xori    v0, v0, 1
    slti    v1, v1, 7
    xori    v1, v1, 1
    addu    v0, v0, v1
    sw      v0, 0x18(sp)
    lhu     s3, 0(a1)
    lhu     s4, 2(a1)
    li      a2, TextCatSkills
    li      a3, -1
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 12

    li      s6, 0
@@head:
    move    a0, s6
    jal     CatColumn
    lw      a1, 0x18(sp)
    addiu   a1, v0, 6
    addiu   a2, s4, 10
    li      a3, TextRank
    sll     t0, s6, 1
    addu    t0, t0, s6
    jal     DrawMealText
    addiu   t0, t0, 1
    addiu   s6, s6, 1
    slti    v0, s6, 3
    bnez    v0, @@head
    nop
    addiu   a1, s3, 8
    addiu   a2, s4, 24
    li      a3, CATS_W - 16
    jal     DrawLine
    li      t0, 1

    addiu   s4, s4, 29
    li      s5, 0
@@skill:
    addu    v0, s2, s5
    lbu     v1, 0(v0)
    lbu     v0, 1(v0)
    xor     v0, v0, v1              ; one set has a skill twice: its chances are added up
    sltiu   v0, v0, 1
    sw      v0, 0x1C(sp)
    sll     v0, v1, 1
    li      v1, SkillTexts
    addu    v0, v0, v1
    lhu     a1, 0(v0)
    lui     v0, hi(SAVE_PTR)
    jal     GetText
    lw      a0, lo(SAVE_PTR)(v0)
    move    t0, v0
    addu    v0, s2, s5
    lbu     v0, 0(v0)
    li      v1, SkillRarities - SKILL_FIRST
    addu    v0, v0, v1
    lbu     t4, 0(v0)
    addiu   a1, s3, 10
    move    a2, s4
    li      a3, TextPlain
    jal     DrawMealText
    nop

    li      s6, 0
@@column:
    addu    v0, s2, s6
    lbu     v0, 3(v0)               ; the row of weights for this rank
    sll     v1, v0, 1
    addu    v0, v0, v1
    addu    v0, v0, s5
    li      v1, SkillWeights
    addu    v0, v0, v1
    lbu     t0, 0(v0)
    lw      v1, 0x1C(sp)
    beqz    v1, @@single
    nop
    lbu     v1, 1(v0)
    addu    t0, t0, v1
@@single:
    move    a0, s6
    jal     CatColumn
    lw      a1, 0x18(sp)
    sltiu   v1, t0, 10
    beqz    v1, @@two_digits
    addiu   a1, v0, 6
    addiu   a1, a1, 6
@@two_digits:
    move    a2, s4
    li      a3, TextPercent
    jal     DrawMealText
    nop
    addiu   s6, s6, 1
    slti    v0, s6, 3
    bnez    v0, @@column
    nop
    addiu   s4, s4, 14
    lw      v0, 0x1C(sp)
    addu    s5, s5, v0
    addiu   s5, s5, 1
    slti    v0, s5, 3
    bnez    v0, @@skill
    nop

    ; What the colours mean
    lw      v0, 0x1C(sp)            ; the merged row leaves a gap
    beqz    v0, @@legend
    nop
    addiu   s4, s4, 14
@@legend:
    addiu   a1, s3, 8
    move    a2, s4
    li      a3, CATS_W - 16
    jal     DrawLine
    li      t0, 1
    addiu   s4, s4, 4
    li      s5, RarityNames
    li      s6, RarityNamesEnd
@@name:
    lbu     a1, 5(s5)
    addu    a1, a1, s3
    move    a2, s4
    lw      a3, 0(s5)
    jal     DrawMealText
    lbu     t4, 4(s5)
    addiu   s5, s5, 8
    bne     s5, s6, @@name
    nop

    lw      v0, 0x10(sp)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 0x14(sp)
    sb      v0, FONT_LINE(s1)
    lw      s6, 0x20(sp)
    lw      s5, 0x24(sp)
    lw      s4, 0x28(sp)
    lw      s3, 0x2C(sp)
    lw      s2, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; (a0 = column, a1 = the cat's own): v0 = x, t4 = colour. s3 = window. Changes v1.
CatColumn:
    li      t4, C_GREY
    bne     a0, a1, @@other
    sll     v0, a0, 5
    li      t4, C_YELLOW
@@other:
    sll     v1, a0, 2
    subu    v0, v0, v1              ; 28 pixels each
    addu    v0, v0, s3
    jr      ra
    addiu   v0, v0, 134

.align 4
KitchenCatWindow:                   ; like OptionsWindow
    .halfword 16, 166, CATS_W, CATS_H
    .byte 14, 14, C_WHITE, 3
    .halfword 24, 190, 16, 1
    .word 0, 0x8000C040
    .halfword 0, 0, 0, 0, 26, 174
LadyCatWindow:
    .halfword 8, 118, CATS_W, CATS_H
    .byte 14, 14, C_WHITE, 3
    .halfword 16, 142, 16, 1
    .word 0, 0x8000C040
    .halfword 0, 0, 0, 0, 18, 126
RarityNames:                        ; text, colour, x
    .word TCommon
    .byte C_WHITE, 10, 0, 0
    .word TUncommon
    .byte C_GREEN, 58, 0, 0
    .word TRare
    .byte C_SKY, 118, 0, 0
    .word TVeryRare
    .byte C_ORANGE, 154, 0, 0
RarityNamesEnd:

; By skill from SKILL_FIRST on: how often it comes up, over all 32 sets and the three ranks.
; Under 1.5% orange, under 2.3% blue, under 4% green. docs/SPEC.md has the numbers.
SkillRarities:
    .byte C_ORANGE, C_GREEN, C_GREEN, C_GREEN, C_SKY, C_SKY, C_WHITE        ; 171
    .byte C_GREEN, C_GREEN, C_GREEN, C_GREEN, C_WHITE, C_WHITE, C_WHITE     ; 178
    .byte C_ORANGE, C_WHITE, C_GREEN, C_GREEN, C_ORANGE, C_WHITE, C_GREEN   ; 185
    .byte C_WHITE, C_WHITE, C_GREEN, C_WHITE, C_SKY, C_ORANGE, C_SKY        ; 192
TextCatSkills:  .asciiz "Felyne Skills"
TextRank:       .asciiz "Lv%d"
TCommon:        .asciiz "Common"
TUncommon:      .asciiz "Uncommon"
TRare:          .asciiz "Rare"
TVeryRare:      .asciiz "Very rare"
.align 4
