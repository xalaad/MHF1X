; The search for armor sets, part of screens.asm. It lists every way to reach the chosen skills with nothing
; that is not needed: for each part of the body the points it has to give, or nothing at all. The pieces of a
; part are put together in classes of equal points, so a way stands for all sets that work like it: on each
; place fits every piece with at least its points. A way is left out if one of its places could give fewer
; points, because then that is a way of its own. So every set that has the skills belongs to a way.

; In the frame of SearchSets. A part: chest, head, arms, waist, legs
F_COUNTS        equ 0               ; u32 classes x 5; the first one is always "nothing"
F_TORSO         equ 20              ; u32 x 5: the class with Torso Inc, or 0
F_NEXT          equ 40              ; u32 x 5: the class to try next
F_STEPS         equ 60
F_CHEST         equ 64              ; the points of the chest's class
F_SKIP          equ 68              ; u32 x 5: Torso Inc adds nothing new here
F_VALUES        equ 88              ; s8 points x 3 and 0, x 5: what each part gives now
F_INDEX         equ 108             ; u8 x 5: the class of each part
F_SUMS          equ 116             ; s32 x 3, x 6: what the parts before this one give
F_REST          equ 188             ; s32 x 3, x 6: the most that this one and those after it can
F_MOST          equ 260             ; s32 x 3, x 5: the most of its own classes
F_BEST          equ 320
F_OTHER         equ 324
F_SAVED         equ 328
F_SIZE          equ 368

; From Search: what is asked for
S_TREES         equ 0               ; u8 x 3; 0 = nothing chosen, no piece has it
S_NEED          equ 4               ; s32 x 3
S_USE           equ 16              ; the bits a piece must have

; From Scan: the pieces that fit on a place, by their keys
SC_FIRST        equ 0
SC_LAST         equ 4
SC_NEXT         equ 8               ; after the chosen one, or -1
SC_BEFORE       equ 12              ; or 0
SC_COUNT        equ 16
SC_RANK         equ 20              ; how many come before the chosen one
KEY_ID          equ 0xFFF

; s2 = Screens: fills Ways, the easiest to get first. v0 = how many, or -2 if no skill was chosen
SearchSets:
    addiu   sp, sp, -F_SIZE
    sw      ra, F_SAVED(sp)
    sw      s0, F_SAVED+4(sp)
    sw      s1, F_SAVED+8(sp)
    sw      s3, F_SAVED+12(sp)
    sw      s4, F_SAVED+16(sp)
    sw      s5, F_SAVED+20(sp)
    sw      s6, F_SAVED+24(sp)
    sw      s7, F_SAVED+28(sp)
    move    a0, sp
    li      a1, 0
    jal     ClearBytes
    li      a2, F_SAVED
    li      v0, -1
    sw      v0, T_ITEM(s2)          ; the classes take the room of Sources

    li      s6, Search
    li      t0, ScreensKeep
    li      t1, 0
    li      t5, 0                   ; skills chosen
@@skill:
    addu    v0, t0, t1
    lbu     v0, 0(v0)
    sll     t3, t1, 2
    addu    t3, t3, s6
    li      t4, 0
    beqz    v0, @@no_skill
    li      v1, -999
    sll     v1, v0, 1
    addu    v0, v0, v1              ; * PICK_SIZE
    li      v1, Skills - PICK_SIZE
    addu    v0, v0, v1
    lbu     t4, 0(v0)
    lbu     v1, 1(v0)
    addiu   t5, t5, 1
@@no_skill:
    addu    t2, s6, t1
    sb      t4, S_TREES(t2)
    sw      v1, S_NEED(t3)
    addiu   t1, t1, 1
    sltiu   v0, t1, 3
    bnez    v0, @@skill
    nop
    beqz    t5, @@return
    li      s7, -2

    li      s7, 0                   ; ways
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_FEMALE(v0)
    sltu    v0, zero, v0
    addiu   v0, v0, 1               ; 1 male, 2 female
    lbu     v1, FORM_BOWGUN(t0)
    li      t1, 4
    sllv    v1, t1, v1              ; 4 melee, 8 bowguns
    or      v0, v0, v1
    sw      v0, S_USE(s6)

    ; The classes of each part: s0 = part, s1 = kind, s3 = pieces left, s4 = ID, s5 = its list
    li      s0, 0
@@part:
    li      v0, SearchKinds
    addu    v0, v0, s0
    lbu     s1, 0(v0)
    sll     v0, s1, 1
    li      v1, ArmorCounts
    addu    v1, v1, v0
    lhu     s3, 0(v1)
    jal     ClassesOf
    move    a0, s0
    move    s5, v0
    sw      zero, 0(s5)
    sw      zero, 4(s5)
    sll     t0, s0, 2
    addu    t0, t0, sp
    li      v0, 1
    sw      v0, F_COUNTS(t0)
    li      s4, 1
@@piece:
    move    a0, s1
    jal     UsePiece
    move    a1, s4
    beqz    v0, @@next_piece
    nop
    jal     AddClass
    nop
@@next_piece:
    addiu   s3, s3, -1
    bnez    s3, @@piece
    addiu   s4, s4, 1

    sll     t0, s0, 2
    addu    t0, t0, sp
    lw      t1, F_COUNTS(t0)
    sll     t2, s0, 3
    addu    t2, t2, t0              ; sp + 12 * part
@@class_most:
    li      t4, 0
@@most:
    addu    v0, s5, t4
    lb      v0, 0(v0)
    sll     v1, t4, 2
    addu    v1, v1, t2
    lw      t5, F_MOST(v1)
    slt     t5, t5, v0
    beqz    t5, @@not_more
    nop
    sw      v0, F_MOST(v1)
@@not_more:
    addiu   t4, t4, 1
    sltiu   v0, t4, 3
    bnez    v0, @@most
    nop
    addiu   t1, t1, -1
    bnez    t1, @@class_most
    addiu   s5, s5, C_SIZE
    addiu   s0, s0, 1
    sltiu   v0, s0, ARMOR_KINDS
    bnez    v0, @@part
    nop

    ; All combinations: s0 = part, s1 = its words, s4 = its sums
    li      s0, 0
    li      v0, SEARCH_STEPS
    sw      v0, F_STEPS(sp)
@@try:
    sll     s1, s0, 2
    addu    s1, s1, sp
    lw      t0, F_NEXT(s1)
    lw      t1, F_COUNTS(s1)
    bne     t0, t1, @@class
    addiu   t1, t0, 1
    sw      zero, F_NEXT(s1)        ; back to the part before
    beqz    s0, @@return
    nop
    b       @@try
    addiu   s0, s0, -1
@@class:
    sw      t1, F_NEXT(s1)
    lw      v0, F_STEPS(sp)
    beqz    v0, @@return
    addiu   v0, v0, -1
    sw      v0, F_STEPS(sp)
    addu    v0, sp, s0
    sb      t0, F_INDEX(v0)
    jal     ClassesOf
    move    a0, s0
    sll     t0, t0, 3               ; * C_SIZE
    addu    v0, v0, t0
    lw      t2, 0(v0)
    srl     v0, t2, 24
    beqz    v0, @@points
    lw      v0, F_SKIP(s1)
    bnez    v0, @@try
    nop
    lw      t2, F_CHEST(sp)
@@points:
    bnez    s0, @@sums
    sw      t2, F_VALUES(s1)
    jal     ChestChosen
    sw      t2, F_CHEST(sp)
@@sums:
    sll     s4, s0, 3
    addu    s4, s4, s1              ; sp + 12 * part
    li      t1, 0
    li      t5, 1                   ; enough of everything
@@sum:
    addu    t3, s1, t1
    lb      t3, F_VALUES(t3)
    sll     t4, t1, 2
    addu    t6, t4, s4
    lw      v0, F_SUMS(t6)
    addu    v0, v0, t3
    sw      v0, F_SUMS+12(t6)
    lw      t7, F_REST+12(t6)
    addu    t7, t7, v0
    addu    t4, t4, s6
    lw      v1, S_NEED(t4)
    slt     t7, t7, v1
    bnez    t7, @@try               ; too few, whatever follows
    slt     v0, v0, v1
    bnezl   v0, @@next_sum
    li      t5, 0
@@next_sum:
    addiu   t1, t1, 1
    sltiu   v0, t1, 3
    bnez    v0, @@sum
    nop
    beqzl   t5, @@try               ; there are parts left, or it would have been too few
    addiu   s0, s0, 1
    addiu   t0, s0, 1               ; nothing on those after it
@@clear:
    sltiu   v0, t0, ARMOR_KINDS
    beqz    v0, @@cleared
    sll     v1, t0, 2
    addu    v1, v1, sp
    sw      zero, F_VALUES(v1)
    addu    v1, sp, t0
    sb      zero, F_INDEX(v1)
    b       @@clear
    addiu   t0, t0, 1
@@cleared:
    jal     AddWay
    addiu   a0, s4, F_SUMS+12
    b       @@try
    nop

@@return:
    move    v0, s7
    lw      s7, F_SAVED+28(sp)
    lw      s6, F_SAVED+24(sp)
    lw      s5, F_SAVED+20(sp)
    lw      s4, F_SAVED+16(sp)
    lw      s3, F_SAVED+12(sp)
    lw      s1, F_SAVED+8(sp)
    lw      s0, F_SAVED+4(sp)
    lw      ra, F_SAVED(sp)
    jr      ra
    addiu   sp, sp, F_SIZE

; (a0 = part): v0 = its classes. Changes only v1 besides.
ClassesOf:
    li      v0, CLASS_MOST*C_SIZE
    mult    a0, v0
    mflo    v0
    li      v1, Classes
    jr      ra
    addu    v0, v0, v1

; (a0 = kind, a1 = ID): v0 = 0 if the search leaves the piece out, or its key: what one has comes first, then
; what can be made, then by defense; the lowest bits are the ID. Its points go to NewPoints, with 1 in the last
; byte for Torso Inc. Keeps a0, a1, t8 and t9.
UsePiece:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sll     v0, a0, 2
    li      v1, ArmorTables
    addu    v1, v1, v0
    lw      t4, 0(v1)
    li      v0, ARMOR_SIZE
    mult    a1, v0
    mflo    v0
    addu    t4, t4, v0
    li      t5, Search
    lbu     v0, ARMOR_USE(t4)
    lw      v1, S_USE(t5)
    and     v0, v0, v1
    bne     v0, v1, @@no
    nop
    li      t0, ScreensKeep
    lbu     v0, ARMOR_RARITY(t4)
    lbu     v1, FORM_RARITY(t0)
    sltu    v0, v0, v1
    beqz    v0, @@no
    nop
    jal     GearBit
    nop
    li      t0, Owned
    addu    t0, t0, v0
    lbu     t1, 0(t0)
    and     t1, t1, v1
    bnez    t1, @@usable
    li      t6, 0
    lbu     t1, ARMOR_KINDS*GEAR_BITS(t0)
    and     t1, t1, v1
    bnez    t1, @@usable
    li      t6, 1
    li      t1, ScreensKeep
    lbu     t1, FORM_MINE(t1)
    bnez    t1, @@no
    lbu     t1, 2*ARMOR_KINDS*GEAR_BITS(t0)
    and     t1, t1, v1
    beqz    t1, @@no
    li      t6, 2
@@usable:
    lbu     v0, ARMOR_DEFENSE(t4)
    li      v1, 255
    subu    v0, v1, v0
    sll     v0, v0, 12
    sll     t6, t6, 20
    or      t6, t6, v0
    or      t6, t6, a1
    li      t7, NewPoints
    sw      zero, 0(t7)
    li      t0, 5
    addiu   t1, t4, ARMOR_SKILLS
@@points:
    lbu     t2, 0(t1)
    beqz    t2, @@next_points
    lb      t3, 1(t1)
    li      v0, TREE_TORSO_INC
    bne     t2, v0, @@trees
    li      v0, 1
    sb      v0, 3(t7)
@@trees:
    li      t4, 0
@@tree:
    addu    v0, t5, t4
    lbu     v0, S_TREES(v0)
    bne     v0, t2, @@next_tree
    addu    v1, t7, t4
    lb      v0, 0(v1)
    addu    v0, v0, t3
    sb      v0, 0(v1)
@@next_tree:
    addiu   t4, t4, 1
    sltiu   v0, t4, 3
    bnez    v0, @@tree
    nop
@@next_points:
    addiu   t0, t0, -1
    bnez    t0, @@points
    addiu   t1, t1, 2
    b       @@return
    move    v0, t6
@@no:
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (v0 = key), NewPoints, s0 = part, s5 = its classes, sp = the frame of SearchSets: a piece that gives something
; goes to its class, which keeps the best key.
AddClass:
    li      t7, NewPoints
    lw      t6, 0(t7)
    srl     t5, t6, 24
    beqz    t5, @@own
    nop
    beqz    s0, @@return
    lui     t6, 0x0100              ; Torso Inc: no points of its own
    b       @@find
    nop
@@own:
    lb      v1, 0(t7)
    bgtz    v1, @@find
    lb      v1, 1(t7)
    bgtz    v1, @@find
    lb      v1, 2(t7)
    blez    v1, @@return
    nop
@@find:
    sll     t0, s0, 2
    addu    t0, t0, sp
    lw      t1, F_COUNTS(t0)
    li      t2, 0
    move    t3, s5
@@next:
    beq     t2, t1, @@add
    lw      v1, 0(t3)
    beq     v1, t6, @@same
    nop
    addiu   t2, t2, 1
    b       @@next
    addiu   t3, t3, C_SIZE
@@same:
    lw      v1, 4(t3)
    sltu    v1, v0, v1
    beqz    v1, @@return
    nop
    jr      ra
    sw      v0, 4(t3)
@@add:
    sltiu   v1, t1, CLASS_MOST
    beqz    v1, @@return
    nop
    sw      t6, 0(t3)
    sw      v0, 4(t3)
    addiu   t1, t1, 1
    beqz    t5, @@return
    sw      t1, F_COUNTS(t0)
    sw      t2, F_TORSO(t0)
@@return:
    jr      ra
    nop

; (t2 = the points of the chest), sp = the frame of SearchSets: what the other parts can still add, and where
; Torso Inc is worth trying: not without a chest, and not where a class has the same points itself.
ChestChosen:
    li      t0, 4
@@part:
    sll     t1, t0, 2
    addu    t1, t1, sp
    sll     t3, t0, 3
    addu    t3, t3, t1              ; sp + 12 * part
    sltiu   v0, t2, 1
    sw      v0, F_SKIP(t1)
    lw      t4, F_COUNTS(t1)
    li      t5, Classes
    li      v0, CLASS_MOST*C_SIZE
    mult    t0, v0
    mflo    v0
    addu    t5, t5, v0
@@equal:
    lw      v0, 0(t5)
    bne     v0, t2, @@next_class
    addiu   t4, t4, -1
    li      v0, 1
    sw      v0, F_SKIP(t1)
@@next_class:
    bnez    t4, @@equal
    addiu   t5, t5, C_SIZE
    lw      t6, F_TORSO(t1)
    li      t4, 0
@@rest:
    sll     v0, t4, 2
    addu    v0, v0, t3
    lw      v1, F_MOST(v0)
    addu    t5, sp, t4
    lb      t5, F_CHEST(t5)
    beqz    t6, @@set
    slt     t7, v1, t5
    beqz    t7, @@set
    nop
    move    v1, t5
@@set:
    lw      t5, F_REST+12(v0)
    addu    v1, v1, t5
    sw      v1, F_REST(v0)
    addiu   t4, t4, 1
    sltiu   v1, t4, 3
    bnez    v1, @@rest
    nop
    addiu   t0, t0, -1
    bnez    t0, @@part
    nop
    jr      ra
    nop

; (a0 = what the parts give together), sp = the frame of SearchSets: F_VALUES and F_INDEX go to Ways, unless a
; place could do with fewer points. Changes s1, s3, s4 and s5, which SearchSets makes anew.
; a1 = pieces to get materials for, a2 = pieces, a3 = those one does not have, s5 = defense
AddWay:
    li      s3, 0
@@place:
    sll     s1, s3, 2
    addu    s1, s1, sp
    lw      s4, F_VALUES(s1)
    beqz    s4, @@next_place
    nop
    li      t9, 1                   ; how often its points count
    bnez    s3, @@classes
    li      t0, 1
@@repeat:                           ; the chest's: once more for each Torso Inc
    addu    v0, sp, t0
    lbu     v0, F_INDEX(v0)
    sll     v1, t0, 2
    addu    v1, v1, sp
    lw      v1, F_TORSO(v1)
    beqz    v0, @@next_repeat
    nop
    beql    v0, v1, @@next_repeat
    addiu   t9, t9, 1
@@next_repeat:
    addiu   t0, t0, 1
    sltiu   v0, t0, ARMOR_KINDS
    bnez    v0, @@repeat
    nop
@@classes:
    lw      t8, F_COUNTS(s1)
    li      t7, CLASS_MOST*C_SIZE
    mult    s3, t7
    mflo    t7
    li      v0, Classes
    addu    t7, t7, v0
@@other:                            ; another class in its place
    lw      t0, 0(t7)
    srl     v0, t0, 24
    bnezl   v0, @@its_points
    lw      t0, F_CHEST(sp)
@@its_points:
    sw      t0, F_OTHER(sp)
    li      t2, 1                   ; it gives no more
    li      t3, 1                   ; it would be enough
    li      t4, 0
@@skill:
    addu    v0, sp, t4
    lb      t5, F_OTHER(v0)
    addu    v0, s1, t4
    lb      t6, F_VALUES(v0)
    subu    t5, t5, t6
    bgtzl   t5, @@not_more
    li      t2, 0
@@not_more:
    mult    t5, t9
    mflo    t5
    sll     v0, t4, 2
    addu    v1, v0, a0
    lw      v1, 0(v1)
    addu    t5, t5, v1
    addu    v0, v0, s6
    lw      v0, S_NEED(v0)
    slt     v0, t5, v0
    bnezl   v0, @@next_skill
    li      t3, 0
@@next_skill:
    addiu   t4, t4, 1
    sltiu   v0, t4, 3
    bnez    v0, @@skill
    nop
    lw      v0, F_OTHER(sp)
    beq     v0, s4, @@next_other    ; the same
    and     v0, t2, t3
    bnez    v0, @@return
    nop
@@next_other:
    addiu   t8, t8, -1
    bnez    t8, @@other
    addiu   t7, t7, C_SIZE
@@next_place:
    addiu   s3, s3, 1
    sltiu   v0, s3, ARMOR_KINDS
    bnez    v0, @@place
    nop

    ; A piece can give to one skill and take from another, so the above does not see every one that could be
    ; left out: no part of the places may be enough. s3 = those that stay, a bit each; t8 = all with a piece
    li      t0, ARMOR_KINDS - 1
    li      t8, 0
@@used:
    sll     v0, t0, 2
    addu    v0, v0, sp
    lw      v0, F_VALUES(v0)
    sltu    v0, zero, v0
    sll     t8, t8, 1
    or      t8, t8, v0
    bnez    t0, @@used
    addiu   t0, t0, -1
    li      s3, 30
@@fewer:
    and     v0, s3, t8
    beq     v0, t8, @@next_fewer    ; that is all of them
    li      t0, 0
    li      t5, 0
    li      t6, 0
    li      t7, 0
@@stays:
    srlv    v0, s3, t0
    andi    v0, v0, 1
    beqz    v0, @@next_stays
    sll     v1, t0, 2
    addu    v1, v1, sp
    andi    v0, s3, 1
    bnez    v0, @@counts
    lw      t1, F_TORSO(v1)
    addu    v0, sp, t0
    lbu     v0, F_INDEX(v0)
    beqz    t1, @@counts
    nop
    beq     v0, t1, @@next_stays    ; without the chest Torso Inc gives nothing
    nop
@@counts:
    lb      v0, F_VALUES(v1)
    addu    t5, t5, v0
    lb      v0, F_VALUES+1(v1)
    addu    t6, t6, v0
    lb      v0, F_VALUES+2(v1)
    addu    t7, t7, v0
@@next_stays:
    addiu   t0, t0, 1
    sltiu   v0, t0, ARMOR_KINDS
    bnez    v0, @@stays
    lw      v0, S_NEED(s6)
    slt     v0, t5, v0
    bnez    v0, @@next_fewer
    lw      v0, S_NEED+4(s6)
    slt     v0, t6, v0
    bnez    v0, @@next_fewer
    lw      v0, S_NEED+8(s6)
    slt     v0, t7, v0
    beqz    v0, @@return
    nop
@@next_fewer:
    addiu   s3, s3, -1
    bgez    s3, @@fewer
    nop

    move    s5, ra
    jal     RankWay
    move    a0, sp
    move    ra, s5
    move    t0, v0                  ; the lower the better
    sltiu   v0, s7, WAYS_MOST
    beqz    v0, @@full
    move    t2, s7
    b       @@from
    addiu   s7, s7, 1
@@full:
    li      t2, WAYS_MOST - 1
    li      v0, Ways + (WAYS_MOST/WAYS_IN_GAP - 1)*512 + (WAYS_IN_GAP - 1)*WAY_SIZE
    lhu     v0, W_ORDER(v0)
    sltu    v0, t0, v0
    beqz    v0, @@return
    nop
@@from:
    move    t9, ra
    jal     WayAt
    move    a0, t2
    move    ra, t9
    move    t3, v0
@@up:
    beqz    t2, @@put
    nop
    li      v0, Ways
    subu    v0, t3, v0
    andi    v0, v0, 511
    bnez    v0, @@above
    addiu   t4, t3, -WAY_SIZE       ; the one before it
    addiu   t4, t4, -(512 - GAP_SIZE)
@@above:
    lhu     v0, W_ORDER(t4)
    sltu    v0, t0, v0
    beqz    v0, @@put
    addiu   t2, t2, -1
    lw      v0, 0(t4)
    lw      v1, 4(t4)
    sw      v0, 0(t3)
    sw      v1, 4(t3)
    b       @@up
    move    t3, t4
@@put:
    lw      v0, F_INDEX(sp)
    sw      v0, 0(t3)
    lbu     v0, F_INDEX+4(sp)
    sh      v0, 4(t3)
    sh      t0, W_ORDER(t3)
@@return:
    jr      ra
    nop

; (a0 = number): v0 = this way. They are in gaps of the table of letters. Changes only v1 besides.
.definelabel Ways, GAPS + WAYS_GAP*512
WayAt:
    li      v1, WAYS_IN_GAP
    divu    a0, v1
    mflo    v0
    mfhi    v1
    sll     v0, v0, 9
    sll     v1, v1, 3               ; * WAY_SIZE
    addu    v0, v0, v1
    li      v1, Ways
    jr      ra
    addu    v0, v0, v1

; s2 = Screens: the way T_RESULT, with the best piece on each of its places, goes to WayNeed and WayPieces
ShowWay:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    jal     WayAt
    lw      a0, T_RESULT(s2)
    move    s4, v0
    li      v0, -1
    sw      v0, T_PLACE(s2)
    li      s3, 0
@@need:
    addu    v0, s4, s3
    lbu     t0, 0(v0)
    li      t1, 0
    beqz    t0, @@set
    li      t3, 0
    jal     ClassesOf
    move    a0, s3
    sll     t0, t0, 3               ; * C_SIZE
    addu    v0, v0, t0
    lw      t1, 0(v0)
    move    t3, t1
    li      t2, WayNeed
    srl     v0, t1, 24
    bnezl   v0, @@needed            ; Torso Inc: what the chest has to give
    lw      t1, 0(t2)
@@needed:
    lui     v0, 0x0100              ; something is needed here
    or      t1, t1, v0
    lw      v0, T_PLACE(s2)
    bltzl   v0, @@set
    sw      s3, T_PLACE(s2)
@@set:
    li      t2, WayNeed
    sll     v0, s3, 2
    addu    t2, t2, v0
    sw      t1, 0(t2)
    sw      t3, 4*ARMOR_KINDS(t2)
    li      t2, WayPieces
    sll     v0, s3, 1
    addu    t2, t2, v0
    sh      zero, 0(t2)
    addiu   s3, s3, 1
    sltiu   v0, s3, ARMOR_KINDS
    bnez    v0, @@need
    nop
    li      s3, 0
@@piece:
    li      t2, WayNeed
    sll     v0, s3, 2
    addu    t2, t2, v0
    lw      v0, 0(t2)
    beqz    v0, @@next_piece
    move    a0, s3
    jal     ScanPlace
    li      a1, 0
    move    a1, v0
    jal     PutPiece
    move    a0, s3
@@next_piece:
    addiu   s3, s3, 1
    sltiu   v0, s3, ARMOR_KINDS
    bnez    v0, @@piece
    nop
    jal     ScanChosen
    nop
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; What fits on the chosen place T_PLACE, around the piece that is there: v0 = 0 if it is free
ScanChosen:
    lw      a0, T_PLACE(s2)
    li      v0, WayPieces
    sll     v1, a0, 1
    addu    v0, v0, v1
    lhu     a1, 0(v0)
    bnez    a1, ScanPlace
    li      v0, 0
    jr      ra
    nop

; (a0 = part, a1 = the piece on it or 0): fills Scan. v0 = the ID of the first one
ScanPlace:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s3, 0x10(sp)
    sw      s4, 0x0C(sp)
    sw      s5, 0x08(sp)
    move    s1, a0
    li      v0, SearchKinds
    addu    v0, v0, a0
    lbu     s0, 0(v0)
    li      t0, Scan
    li      v0, -1
    sw      v0, SC_FIRST(t0)
    sw      zero, SC_LAST(t0)
    sw      v0, SC_NEXT(t0)
    sw      zero, SC_BEFORE(t0)
    sw      zero, SC_COUNT(t0)
    sw      zero, SC_RANK(t0)
    beqz    a1, @@all
    li      s5, 0
    jal     UsePiece
    move    a0, s0
    move    s5, v0                  ; the key of the one that is there
@@all:
    sll     v0, s0, 1
    li      v1, ArmorCounts
    addu    v1, v1, v0
    lhu     s4, 0(v1)
    li      s3, 1
@@piece:
    move    a0, s0
    jal     UsePiece
    move    a1, s3
    beqz    v0, @@next
    nop
    move    a1, v0
    jal     Suits
    move    a0, s1
    beqz    v0, @@next
    move    v0, a1
    li      t0, Scan
    lw      v1, SC_COUNT(t0)
    addiu   v1, v1, 1
    sw      v1, SC_COUNT(t0)
    lw      v1, SC_FIRST(t0)
    sltu    v1, v0, v1
    bnezl   v1, @@not_first
    sw      v0, SC_FIRST(t0)
@@not_first:
    lw      v1, SC_LAST(t0)
    sltu    v1, v1, v0
    bnezl   v1, @@not_last
    sw      v0, SC_LAST(t0)
@@not_last:
    beq     v0, s5, @@next
    sltu    v1, v0, s5
    beqz    v1, @@after
    lw      v1, SC_RANK(t0)
    addiu   v1, v1, 1
    sw      v1, SC_RANK(t0)
    lw      v1, SC_BEFORE(t0)
    sltu    v1, v1, v0
    bnezl   v1, @@next
    sw      v0, SC_BEFORE(t0)
    b       @@next
    nop
@@after:
    lw      v1, SC_NEXT(t0)
    sltu    v1, v0, v1
    bnezl   v1, @@next
    sw      v0, SC_NEXT(t0)
@@next:
    addiu   s4, s4, -1
    bnez    s4, @@piece
    addiu   s3, s3, 1
    li      t0, Scan
    lw      v0, SC_FIRST(t0)
    andi    v0, v0, KEY_ID
    lw      s5, 0x08(sp)
    lw      s4, 0x0C(sp)
    lw      s3, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a1 = 1 or -1): another piece on the chosen place, around at the ends. v0 = 0 if there is no other
SwapPiece:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     ScanChosen
    sw      a1, 0x08(sp)
    beqz    v0, @@return
    nop
    li      t0, Scan
    lw      v1, SC_COUNT(t0)
    sltiu   v1, v1, 2
    bnez    v1, @@return
    li      v0, 0
    lw      a1, 0x08(sp)
    bltz    a1, @@back
    li      v1, -1
    lw      v0, SC_NEXT(t0)
    beql    v0, v1, @@put
    lw      v0, SC_FIRST(t0)
    b       @@put
    nop
@@back:
    lw      v0, SC_BEFORE(t0)
    beqzl   v0, @@put
    lw      v0, SC_LAST(t0)
@@put:
    andi    v0, v0, KEY_ID
    move    a1, v0
    jal     PutPiece
    lw      a0, T_PLACE(s2)
    jal     ScanChosen              ; its number in the row
    nop
    li      v0, 1
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
