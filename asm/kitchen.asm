; The meal forecast: beside the list of foods, what a meal does and the Felyne skills it can
; bring. All numbers come from the game's own tables, and the chances are worked out the way
; the game rolls them:
; - The group of each food (meat, fish...) and the number of chefs decide the effect.
; - Each working chef rolls once. The points of the two groups with that chef, times the
;   chef's level, are the chance in 10000. Then one of the chef's three skills is picked.
; Chances are out of CHANCE_ALL, the number of values the game's random numbers can have.

CHANCE_ALL      equ 65362
SKILL_FIRST     equ 171             ; the Felyne skills are 171 to 198
SKILL_COUNT     equ 28
MEAL_LINES      equ 10
MEAL_X          equ 16
MEAL_RIGHT      equ 160
MEAL_LINE_Y     equ 120
MEAL_LINE_STEP  equ 12

; In place of the call that draws the box of meal A. s2 = foods on offer, s3 = menu
; In the function: s0 = hud, s1 = font, s4 and s5 = groups of the two foods, or -1
MealHook:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s4, 0x30(sp)
    sw      s5, 0x2C(sp)
    sw      s6, 0x28(sp)
    sw      s7, 0x24(sp)
    jal     DrawBox
    move    s0, a0
    li      v0, SettingValues
    lbu     v0, OPT_MEAL(v0)
    beqz    v0, @@return
    nop
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x10(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x14(sp)

    ; t1 = first food, t0 = second. The one under the cursor counts as chosen.
    lw      v0, MEAL_PAGE(s3)
    sll     v1, v0, 3
    sll     v0, v0, 1
    addu    v0, v0, v1
    lw      v1, MEAL_ROW(s3)
    addu    v0, v0, v1
    slt     v1, v0, s2
    beqz    v1, @@cursor
    li      t0, -1                  ; an empty row
    sll     v0, v0, 2
    addu    v0, v0, s3
    lw      t0, MEAL_FOODS(v0)
@@cursor:
    lw      v1, MEAL_STAGE(s3)
    beqz    v1, @@one
    move    t1, t0
    lw      t1, MEAL_A(s3)
    li      v0, 1
    beq     v1, v0, @@two
    nop
    lw      t0, MEAL_B(s3)
@@two:
    bne     t0, t1, @@groups        ; the game doesn't take the same food twice
    nop
@@one:
    li      t0, -1
@@groups:
    lw      v0, MEAL_CHEFS(s3)
    sll     v1, v0, 4
    subu    v1, v1, v0
    li      v0, FoodGroups
    addu    v1, v1, v0
    li      s4, -1
    bltz    t1, @@no_first
    li      s5, -1
    addu    v0, v1, t1
    lbu     s4, 0(v0)
@@no_first:
    bltz    t0, @@no_second
    addu    v0, v1, t0
    lbu     s5, 0(v0)
@@no_second:

    li      a1, MealWindow
    li      a2, TextForecast
    li      a3, -1
    li      t0, 0xFF
    li      t1, 0
    jal     DrawWindow
    move    a0, s0
    li      a0, 12
    jal     SetTextSize
    li      a1, 12
    bltz    s4, @@restore
    nop

    ; The groups
    li      v1, GroupNames
    sll     v0, s4, 2
    addu    v0, v0, v1
    lw      t0, 0(v0)
    li      t1, TextUnknown
    bltz    s5, @@names
    sll     v0, s5, 2
    addu    v0, v0, v1
    lw      t1, 0(v0)
@@names:
    li      a1, MEAL_X
    li      a2, 52
    li      a3, TextGroups
    jal     DrawMealText
    li      t4, C_SKY
    li      a3, TextPick
    bltz    s5, @@effect_note
    nop

    ; The effect: row of the pair of groups, the lower one first
    slt     v0, s5, s4
    beqz    v0, @@in_order
    move    t0, s4
    move    t0, s5
@@in_order:
    addu    t1, s4, s5
    subu    t1, t1, t0
    subu    t1, t1, t0              ; the distance between the two
    li      v0, 15
    subu    v0, v0, t0
    mult    v0, t0
    mflo    v0
    srl     v0, v0, 1
    addu    v0, v0, t1
    li      v1, 6
    mult    v0, v1
    mflo    t0
    lw      v0, MEAL_CHEFS(s3)
    li      v1, 168
    mult    v0, v1
    mflo    v0
    addu    t0, t0, v0
    li      s6, FoodEffects
    addu    s6, s6, t0
    li      s7, 68
    sw      zero, 0x18(sp)
@@effect:
    lbu     v0, 0(s6)
    beqz    v0, @@next_effect
    sll     v0, v0, 2
    li      v1, StatNames
    addu    v0, v0, v1
    lw      t0, -4(v0)
    lb      t1, 1(s6)
    bltz    t1, @@worse
    li      t4, C_RED
    li      t4, C_GREEN
@@worse:
    li      a1, MEAL_X
    move    a2, s7
    li      a3, TextEffect
    jal     DrawMealText
    addiu   s7, s7, 14
@@next_effect:
    lw      v0, 0x18(sp)            ; there are two
    xori    v0, v0, 1
    sw      v0, 0x18(sp)
    bnez    v0, @@effect
    addiu   s6, s6, 2
    li      a3, TextNoEffect
    li      v0, 68
    bne     s7, v0, @@skills
    nop
@@effect_note:
    li      a1, MEAL_X
    li      a2, 68
    jal     DrawMealText
    li      t4, C_GREY

@@skills:
    jal     FindChances
    nop
    move    s6, v0
    li      a1, MEAL_X
    li      a2, 100
    li      a3, TextSkills
    bgez    s5, @@skill_title
    nop
    li      a3, TextAtLeast         ; the second food can only add points
@@skill_title:
    jal     DrawMealText
    li      t4, C_YELLOW
    move    a0, s6
    jal     DrawChance
    li      a2, 100
    li      a1, MEAL_X - 2
    li      a2, 114
    li      a3, MEAL_RIGHT - MEAL_X + 4
    jal     DrawLine
    li      t0, 1

    ; The skills, the likeliest first
    li      s7, 0
@@skill:
    li      t0, SkillChances
    li      t1, SKILL_COUNT
    li      t2, CHANCE_ALL
    move    v1, zero                ; how many are left
@@search:
    lw      t3, 0(t0)
    li      t5, CHANCE_ALL
    sltu    t4, t3, t5
    addu    v1, v1, t4
    sltu    t4, t3, t2
    beqz    t4, @@search_next
    nop
    move    t2, t3
    move    s6, t0
@@search_next:
    addiu   t1, t1, -1
    bnez    t1, @@search
    addiu   t0, t0, 4
    beqz    v1, @@no_more
    li      v0, MEAL_LINES - 1
    bne     s7, v0, @@draw_skill
    li      v0, 1
    beq     v1, v0, @@draw_skill
    move    t0, v1
    li      a1, MEAL_X
    li      a2, MEAL_LINE_Y + MEAL_LINE_STEP*(MEAL_LINES - 1)
    li      a3, TextMore
    jal     DrawMealText
    li      t4, C_GREY
    b       @@restore
    nop
@@draw_skill:
    li      v0, MEAL_LINE_STEP
    mult    s7, v0
    mflo    a2
    addiu   a2, a2, MEAL_LINE_Y
    sw      a2, 0x18(sp)
    jal     DrawChance
    lw      a0, 0(s6)
    li      v0, CHANCE_ALL
    sw      v0, 0(s6)               ; done
    li      v0, SkillChances
    subu    v0, s6, v0
    srl     v0, v0, 1               ; the texts of the skills are u16
    li      v1, SkillTexts + SKILL_FIRST*2
    addu    v0, v0, v1
    lhu     a1, 0(v0)
    lui     v0, hi(SAVE_PTR)
    jal     GetText
    lw      a0, lo(SAVE_PTR)(v0)
    move    t0, v0
    li      a1, MEAL_X
    lw      a2, 0x18(sp)
    li      a3, TextPlain
    jal     DrawMealText
    li      t4, C_WHITE
    b       @@skill
    addiu   s7, s7, 1
@@no_more:
    bnez    s7, @@restore
    li      a1, MEAL_X
    li      a2, MEAL_LINE_Y
    li      a3, TextNoSkill
    jal     DrawMealText
    li      t4, C_GREY

@@restore:
    lw      v0, 0x10(sp)
    sw      v0, FONT_STYLE(s1)
    lw      v0, 0x14(sp)
    sb      v0, FONT_LINE(s1)
@@return:
    lw      s7, 0x24(sp)
    lw      s6, 0x28(sp)
    lw      s5, 0x2C(sp)
    lw      s4, 0x30(sp)
    lw      s1, 0x34(sp)
    lw      s0, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; (a1 = x, a2 = y, a3 = format, t0, t1 = its values, t4 = colour), s1 = font
DrawMealText:
    sb      t4, FONT_STYLE+2(s1)
    j       DrawText
    move    a0, s1

; (a0 = chance that it does not happen, a2 = y): the chance as a bar and in percent.
DrawChance:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    sw      s6, 0x14(sp)
    sw      a2, 0x10(sp)
    li      v0, CHANCE_ALL
    subu    s2, v0, a0
    li      v1, 100
    multu   s2, v1
    mflo    v1
    addiu   v1, v1, CHANCE_ALL/2
    divu    v1, v0
    mflo    s6                      ; percent
    li      v1, MEAL_RIGHT - MEAL_X + 4
    multu   s2, v1
    mflo    v1
    divu    v1, v0
    mflo    a3
    addiu   a3, a3, 1
    li      a1, MEAL_X - 2
    addiu   a2, a2, -1
    li      t0, MEAL_LINE_STEP - 1
    sltiu   v0, s6, CHANCE_HIGH
    li      t1, 0
    li      t2, 112
    beqz    v0, @@bar
    li      t3, 48
    sltiu   v0, s6, CHANCE_FAIR
    li      t1, 120
    li      t2, 88
    beqz    v0, @@bar
    li      t3, 8
    li      t1, 64
    li      t2, 72
    li      t3, 72
@@bar:
    jal     FillRect
    move    a0, s0

    li      a1, MEAL_RIGHT - 12     ; 6 pixels a letter
    li      a3, TextPercent
    sltiu   v0, s6, 10
    bnez    v0, @@digits
    sltiu   v0, s6, 100
    addiu   a1, a1, -6
    bnez    v0, @@digits
    nop
    addiu   a1, a1, -6
@@digits:
    bnez    s6, @@number
    nop
    beqz    s2, @@number
    nop
    li      a3, TextTiny
    addiu   a1, a1, -6
@@number:
    li      t4, C_GREEN
    sltiu   v0, s6, CHANCE_HIGH
    beqz    v0, @@colour
    sltiu   v0, s6, CHANCE_FAIR
    beqz    v0, @@colour
    li      t4, C_YELLOW
    li      t4, C_LIGHT
@@colour:
    lw      a2, 0x10(sp)
    jal     DrawMealText
    move    t0, s6
    lw      s6, 0x14(sp)
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; s4, s5 = groups: fills SkillChances, and v0 = the same for any skill at all. Each is the
; chance that it does not happen, so that those of several chefs can be multiplied.
; Calls nothing and changes only t registers, a0 to a3, v0 and v1.
FindChances:
    li      t9, CHANCE_ALL
    li      t0, SkillChances
    li      t1, SKILL_COUNT
@@clear:
    sw      t9, 0(t0)
    addiu   t1, t1, -1
    bnez    t1, @@clear
    addiu   t0, t0, 4
    move    t8, t9                  ; any skill
    lui     a0, hi(SAVE_PTR)
    lw      a0, lo(SAVE_PTR)(a0)
    addiu   a0, a0, SAVE_CHEFS
    li      a1, 5
@@chef:
    lb      v0, CHEF_STATE(a0)
    li      v1, CHEF_WORKING
    bne     v0, v1, @@next_chef
    nop
    lb      v0, CHEF_TASTE(a0)
    sll     v0, v0, 3
    li      v1, ChefTastes
    addu    v1, v1, v0
    addu    v0, v1, s4
    bltz    s5, @@points
    lb      t0, 0(v0)
    beq     s4, s5, @@points        ; the same group counts once
    addu    v0, v1, s5
    lb      v0, 0(v0)
    addu    t0, t0, v0
@@points:
    blez    t0, @@next_chef
    sll     t0, t0, 1
    li      v1, TastePoints
    addu    v1, v1, t0
    lhu     t0, 0(v1)
    lb      a2, CHEF_LEVEL(a0)
    sll     v0, a2, 1
    li      v1, LevelPoints
    addu    v1, v1, v0
    lhu     v0, 0(v1)
    mult    t0, v0
    mflo    t0
    sll     v0, t0, 3               ; of the values a random number can have, 7 for each
    subu    t0, v0, t0              ; of the first 5362 in 10000
    addiu   t0, t0, 6
    subu    v0, t9, t0
    multu   t8, v0
    mflo    v0
    divu    v0, t9
    mflo    t8

    lb      v0, CHEF_SKILLS(a0)     ; 3 skills, then a row of weights for each rank
    li      v1, 6
    mult    v0, v1
    mflo    v0
    li      t1, ChefSkills
    addu    t1, t1, v0
    ; The chef may gain a level from this very meal, before the skill is picked
    lh      a3, CHEF_EXP(a0)
    addiu   a3, a3, MEAL_EXP
    li      t2, LevelExp
    lh      v0, 3*2(t2)             ; level 4
    slt     v0, a3, v0
    slti    v1, a2, 4
    and     v0, v0, v1
    bnez    v0, @@rank
    addiu   v1, t1, 3
    lh      v0, 6*2(t2)             ; level 7
    slt     v0, a3, v0
    slti    v1, a2, 7
    and     v0, v0, v1
    bnez    v0, @@rank
    addiu   v1, t1, 4
    addiu   v1, t1, 5
@@rank:
    lbu     v0, 0(v1)
    sll     v1, v0, 1
    addu    v0, v0, v1
    li      t2, SkillWeights
    addu    t2, t2, v0
    li      t3, 3
    li      t5, 0
@@chef_skill:
    lbu     v0, 0(t2)
    addu    t5, t5, v0
    lbu     v0, 0(t1)
    lbu     v1, 1(t1)
    beq     v0, v1, @@next_skill    ; one set has a skill twice: add up its weights
    addiu   v0, v0, -SKILL_FIRST
    move    t6, t5
    li      t5, 0
    sltiu   v1, v0, SKILL_COUNT
    beqz    v1, @@next_skill
    sll     v0, v0, 2
    li      t4, SkillChances
    addu    t4, t4, v0
    multu   t0, t6
    mflo    v0
    li      v1, 100
    divu    v0, v1
    mflo    v0
    subu    v0, t9, v0
    lw      v1, 0(t4)
    multu   v0, v1
    mflo    v0
    divu    v0, t9
    mflo    v0
    sw      v0, 0(t4)
@@next_skill:
    addiu   t1, t1, 1
    addiu   t3, t3, -1
    bnez    t3, @@chef_skill
    addiu   t2, t2, 1
@@next_chef:
    addiu   a1, a1, -1
    bnez    a1, @@chef
    addiu   a0, a0, CHEF_SIZE
    jr      ra
    move    v0, t8

.align 4
SkillChances:   .fill SKILL_COUNT*4
GroupNames:     .word TMeat, TVeg, TFish, TBran, TOil, TMilk, TDrink
StatNames:      .word TAttack, TDefense, THealth, TStamina
MealWindow:                         ; like OptionsWindow
    .halfword 8, 24, 160, 224
    .byte 14, 14, C_WHITE, 3
    .halfword MEAL_X, 52, 16, 1
    .word 0, 0x8000C040
    .halfword 0, 0, 0, 0, MEAL_X, 32
TextForecast:   .asciiz "Meal Forecast"
TextGroups:     .asciiz "%s + %s"
TextUnknown:    .asciiz "?"
TextEffect:     .asciiz "%s %+d"
TextPick:       .asciiz "Pick a second food"
TextNoEffect:   .asciiz "No effect"
TextSkills:     .asciiz "Any Felyne skill"
TextAtLeast:    .asciiz "Skill, at least"
TextNoSkill:    .asciiz "No skill possible"
TextMore:       .asciiz "and %d more"
TextPlain:      .asciiz "%s"
TextPercent:    .asciiz "%d%%"
TextTiny:       .asciiz "<1%%"
TMeat:          .asciiz "Meat"
TVeg:           .asciiz "Vegetable"
TFish:          .asciiz "Fish"
TBran:          .asciiz "Bran"
TOil:           .asciiz "Oil"
TMilk:          .asciiz "Milk"
TDrink:         .asciiz "Drink"
TAttack:        .asciiz "Attack"
TDefense:       .asciiz "Defense"
THealth:        .asciiz "Health"
TStamina:       .asciiz "Stamina"
.align 4
