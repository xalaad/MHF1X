; The search for armor sets, part of screens.asm. Every part of the body gets a list of candidates: the
; pieces that count for the chosen skills, without those that another one beats in points and in defense.
; Then all combinations are tried, leaving out early what can no longer reach the points, or enough defense
; for a place among the best sets.

; In the frame of SearchSets
F_TREES         equ 0               ; u8 x 3; 0 = nothing chosen, no piece has it
F_NEED          equ 4               ; s32 x 3
F_USE           equ 16              ; the bits a piece must have
F_COUNTS        equ 20              ; u32 candidates x 5
F_MOST          equ 40              ; per part, 16 bytes: s32 points x 3, defense, the most of any candidate
F_TORSO         equ 120             ; u32 x 5: a candidate has Torso Inc
F_REST          equ 140             ; per part, 16 bytes: the most that this one and those after it can add
F_SUMS          equ 236             ; the same shape: what the parts before it have
F_NEXT          equ 332             ; u32 x 5: the candidate to try next
F_IDS           equ 352             ; u16 x 5
F_STEPS         equ 364
F_NEW           equ 368             ; s8 points x 3, defense, ID, Torso Inc: as a candidate
F_CHEST         equ 376             ; the chest's points, as a candidate
F_SAVED         equ 384
F_SIZE          equ 432

; s2 = Screens: fills Results. v0 = how many, or -2 if no skill was chosen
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
    li      s7, 0                   ; results
    move    a0, sp
    li      a1, 0
    jal     ClearBytes
    li      a2, F_SAVED

    li      t0, ScreensKeep
    li      t1, 0
    li      t5, 0                   ; skills chosen
@@skill:
    addu    v0, t0, t1
    lbu     v0, 0(v0)
    sll     t3, t1, 2
    addu    t3, t3, sp
    beqz    v0, @@no_skill
    li      v1, -999
    sll     v1, v0, 1
    addu    v0, v0, v1              ; * PICK_SIZE
    li      v1, Skills - PICK_SIZE
    addu    v0, v0, v1
    lbu     t4, 0(v0)
    addu    t2, sp, t1
    sb      t4, F_TREES(t2)
    lbu     v1, 1(v0)
    addiu   t5, t5, 1
@@no_skill:
    sw      v1, F_NEED(t3)
    addiu   t1, t1, 1
    sltiu   v0, t1, 3
    bnez    v0, @@skill
    nop
    beqz    t5, @@return
    li      s7, -2

    li      s7, 0
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_FEMALE(v0)
    sltu    v0, zero, v0
    addiu   v0, v0, 1               ; 1 male, 2 female
    lbu     v1, FORM_BOWGUN(t0)
    li      t1, 4
    sllv    v1, t1, v1              ; 4 melee, 8 bowguns
    or      v0, v0, v1
    sw      v0, F_USE(sp)

    ; The candidates of each part: s0 = part, s1 = kind, s3 = record, s4 = ID, s5 = its list, s6 = pieces left
    li      s0, 0
@@part:
    li      v0, SearchKinds
    addu    v0, v0, s0
    lbu     s1, 0(v0)
    sll     v0, s1, 2
    li      v1, ArmorTables
    addu    v1, v1, v0
    lw      s3, 0(v1)
    sll     v0, s1, 1
    li      v1, ArmorCounts
    addu    v1, v1, v0
    lhu     s6, 0(v1)
    li      v0, CANDIDATE_MOST*C_SIZE
    mult    s0, v0
    mflo    v0
    li      s5, Candidates
    addu    s5, s5, v0
    sw      zero, F_NEW(sp)         ; first: nothing on this part
    jal     AddCandidate
    sw      zero, F_NEW+4(sp)
    li      s4, 1
@@piece:
    addiu   s3, s3, ARMOR_SIZE
    lbu     v0, ARMOR_USE(s3)
    lw      v1, F_USE(sp)
    and     v0, v0, v1
    bne     v0, v1, @@next_piece
    nop
    li      t0, ScreensKeep
    lbu     v0, ARMOR_RARITY(s3)
    lbu     v1, FORM_RARITY(t0)
    sltu    v0, v0, v1
    beqz    v0, @@next_piece
    move    a0, s1                  ; only what the hunter has or the smith makes: now, or at all
    jal     GearBit
    move    a1, s4
    li      t0, Owned
    addu    t0, t0, v0
    lbu     t1, 0(t0)
    li      v0, ScreensKeep
    lbu     v0, FORM_MINE(v0)
    bnezl   v0, @@made
    lbu     t0, ARMOR_KINDS*GEAR_BITS(t0)
    lbu     t0, 2*ARMOR_KINDS*GEAR_BITS(t0)
@@made:
    or      t0, t0, t1
    and     t0, t0, v1
    beqz    t0, @@next_piece
    nop
    sw      zero, F_NEW(sp)
    sw      zero, F_NEW+4(sp)
    li      t0, 5
    addiu   t1, s3, ARMOR_SKILLS
@@points:
    lbu     t2, 0(t1)
    beqz    t2, @@next_points
    lb      t3, 1(t1)
    li      v0, TREE_TORSO_INC
    bne     t2, v0, @@trees
    li      v0, 1
    sb      v0, F_NEW+C_TORSO(sp)
@@trees:
    li      t4, 0
@@tree:
    addu    t5, sp, t4
    lbu     v0, F_TREES(t5)
    bne     v0, t2, @@next_tree
    lb      v0, F_NEW(t5)
    addu    v0, v0, t3
    sb      v0, F_NEW(t5)
@@next_tree:
    addiu   t4, t4, 1
    sltiu   v0, t4, 3
    bnez    v0, @@tree
    nop
@@next_points:
    addiu   t0, t0, -1
    bnez    t0, @@points
    addiu   t1, t1, 2
    li      t4, 0                   ; more points than needed count as needed
@@cap:
    addu    t5, sp, t4
    lb      v0, F_NEW(t5)
    sll     t6, t4, 2
    addu    t6, t6, sp
    lw      v1, F_NEED(t6)
    slt     t7, v0, v1
    bnez    t7, @@capped
    slti    t7, v1, 0
    bnez    t7, @@capped            ; not chosen
    nop
    sb      v1, F_NEW(t5)
@@capped:
    addiu   t4, t4, 1
    sltiu   v0, t4, 3
    bnez    v0, @@cap
    nop
    lbu     v0, ARMOR_DEFENSE(s3)
    sb      v0, F_NEW+C_DEFENSE(sp)
    jal     AddCandidate
    sh      s4, F_NEW+C_ID(sp)
@@next_piece:
    addiu   s6, s6, -1
    bnez    s6, @@piece
    addiu   s4, s4, 1

    ; The most points and defense here
    sll     t0, s0, 2
    addu    t0, t0, sp
    lw      t1, F_COUNTS(t0)
    sll     t2, s0, 4
    addu    t2, t2, sp
    li      v0, -999
    sw      v0, F_MOST(t2)
    sw      v0, F_MOST+4(t2)
    sw      v0, F_MOST+8(t2)
    move    t3, s5
@@candidate:
    lbu     v0, C_TORSO(t3)
    beqz    v0, @@plain
    li      t4, 0
    b       @@defense
    sw      v0, F_TORSO(t0)
@@plain:
    addu    t5, t3, t4
    lb      v0, 0(t5)
    sll     t6, t4, 2
    addu    t6, t6, t2
    lw      v1, F_MOST(t6)
    slt     v1, v1, v0
    beqz    v1, @@not_more
    nop
    sw      v0, F_MOST(t6)
@@not_more:
    addiu   t4, t4, 1
    sltiu   v0, t4, 3
    bnez    v0, @@plain
    nop
@@defense:
    lbu     v0, C_DEFENSE(t3)
    lw      v1, F_MOST+12(t2)
    slt     v1, v1, v0
    beqz    v1, @@next_candidate
    nop
    sw      v0, F_MOST+12(t2)
@@next_candidate:
    addiu   t1, t1, -1
    bnez    t1, @@candidate
    addiu   t3, t3, C_SIZE
    addiu   s0, s0, 1
    sltiu   v0, s0, ARMOR_KINDS
    bnez    v0, @@part
    nop

    ; All combinations: s0 = part, s1 = its F_ words, s3 = candidate, s4 = its F_ of 16 bytes
    li      s0, 0
    li      v0, SEARCH_STEPS
    sw      v0, F_STEPS(sp)
@@try:
    sll     s1, s0, 2
    addu    s1, s1, sp
    sll     s4, s0, 4
    addu    s4, s4, sp
    lw      t0, F_NEXT(s1)
    lw      t1, F_COUNTS(s1)
    bne     t0, t1, @@candidate_here
    addiu   t1, t0, 1
    sw      zero, F_NEXT(s1)        ; back to the part before
    beqz    s0, @@return
    nop
    b       @@try
    addiu   s0, s0, -1
@@candidate_here:
    sw      t1, F_NEXT(s1)
    lw      v0, F_STEPS(sp)
    beqz    v0, @@return
    addiu   v0, v0, -1
    sw      v0, F_STEPS(sp)
    li      v1, CANDIDATE_MOST*C_SIZE
    mult    s0, v1
    mflo    v1
    li      s3, Candidates
    addu    s3, s3, v1
    sll     t0, t0, 3               ; * C_SIZE
    addu    s3, s3, t0
    bnez    s0, @@not_chest
    lw      v0, 0(s3)
    sw      v0, F_CHEST(sp)
    ; What the parts after the chest can still add, now that the chest's points are known
    li      t0, 4
    sll     t1, t0, 4
    addu    t1, t1, sp
    sw      zero, F_REST+16(t1)
    sw      zero, F_REST+20(t1)
    sw      zero, F_REST+24(t1)
    sw      zero, F_REST+28(t1)
@@rest_part:
    sll     t2, t0, 2
    addu    t2, t2, sp
    lw      t2, F_TORSO(t2)
    li      t3, 0
@@rest:
    addu    t4, sp, t3
    lb      t5, F_CHEST(t4)
    sll     t4, t3, 2
    addu    t4, t4, t1
    lw      v0, F_MOST(t4)
    beqz    t2, @@rest_set
    slt     v1, v0, t5
    beqz    v1, @@rest_set
    nop
    move    v0, t5
@@rest_set:
    lw      v1, F_REST+16(t4)
    addu    v0, v0, v1
    sw      v0, F_REST(t4)
    addiu   t3, t3, 1
    sltiu   v0, t3, 3
    bnez    v0, @@rest
    nop
    lw      v0, F_MOST+12(t1)
    lw      v1, F_REST+28(t1)
    addu    v0, v0, v1
    sw      v0, F_REST+12(t1)
    addiu   t0, t0, -1
    bnez    t0, @@rest_part
    addiu   t1, t1, -16
@@not_chest:
    lbu     v0, C_TORSO(s3)
    beqz    v0, @@points_from
    move    t0, s3
    addiu   t0, sp, F_CHEST
@@points_from:
    li      t1, 0
@@sum:
    addu    t2, t0, t1
    lb      t2, 0(t2)
    sll     t3, t1, 2
    addu    t4, t3, s4
    lw      v0, F_SUMS(t4)
    addu    v0, v0, t2
    sw      v0, F_SUMS+16(t4)
    lw      v1, F_REST+16(t4)
    addu    v0, v0, v1
    addu    t3, t3, sp
    lw      v1, F_NEED(t3)
    slt     v0, v0, v1
    bnez    v0, @@try               ; too few, whatever follows
    addiu   t1, t1, 1
    sltiu   v0, t1, 3
    bnez    v0, @@sum
    nop
    lbu     t2, C_DEFENSE(s3)
    lw      v0, F_SUMS+12(s4)
    addu    t2, t2, v0
    sw      t2, F_SUMS+28(s4)
    sltiu   v0, s7, SETS_MOST
    bnez    v0, @@good
    lw      v1, F_REST+28(s4)
    addu    v1, v1, t2
    li      v0, Results + (SETS_MOST - 1)*ARMOR_SET
    lhu     v0, 10(v0)
    slt     v0, v0, v1
    beqz    v0, @@try               ; not better than the worst set
@@good:
    lhu     v0, C_ID(s3)
    sll     v1, s0, 1
    addu    v1, v1, sp
    sh      v0, F_IDS(v1)
    li      v0, ARMOR_KINDS - 1
    bnel    s0, v0, @@try
    addiu   s0, s0, 1

    ; A set: t2 = its defense. The list goes from the highest down.
    sltiu   v0, s7, SETS_MOST
    beqz    v0, @@worst
    move    t0, s7
    b       @@place
    addiu   s7, s7, 1
@@worst:
    li      t0, SETS_MOST - 1
@@place:
    li      v0, ARMOR_SET
    mult    t0, v0
    mflo    v0
    li      t1, Results
    addu    t1, t1, v0
@@up:
    beqz    t0, @@put
    lhu     v0, 10 - ARMOR_SET(t1)
    slt     v0, v0, t2
    beqz    v0, @@put
    addiu   t0, t0, -1
    lw      v0, 0 - ARMOR_SET(t1)
    lw      v1, 4 - ARMOR_SET(t1)
    lw      t3, 8 - ARMOR_SET(t1)
    sw      v0, 0(t1)
    sw      v1, 4(t1)
    sw      t3, 8(t1)
    b       @@up
    addiu   t1, t1, -ARMOR_SET
@@put:
    lw      v0, F_IDS(sp)
    lw      v1, F_IDS+4(sp)
    lhu     t3, F_IDS+8(sp)
    sw      v0, 0(t1)
    sw      v1, 4(t1)
    sh      t3, 8(t1)
    b       @@try
    sh      t2, 10(t1)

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

; Puts F_NEW into the list s5 of part s0, unless another candidate is at least as good in everything; takes
; out those it beats. sp = the frame of SearchSets.
AddCandidate:
    sll     t0, s0, 2
    addu    t0, t0, sp
    lw      t1, F_COUNTS(t0)
    li      t2, 0
    move    t3, s5
@@next:
    beq     t2, t1, @@add
    lbu     v0, C_TORSO(t3)
    lbu     v1, F_NEW+C_TORSO(sp)
    bne     v0, v1, @@skip          ; they can't be compared
    li      t4, 1                   ; the old one is as good
    li      t5, 1                   ; the new one is
    li      t6, 0
@@compare:
    addu    t7, t3, t6
    lb      v0, 0(t7)
    addu    t7, sp, t6
    lb      v1, F_NEW(t7)
    slt     t7, v0, v1
    bnezl   t7, @@other_way
    li      t4, 0
@@other_way:
    slt     t7, v1, v0
    bnezl   t7, @@next_value
    li      t5, 0
@@next_value:
    addiu   t6, t6, 1
    sltiu   v0, t6, 3
    bnez    v0, @@compare
    nop
    lbu     v0, C_DEFENSE(t3)
    lbu     v1, F_NEW+C_DEFENSE(sp)
    sltu    t7, v0, v1
    bnezl   t7, @@compared
    li      t4, 0
@@compared:
    sltu    t7, v1, v0
    bnezl   t7, @@decide
    li      t5, 0
@@decide:
    bnez    t4, @@return
    nop
    beqz    t5, @@skip
    nop
    addiu   t1, t1, -1              ; the last one takes its place
    sll     v0, t1, 3
    addu    v0, v0, s5
    lw      v1, 0(v0)
    lw      v0, 4(v0)
    sw      v1, 0(t3)
    b       @@next
    sw      v0, 4(t3)
@@skip:
    addiu   t2, t2, 1
    b       @@next
    addiu   t3, t3, C_SIZE
@@add:
    sltiu   v0, t1, CANDIDATE_MOST
    beqz    v0, @@return
    nop
    sll     v0, t1, 3
    addu    v0, v0, s5
    lw      v1, F_NEW(sp)
    sw      v1, 0(v0)
    lw      v1, F_NEW+4(sp)
    sw      v1, 4(v0)
    addiu   t1, t1, 1
@@return:
    jr      ra
    sw      t1, F_COUNTS(t0)
