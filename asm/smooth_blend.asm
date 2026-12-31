; What the picture in between shows (smooth.asm): everything that moves, halfway between the last frame and this one.

; (a0 = object, a1 = list): follows the list as the graphics chip does and keeps its matrices and flat pieces.
; v0 = the number of matrices and 1 more, or 0 if it could not be read. The parts outside of the graphics
; object are the models' own and have none.
; t0 = place, t1 = upper address bits, t2 = matrix, t3 = the first without a key, t4 = matrices, t5 = steps left
; s0 = the corners' step, place and kind (0 = not flat), s1 = kind of corners, s2 = where they are,
; s3 = texture, s4 = flat piece, s5 = flat pieces
SmoothCollect:
    addiu   sp, sp, -0x20
    sw      s0, 0x1C(sp)
    sw      s1, 0x18(sp)
    sw      s2, 0x14(sp)
    sw      s3, 0x10(sp)
    sw      s4, 0x0C(sp)
    sw      s5, 0x08(sp)
    li      t2, Matrices
    li      s4, Flat
    beqz    a1, @@room
    nop
    li      t2, Matrices + MATRICES_MOST*M_SIZE
    li      s4, Flat + FLAT_MOST*PIECE_SIZE
@@room:
    li      v0, GFX_END
    addu    t9, a0, v0
    move    t3, t2
    sll     v0, a1, 2
    addu    v0, v0, a1
    sll     v0, v0, 5
    addu    v0, v0, a0
    addiu   t0, v0, 8               ; its head
    li      t1, 0
    li      t4, 0
    li      t5, 60000
    li      s0, 0
    li      s1, 0
    li      s2, 0
    li      s3, 0
    li      s5, 0
    li      a2, 0xA0
    li      a3, 0x2A                ; 2A bone, 3A world
@@next:
    lw      v0, 0(t0)
    addiu   t5, t5, -1
    beqz    t5, @@failed
    srl     v1, v0, 24
    sltiu   t6, v1, 0x13
    bnez    t6, @@low
    addiu   t0, t0, 4
    andi    t6, v1, 0xEF
    beq     t6, a3, @@matrix
    nop
    beql    v1, a2, @@next
    move    s3, v0                  ; texture
    b       @@next
    nop
@@low:
    li      t6, 0x10                ; upper address bits
    beql    v1, t6, @@next
    move    t1, v0
    li      t6, 0x04
    beq     v1, t6, @@draw
    li      t6, 0x12
    beq     v1, t6, @@kind
    li      t6, 0x01                ; vertices
    beq     v1, t6, @@address
    li      t6, 0x08                ; jump
    beq     v1, t6, @@address
    li      t6, 0x0A                ; call
    beq     v1, t6, @@address
    li      t6, 0x0C                ; end
    beq     v1, t6, @@done
    li      t6, 0x0B                ; return: not in the game's lists
    bne     v1, t6, @@next
    nop
@@failed:
    li      t4, -1
    li      s5, 0
@@done:
    li      v0, SmoothFlat
    sll     v1, a1, 2
    addu    v0, v0, v1
    sw      s5, 0(v0)
    addiu   v0, t4, 1
    lw      s0, 0x1C(sp)
    lw      s1, 0x18(sp)
    lw      s2, 0x14(sp)
    lw      s3, 0x10(sp)
    lw      s4, 0x0C(sp)
    lw      s5, 0x08(sp)
    jr      ra
    addiu   sp, sp, 0x20

@@address:
    ext     t6, t1, 16, 4
    sll     t6, t6, 24
    ins     t6, v0, 0, 24
    li      t8, 0x08
    sltu    t7, t6, a0
    bnez    t7, @@outside
    sltu    t7, t6, t9
    beqz    t7, @@outside
    nop
    beql    v1, t8, @@next
    move    t0, t6                  ; jump
    move    s2, t6
    b       @@key
    li      t6, 1                   ; drawn from the list: the address is not the same in both
@@outside:
    beq     v1, t8, @@done          ; the end is a fixed piece
    li      s2, 0
    li      t7, 0x0A
    bne     v1, t7, @@key
    nop
    li      s0, 0                   ; a called part leaves its own kind of corners and texture
    move    s3, t6
@@key:
    sltu    t7, t3, t2
    beqz    t7, @@next
    nop
    sw      t6, M_KEY(t3)
    b       @@key
    addiu   t3, t3, M_SIZE

@@matrix:
    sltiu   t6, t4, MATRICES_MOST
    beqz    t6, @@failed
    addiu   v1, v1, 1
    lw      t6, 0(t0)
    srl     t6, t6, 24
    bne     t6, v1, @@failed
    addiu   t4, t4, 1
    sw      zero, M_KEY(t2)
    sw      t0, M_AT(t2)
    sw      v0, M_COMMAND(t2)
    sw      zero, M_CHANGED(t2)
    li      t6, 12
@@number:
    lw      v0, 0(t0)
    addiu   t6, t6, -1
    sw      v0, M_NUMBERS(t2)
    addiu   t0, t0, 4
    bnez    t6, @@number
    addiu   t2, t2, 4
    b       @@next
    addiu   t2, t2, M_SIZE - 48

; What the corners have, in this order: part of the texture, colour, place
@@kind:
    ext     s1, v0, 0, 24
    li      s0, 0
    srl     t6, s1, 23
    beqz    t6, @@next              ; in the world
    nop
    li      t6, 0x1FFE60            ; weights, normals, index, morphing
    and     t6, t6, s1
    bnez    t6, @@next
    andi    t6, s1, 3
    li      t7, 1
    beq     t6, t7, @@next
    li      t8, 2                   ; what the size is a multiple of, less 0
    sltiu   v1, t6, 1
    xori    v1, v1, 1
    sll     v1, v1, 2               ; 4 bytes of two u16
    li      t7, 3
    bne     t6, t7, @@colour
    nop
    li      v1, 8
    li      t8, 4
@@colour:
    ext     t6, s1, 2, 3
    beqz    t6, @@place
    sltiu   t7, t6, 4
    bnez    t7, @@next
    li      t7, 7
    bne     t6, t7, @@place
    addiu   v1, v1, 2
    addiu   v1, v1, 2
    li      t8, 4
@@place:
    ext     t6, s1, 7, 2
    li      t7, 2
    beq     t6, t7, @@size
    addiu   t7, v1, 6
    li      t7, 3
    bne     t6, t7, @@next
    li      t8, 4
    addiu   v1, v1, 3
    ins     v1, zero, 0, 2
    addiu   t7, v1, 12
    lui     s0, 1
@@size:
    addu    t7, t7, t8
    addiu   t7, t7, -1
    subu    t8, zero, t8
    and     t7, t7, t8
    or      s0, s0, t7
    sll     v1, v1, 8
    b       @@next
    or      s0, s0, v1

@@draw:
    beqz    s0, @@next
    andi    t6, v0, 0xFFFF
    beqz    s2, @@next
    addiu   t7, t6, -1
    sltiu   t7, t7, FLAT_CORNERS
    beqz    t7, @@next
    sltiu   t7, s5, FLAT_MOST
    beqz    t7, @@next
    ext     t7, v0, 0, 19
    sll     t8, s1, 20
    or      t7, t7, t8
    sw      t7, PIECE_KEY(s4)
    sw      s3, PIECE_TEXTURE(s4)
    andi    t8, s1, 3
    sw      zero, PIECE_PART_1(s4)
    beqz    t8, @@parts_set
    sw      zero, PIECE_PART_2(s4)
    andi    v1, s0, 0xFF
    addiu   t7, t6, -1
    mult    t7, v1
    mflo    v1
    addu    v1, v1, s2              ; the last corner
    lhu     t7, 0(s2)
    lhu     t8, 2(s2)
    ins     t7, t8, 16, 16
    sw      t7, PIECE_PART_1(s4)
    lhu     t7, 0(v1)
    lhu     t8, 2(v1)
    ins     t7, t8, 16, 16
    sw      t7, PIECE_PART_2(s4)
@@parts_set:
    ext     v1, s0, 8, 8
    addu    v1, v1, s2
    sw      v1, PIECE_AT(s4)
    sw      s0, PIECE_STEP(s4)
    sb      t6, PIECE_CORNERS(s4)
    sw      zero, PIECE_MATCH(s4)
    sw      zero, PIECE_MOVED(s4)
    andi    t8, s0, 0xFF
    srl     v0, s0, 16
    move    s2, s4
@@corner:
    bnez    v0, @@floats
    addiu   t6, t6, -1
    lh      t7, 0(v1)
    mtc1    t7, f4
    lh      t7, 2(v1)
    mtc1    t7, f5
    cvt.s.w f4, f4
    b       @@place_set
    cvt.s.w f5, f5
@@floats:
    lwc1    f4, 0(v1)
    lwc1    f5, 4(v1)
@@place_set:
    swc1    f4, PIECE_PLACES(s2)
    swc1    f5, PIECE_PLACES+4(s2)
    addiu   s2, s2, 8
    bnez    t6, @@corner
    addu    v1, v1, t8
    li      s2, 0
    addiu   s5, s5, 1
    b       @@next
    addiu   s4, s4, PIECE_SIZE

; (a0 = the finished list): puts matrices and flat pieces halfway between the last frame and this one into the
; list. v0 = how many.
; People in town share their models, and they come into view and leave it, so a bone's place in the list says
; little. Every bone looks at the one behind its neighbour's partner first. If that is far away or something else,
; it takes the nearest one of all that draw the same.
; t0 = matrix of this frame, t1 = how many left, t2 = the next in order of the last frame, t3 = behind its last,
; t4 = the one to compare, t5 = the nearest one, f17 = how far it is, t6 = key, t7 = command, t8 = the next to try,
; t9 = how many are changed, s0 = matrices of the last frame, s1 = 1 if only one draws the same
SmoothBlend:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a0, 0x18(sp)
    sw      s0, 0x14(sp)
    sw      s1, 0x10(sp)
    li      v1, SmoothCounts
    sll     v0, a0, 2
    addu    v0, v0, v1
    lw      t1, 0(v0)
    xori    a2, a0, 1
    sll     v0, a2, 2
    addu    v0, v0, v1
    lw      t3, 0(v0)
    addiu   t1, t1, -1
    addiu   t3, t3, -1
    li      t0, Matrices
    li      t2, Matrices + MATRICES_MOST*M_SIZE
    beqz    a0, @@rooms
    nop
    move    v0, t0
    move    t0, t2
    move    t2, v0
@@rooms:
    jal     WorldBlend
    nop
    bnez    v1, @@matrices_done     ; the camera has jumped: what it looks at stays where it is, too
    move    t9, v0
    beqz    t1, @@matrices_done
    nop
    jal     BoneIndex
    move    s0, t2
    lui     v0, 0x3F00              ; 0.5
    mtc1    v0, f10
    li.s    f11, 0.3                ; the same one for sure: turned by up to 95 degrees or so
    li.s    f12, 0.9                ; else: 30
    li.s    f13, BONE_NEAR
    li.s    f14, 2.5
    li.s    f15, 1.2
    li.s    f16, 155.0              ; how far it may have gone
    li.s    f18, 305.0              ; in order
@@matrix:
    lw      t7, M_COMMAND(t0)
    li      v1, 0x2A
    srl     v0, t7, 24
    bne     v0, v1, @@next          ; WorldBlend's
    lw      t6, M_KEY(t0)
    beqz    t6, @@next              ; nothing is drawn with it
    li      t5, 0
    li      s1, 0
@@in_order:
    sltu    v0, t2, t3
    beqz    v0, @@search
    lw      v0, M_COMMAND(t2)
    srl     v0, v0, 24
    beq     v0, v1, @@bone_there
    lw      v0, M_KEY(t2)
    b       @@in_order
    addiu   t2, t2, M_SIZE
@@bone_there:
    bne     v0, t6, @@search
    lw      v1, M_COMMAND(t2)
    bne     v1, t7, @@search
    nop
    jal     @@compare
    move    t4, t2
    beqz    v0, @@search
    c.le.s  f2, f13
    mov.s   f17, f2
    bc1t    @@take
    move    t5, t4
@@search:
    jal     BoneBucket
    nop
    lw      t8, 0(v0)
    li      s1, 0
    move    a1, t8
@@count:                            ; how many draw the same?
    beqz    a1, @@counted
    nop
    lw      v0, M_KEY(a1)
    bne     v0, t6, @@count_next
    lw      v1, M_COMMAND(a1)
    beql    v1, t7, @@count_next
    addiu   s1, s1, 1
@@count_next:
    subu    v0, a1, s0
    srl     v0, v0, 4
    li      v1, BoneNext
    addu    v0, v0, v1
    b       @@count
    lw      a1, 0(v0)
@@counted:
    xori    s1, s1, 1
    sltiu   s1, s1, 1
@@try:
    beqz    t8, @@tried
    move    t4, t8
    subu    v0, t8, s0
    srl     v0, v0, 4
    li      v1, BoneNext
    addu    v0, v0, v1
    lw      t8, 0(v0)
    lw      v0, M_KEY(t4)
    bne     v0, t6, @@try
    lw      v1, M_COMMAND(t4)
    bne     v1, t7, @@try
    nop
    beq     t4, t2, @@try           ; that was the one in order
    nop
    jal     @@compare
    nop
    beqz    v0, @@try
    nop
    beqz    t5, @@nearest
    c.lt.s  f2, f17
    nop
    bc1f    @@try
    nop
@@nearest:
    mov.s   f17, f2
    b       @@try
    move    t5, t4
@@tried:
    beqz    t5, @@next
    nop
@@take:
    addiu   t2, t5, M_SIZE
    li      a3, 12
    move    a1, t0
    move    a2, t5
    li      v1, 0
@@same:
    lw      v0, M_NUMBERS(a1)
    lw      t4, M_NUMBERS(a2)
    addiu   a1, a1, 4
    addiu   a2, a2, 4
    xor     v0, v0, t4
    addiu   a3, a3, -1
    bnez    a3, @@same
    or      v1, v1, v0
    beqz    v1, @@next              ; it stands still
    lw      a1, M_AT(t0)
    li      v0, 1
    sw      v0, M_CHANGED(t0)
    addiu   t9, t9, 1
    move    a2, t0
    li      a3, 12                  ; every corner of the model gets halfway: nothing comes apart
@@half:
    lw      v0, M_NUMBERS(a2)
    lw      v1, M_NUMBERS(t5)
    srl     t4, v0, 24
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    addiu   a2, a2, 4
    addiu   t5, t5, 4
    add.s   f4, f4, f5
    mul.s   f4, f4, f10
    addiu   a3, a3, -1
    mfc1    v0, f4
    nop
    srl     v0, v0, 8
    ins     v0, t4, 24, 8
    sw      v0, 0(a1)
    bnez    a3, @@half
    addiu   a1, a1, 4
@@next:
    addiu   t1, t1, -1
    bnez    t1, @@matrix
    addiu   t0, t0, M_SIZE
@@matrices_done:
    move    s0, t9
    jal     FlatBlend
    lw      a0, 0x18(sp)
    addu    v0, v0, s0
    lw      s1, 0x10(sp)
    lw      s0, 0x14(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Are t0 and t4 the same thing, a frame apart? v0 = 1 yes, f2 = how far it has gone. The next in order, one that
; is near, and the only one may have turned far, others not. Nothing may have grown or gone too far: then it is
; another one with the same model.
@@compare:
    mtc1    zero, f0                ; how much they point the same way
    mtc1    zero, f1                ; size of this one
    mtc1    zero, f2
    mtc1    zero, f6                ; size of the other
    li      a3, 9
    move    a1, t0
    move    a2, t4
@@turn:
    lw      v0, M_NUMBERS(a1)
    lw      v1, M_NUMBERS(a2)
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    addiu   a1, a1, 4
    addiu   a2, a2, 4
    mul.s   f7, f4, f5
    add.s   f0, f0, f7
    mul.s   f7, f4, f4
    add.s   f1, f1, f7
    mul.s   f7, f5, f5
    addiu   a3, a3, -1
    bnez    a3, @@turn
    add.s   f6, f6, f7
    li      a3, 3
@@place:
    lw      v0, M_NUMBERS(a1)
    lw      v1, M_NUMBERS(a2)
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    addiu   a1, a1, 4
    addiu   a2, a2, 4
    sub.s   f5, f5, f4
    abs.s   f5, f5
    c.lt.s  f2, f5
    nop
    bc1fl   @@not_farther
    nop
    mov.s   f2, f5
@@not_farther:
    addiu   a3, a3, -1
    bnez    a3, @@place
    nop
    mov.s   f3, f16
    mov.s   f8, f11
    mov.s   f9, f14
    bne     t4, t2, @@by_place
    c.le.s  f2, f13
    b       @@judge
    mov.s   f3, f18
@@by_place:
    bnez    s1, @@judge
    nop
    bc1t    @@judge
    nop
    mov.s   f8, f12
    mov.s   f9, f15
@@judge:
    c.le.s  f2, f3
    mul.s   f7, f1, f8
    bc1f    @@another
    li      v0, 0
    c.le.s  f7, f0
    mul.s   f7, f1, f9
    bc1f    @@another
    nop
    c.le.s  f6, f7
    mul.s   f7, f6, f9
    bc1f    @@another
    nop
    c.le.s  f1, f7
    nop
    bc1f    @@another
    nop
    li      v0, 1
@@another:
    jr      ra
    nop

; (t6 = key, t7 = command): v0 = where the first bone that draws the same is written down, or another one
BoneBucket:
    srl     v0, t6, 10
    xor     v0, v0, t6
    srl     v0, v0, 2
    addu    v0, v0, t7
    andi    v0, v0, BONE_BUCKETS - 1
    sll     v0, v0, 2
    li      v1, BoneFirst
    jr      ra
    addu    v0, v0, v1

; (t2 = matrices of the last frame, t3 = how many): writes down which bones draw what, in their order.
; t3 = behind the last one
BoneIndex:
    move    t8, ra
    li      v0, BoneFirst
    li      v1, BONE_BUCKETS
@@empty:
    sw      zero, 0(v0)
    addiu   v1, v1, -1
    bnez    v1, @@empty
    addiu   v0, v0, 4
    sll     t3, t3, 6
    addu    t3, t3, t2
    li      t5, 0x2A
    beq     t3, t2, @@done
    move    t4, t3
@@bone:
    addiu   t4, t4, -M_SIZE
    lw      t7, M_COMMAND(t4)
    srl     v0, t7, 24
    bne     v0, t5, @@bone_next
    lw      t6, M_KEY(t4)
    jal     BoneBucket
    nop
    lw      a1, 0(v0)
    sw      t4, 0(v0)
    subu    v0, t4, t2
    srl     v0, v0, 4
    li      v1, BoneNext
    addu    v0, v0, v1
    sw      a1, 0(v0)
@@bone_next:
    bne     t4, t2, @@bone
    nop
@@done:
    jr      t8
    nop

; What stands in the world: the map, effects, and where the models are. t0, t1 = this frame's matrices and how many,
; t2, t3 = the last one's; all four are kept. v0 = how many are changed, v1 = 1 if the camera has jumped.
; Things with the same model (puffs of dust) come and go and change their order, so they are matched by their
; place: either as seen from the camera (what goes with the hunter), or as the camera's own way moves what stands
; still. That way comes from the map, which is always the first matrix. If the camera jumps, nothing here moves.
WorldBlend:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    sw      s3, 0x0C(sp)
    li      t9, 0
    blez    t1, @@done
    li      t8, 0                   ; 1 = the camera's way is known
    blez    t3, @@done
    lw      v0, M_KEY(t0)
    lw      v1, M_KEY(t2)
    bne     v0, v1, @@lists
    lw      a0, M_COMMAND(t0)
    lw      a1, M_COMMAND(t2)
    bne     a0, a1, @@lists
    srl     a0, a0, 24
    li      a1, 0x3A
    bne     a0, a1, @@lists
    nop
    ; the way: turn = last's axes, turned over, by this one's, by the size of each
    li      a0, WorldWay
    li.s    f13, 0.000001           ; the map is stretched, each axis by its own size
    li.s    f14, 1.0
    move    a2, t2
    li      a1, 3
@@size:
    lw      v0, M_NUMBERS(a2)
    lw      v1, M_NUMBERS+4(a2)
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    lw      v0, M_NUMBERS+8(a2)
    mul.s   f4, f4, f4
    sll     v0, v0, 8
    mtc1    v0, f6
    mul.s   f5, f5, f5
    mul.s   f6, f6, f6
    add.s   f4, f4, f5
    add.s   f4, f4, f6
    c.lt.s  f4, f13
    addiu   a2, a2, 12
    bc1t    @@lists
    div.s   f4, f14, f4
    swc1    f4, 48(a0)
    addiu   a1, a1, -1
    bnez    a1, @@size
    addiu   a0, a0, 4
    li      a0, WorldWay
    li      a1, 0
@@row:
    li      a2, 0
@@column:
    mtc1    zero, f5
    li      a3, 3
    sll     v0, a1, 2
    addu    t4, t2, v0
    sll     v0, a2, 2
    addu    t5, t0, v0
    li      t6, WorldWay + 48
@@sum:
    lw      v0, M_NUMBERS(t4)
    lw      v1, M_NUMBERS(t5)
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f6
    mtc1    v1, f7
    addiu   t4, t4, 12
    addiu   t5, t5, 12
    lwc1    f8, 0(t6)
    addiu   t6, t6, 4
    mul.s   f6, f6, f7
    mul.s   f6, f6, f8
    addiu   a3, a3, -1
    bnez    a3, @@sum
    add.s   f5, f5, f6
    swc1    f5, 0(a0)
    addiu   a0, a0, 4
    addiu   a2, a2, 1
    sltiu   v0, a2, 3
    bnez    v0, @@column
    nop
    addiu   a1, a1, 1
    sltiu   v0, a1, 3
    bnez    v0, @@row
    nop
    li      t8, 1
    sw      zero, 0(a0)
    sw      zero, 4(a0)
    sw      zero, 8(a0)
    addiu   a0, t2, M_NUMBERS + 36
    jal     @@place
    nop
    addiu   a0, t0, M_NUMBERS + 36
    jal     @@numbers
    nop
    sub.s   f0, f4, f0              ; f4-f6 = this one's place, f0-f2 = where the turn puts the last one's
    sub.s   f1, f5, f1
    sub.s   f2, f6, f2
    li      a0, WorldWay
    swc1    f0, 36(a0)
    swc1    f1, 40(a0)
    swc1    f2, 44(a0)
    ; a jump: farther than 1, or turned by more than 13 degrees (by hand it is up to 9)
    mul.s   f0, f0, f0
    mul.s   f1, f1, f1
    mul.s   f2, f2, f2
    add.s   f0, f0, f1
    add.s   f0, f0, f2
    li.s    f1, 1.0
    c.lt.s  f1, f0
    lwc1    f4, 0(a0)
    bc1t    @@jumped
    lwc1    f5, 16(a0)
    lwc1    f6, 32(a0)
    add.s   f4, f4, f5
    add.s   f4, f4, f6
    li.s    f5, 2.949
    c.lt.s  f4, f5
    nop
    bc1t    @@jumped
    nop
@@lists:
    li      s0, WorldNow
    move    a1, t0
    move    a2, t1
    jal     @@list
    li      a3, 0
    move    s1, v0                  ; behind the last of this frame
    li      s2, WorldLast
    move    s0, s2
    move    a1, t2
    move    a2, t3
    jal     @@list
    move    a3, t8
    move    s3, v0
    li      s0, WorldNow
    lui     v0, 0x3F00              ; 0.5
    mtc1    v0, f10
    li.s    f11, 0.8                ; how far one of many may go by itself
    li.s    f12, 2.0                ; the only one
    li.s    f13, 0.3
    li.s    f14, 2.5
    beq     s0, s1, @@done
    nop
@@thing:
    li      t4, 0                   ; the nearest one
    li      t5, 0                   ; how many have the same model
    li.s    f15, 1000000.0
    lw      t6, W_KEY(s0)
    move    t7, s2
@@find:
    beq     t7, s3, @@found
    lw      v0, W_KEY(t7)
    bnel    v0, t6, @@find
    addiu   t7, t7, W_SIZE
    addiu   t5, t5, 1
    move    a0, s0
    jal     @@distance
    move    a1, t7
    c.lt.s  f0, f15
    nop
    bc1f    @@find_next
    nop
    mov.s   f15, f0
    move    t4, t7
@@find_next:
    b       @@find
    addiu   t7, t7, W_SIZE
@@found:
    beqz    t4, @@thing_next
    nop
    li      t7, WorldNow
@@rival:                            ; is it nearer to another one of this frame?
    beq     t7, s1, @@no_rival
    lw      v0, W_KEY(t7)
    bne     v0, t6, @@rival_next
    nop
    beq     t7, s0, @@rival_next
    addiu   t5, t5, 1
    move    a0, t7
    jal     @@distance
    move    a1, t4
    c.lt.s  f0, f15
    nop
    bc1t    @@thing_next
    nop
@@rival_next:
    b       @@rival
    addiu   t7, t7, W_SIZE
@@no_rival:
    sltiu   v0, t5, 2
    mov.s   f1, f11
    beqz    v0, @@limit
    nop
    mov.s   f1, f12
@@limit:
    c.le.s  f15, f1
    lw      a0, W_RECORD(s0)
    bc1f    @@thing_next
    lw      a1, W_RECORD(t4)
    mtc1    zero, f0                ; how much they point the same way
    mtc1    zero, f1                ; the sizes
    mtc1    zero, f2
    mtc1    zero, f3                ; the sum of the differences
    li      a3, 12
@@compare:
    lw      v0, M_NUMBERS(a0)
    lw      v1, M_NUMBERS(a1)
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    addiu   a0, a0, 4
    addiu   a1, a1, 4
    sub.s   f6, f4, f5
    abs.s   f6, f6
    add.s   f3, f3, f6
    sltiu   v0, a3, 4
    bnez    v0, @@compare_next
    mul.s   f6, f4, f5
    add.s   f0, f0, f6
    mul.s   f4, f4, f4
    add.s   f1, f1, f4
    mul.s   f5, f5, f5
    add.s   f2, f2, f5
@@compare_next:
    addiu   a3, a3, -1
    bnez    a3, @@compare
    nop
    mtc1    zero, f4
    c.eq.s  f3, f4
    mul.s   f5, f1, f13
    bc1t    @@thing_next            ; it stands still
    nop
    c.le.s  f5, f0
    mul.s   f5, f1, f14
    bc1f    @@thing_next
    nop
    c.le.s  f2, f5
    mul.s   f5, f2, f14
    bc1f    @@thing_next
    nop
    c.le.s  f1, f5
    lw      a0, W_RECORD(s0)
    bc1f    @@thing_next
    lw      a1, W_RECORD(t4)
    lw      a2, M_AT(a0)
    li      v0, 1
    sw      v0, M_CHANGED(a0)
    addiu   t9, t9, 1
    li      a3, 12
@@half:
    lw      v0, M_NUMBERS(a0)
    lw      v1, M_NUMBERS(a1)
    srl     t5, v0, 24
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    addiu   a0, a0, 4
    addiu   a1, a1, 4
    add.s   f4, f4, f5
    mul.s   f4, f4, f10
    addiu   a3, a3, -1
    mfc1    v0, f4
    nop
    srl     v0, v0, 8
    ins     v0, t5, 24, 8
    sw      v0, 0(a2)
    bnez    a3, @@half
    addiu   a2, a2, 4
@@thing_next:
    addiu   s0, s0, W_SIZE
    bne     s0, s1, @@thing
    nop
@@done:
    li      v1, 0
@@out:
    move    v0, t9
    lw      ra, 0x1C(sp)
    lw      s0, 0x18(sp)
    lw      s1, 0x14(sp)
    lw      s2, 0x10(sp)
    lw      s3, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x20
@@jumped:
    b       @@out
    li      v1, 1

; (a0 = one of this frame, a1 = one of the last): f0 = how far apart, with the difference in size
@@distance:
    lwc1    f4, W_PLACE(a0)
    lwc1    f5, W_PLACE+4(a0)
    lwc1    f6, W_PLACE+8(a0)
    lwc1    f7, W_PLACE(a1)
    lwc1    f8, W_PLACE+4(a1)
    lwc1    f9, W_PLACE+8(a1)
    sub.s   f7, f7, f4
    sub.s   f8, f8, f5
    sub.s   f9, f9, f6
    abs.s   f7, f7
    abs.s   f8, f8
    abs.s   f9, f9
    add.s   f0, f7, f8
    add.s   f0, f0, f9
    lwc1    f7, W_MOVED(a1)
    lwc1    f8, W_MOVED+4(a1)
    lwc1    f9, W_MOVED+8(a1)
    sub.s   f7, f7, f4
    sub.s   f8, f8, f5
    sub.s   f9, f9, f6
    abs.s   f7, f7
    abs.s   f8, f8
    abs.s   f9, f9
    add.s   f1, f7, f8
    add.s   f1, f1, f9
    c.lt.s  f1, f0
    lwc1    f4, W_LENGTH(a0)
    bc1fl   @@nearer
    nop
    mov.s   f0, f1
@@nearer:
    lwc1    f5, W_LENGTH(a1)
    sub.s   f4, f4, f5
    abs.s   f4, f4
    jr      ra
    add.s   f0, f0, f4

; (s0 = where to, a1 = matrices, a2 = how many, a3 = 1: with the camera's way): v0 = behind the last one
@@list:
    move    t7, ra
    li      t6, WORLD_MOST
@@list_next:
    blez    a2, @@list_done
    lw      v0, M_COMMAND(a1)
    li      v1, 0x3A
    srl     v0, v0, 24
    bne     v0, v1, @@list_skip
    lw      v1, M_KEY(a1)
    beqz    t6, @@list_done
    addiu   t6, t6, -1
    sw      a1, W_RECORD(s0)
    sw      v1, W_KEY(s0)
    mtc1    zero, f7
    li      a0, 9
    move    v1, a1
@@list_size:
    lw      v0, M_NUMBERS(v1)
    sll     v0, v0, 8
    mtc1    v0, f4
    addiu   v1, v1, 4
    mul.s   f4, f4, f4
    addiu   a0, a0, -1
    bnez    a0, @@list_size
    add.s   f7, f7, f4
    sqrt.s  f7, f7
    swc1    f7, W_LENGTH(s0)
    jal     @@numbers
    addiu   a0, a1, M_NUMBERS + 36
    swc1    f4, W_PLACE(s0)
    swc1    f5, W_PLACE+4(s0)
    swc1    f6, W_PLACE+8(s0)
    beqz    a3, @@list_moved
    mov.s   f0, f4
    jal     @@place
    addiu   a0, a1, M_NUMBERS + 36
    b       @@list_set
    nop
@@list_moved:
    mov.s   f1, f5
    mov.s   f2, f6
@@list_set:
    swc1    f0, W_MOVED(s0)
    swc1    f1, W_MOVED+4(s0)
    swc1    f2, W_MOVED+8(s0)
    addiu   s0, s0, W_SIZE
@@list_skip:
    addiu   a2, a2, -1
    b       @@list_next
    addiu   a1, a1, M_SIZE
@@list_done:
    jr      t7
    move    v0, s0

; (a0 = three numbers of a matrix): f4-f6
@@numbers:
    lw      v0, 0(a0)
    lw      v1, 4(a0)
    sll     v0, v0, 8
    sll     v1, v1, 8
    mtc1    v0, f4
    mtc1    v1, f5
    lw      v0, 8(a0)
    nop
    sll     v0, v0, 8
    mtc1    v0, f6
    jr      ra
    nop

; (a0 = three numbers of a matrix, a place): f0-f2 = where the camera's way puts it
@@place:
    move    t4, ra
    jal     @@numbers
    nop
    li      v0, WorldWay
    lwc1    f0, 36(v0)
    lwc1    f1, 40(v0)
    lwc1    f2, 44(v0)
.macro way_axis, number, at
    lwc1    f7, at(v0)
    lwc1    f8, at+4(v0)
    lwc1    f9, at+8(v0)
    mul.s   f7, f7, number
    mul.s   f8, f8, number
    mul.s   f9, f9, number
    add.s   f0, f0, f7
    add.s   f1, f1, f8
    add.s   f2, f2, f9
.endmacro
    way_axis f4, 0
    way_axis f5, 12
    way_axis f6, 24
    jr      t4
    nop

; (a0 = the finished list): menus, texts and the HUD. v0 = how many pieces are changed.
; First every piece looks for itself in the last frame. Another digit or letter in its place is no partner.
; Then those move that go the same way as a neighbour, as a page, a line or a number does, and single ones that
; go a short way. What goes far in its first frame is not on its way but jumps: a cursor, and the lines of a menu,
; which are drawn in another order after it.
; t0 = piece, t1 = left, t2 and t3 the same for the last frame, s0 = the first, s1 = the last
FlatBlend:
    addiu   sp, sp, -0x10
    sw      s0, 0x0C(sp)
    sw      s1, 0x08(sp)
    li      v1, SmoothFlat
    sw      zero, S_CHANGES - S_FLAT(v1)
    sll     v0, a0, 2
    addu    v0, v0, v1
    lw      t1, 0(v0)
    xori    a2, a0, 1
    sll     v0, a2, 2
    addu    v0, v0, v1
    lw      t3, 0(v0)
    li      t0, Flat
    li      t2, Flat + FLAT_MOST*PIECE_SIZE
    beqz    a0, @@rooms
    li      t9, 0
    move    v0, t0
    move    t0, t2
    move    t2, v0
@@rooms:
    beqz    t1, @@done
    move    s0, t0
    sll     v0, t1, 6
    addu    s1, t0, v0
    addiu   s1, s1, -PIECE_SIZE
@@piece:
    beqz    t3, @@pieces_done
    lw      t4, PIECE_KEY(t0)
    lw      t5, PIECE_TEXTURE(t0)
    lw      t6, PIECE_PART_1(t0)
    lw      t7, PIECE_PART_2(t0)
    lw      v0, PIECE_KEY(t2)
    bne     v0, t4, @@search
    lw      v1, PIECE_TEXTURE(t2)
    bne     v1, t5, @@search
    lw      v0, PIECE_PART_1(t2)
    move    a1, t2
    addiu   t2, t2, PIECE_SIZE
    addiu   t3, t3, -1
    bne     v0, t6, @@next
    lw      v1, PIECE_PART_2(a1)
    bne     v1, t7, @@next
    nop
    b       @@found
    nop
@@search:                           ; something else is there: the piece is farther back, or new
    move    a1, t2
    move    a2, t3
    sltiu   v0, a2, FLAT_WINDOW
    beqzl   v0, @@try
    li      a2, FLAT_WINDOW
@@try:
    addiu   a2, a2, -1
    blez    a2, @@next
    addiu   a1, a1, PIECE_SIZE
    lw      v0, PIECE_KEY(a1)
    bne     v0, t4, @@try
    lw      v1, PIECE_TEXTURE(a1)
    bne     v1, t5, @@try
    lw      v0, PIECE_PART_1(a1)
    bne     v0, t6, @@try
    lw      v1, PIECE_PART_2(a1)
    bne     v1, t7, @@try
    subu    v0, a1, t2
    srl     v0, v0, 6
    subu    t3, t3, v0
    addiu   t3, t3, -1
    addiu   t2, a1, PIECE_SIZE
@@found:
    sw      a1, PIECE_MATCH(t0)
    lwc1    f4, PIECE_PLACES(t0)
    lwc1    f5, PIECE_PLACES(a1)
    lwc1    f6, PIECE_PLACES+4(t0)
    lwc1    f7, PIECE_PLACES+4(a1)
    sub.s   f4, f4, f5
    sub.s   f6, f6, f7
    trunc.w.s f4, f4
    trunc.w.s f6, f6
    mfc1    v0, f4
    mfc1    v1, f6
    sh      v0, PIECE_MOVED(t0)
    sh      v1, PIECE_MOVED+2(t0)
@@next:
    addiu   t1, t1, -1
    bnez    t1, @@piece
    addiu   t0, t0, PIECE_SIZE
@@pieces_done:
    lui     v0, 0x3F00              ; 0.5
    mtc1    v0, f10
    li.s    f11, 1.5
    li.s    f12, 24.0               ; alone
    li.s    f13, 160.0              ; together
    li.s    f14, 8.0                ; farther only if it was on its way in the last frame
    li      t8, Changes
    move    t0, s0
@@move:
    lw      t4, PIECE_MATCH(t0)
    beqz    t4, @@move_next
    lbu     t5, PIECE_CORNERS(t0)
    mtc1    zero, f0                ; how far the corner goes that goes farthest
    move    a1, t0
    move    a2, t4
@@far:
    lwc1    f4, PIECE_PLACES(a1)
    lwc1    f5, PIECE_PLACES(a2)
    lwc1    f6, PIECE_PLACES+4(a1)
    lwc1    f7, PIECE_PLACES+4(a2)
    sub.s   f4, f4, f5
    sub.s   f6, f6, f7
    abs.s   f4, f4
    abs.s   f6, f6
    c.lt.s  f0, f4
    nop
    bc1fl   @@not_x
    nop
    mov.s   f0, f4
@@not_x:
    c.lt.s  f0, f6
    nop
    bc1fl   @@not_y
    nop
    mov.s   f0, f6
@@not_y:
    addiu   a1, a1, 8
    addiu   t5, t5, -1
    bnez    t5, @@far
    addiu   a2, a2, 8
    c.lt.s  f0, f11
    lw      t6, PIECE_MOVED(t0)
    bc1t    @@move_next
    c.le.s  f0, f14
    lh      v0, PIECE_MOVED(t0)
    bc1t    @@gliding
    lh      v1, PIECE_MOVED(t4)
    mult    v0, v1
    mflo    a1
    lh      v0, PIECE_MOVED+2(t0)
    lh      v1, PIECE_MOVED+2(t4)
    mult    v0, v1
    mflo    v0
    addu    v0, v0, a1
    blez    v0, @@move_next         ; it did not go that way before: a jump, as of a cursor to the next line
    nop
@@gliding:
    li      t7, 0                   ; neighbours that go the same way
    li      v1, 2                   ; neighbours that are the same as before
    move    a1, t0
    bne     a1, s0, @@neighbour
    addiu   a1, a1, -PIECE_SIZE
    b       @@after
    nop
@@neighbour:
    lw      v0, PIECE_MATCH(a1)
    beqzl   v0, @@neighbour_done
    addiu   v1, v1, -1
    beqz    t6, @@neighbour_done
    lh      v0, PIECE_MOVED(a1)
    lh      a2, PIECE_MOVED(t0)
    subu    v0, v0, a2
    addiu   v0, v0, 1
    sltiu   v0, v0, 3
    beqz    v0, @@neighbour_done
    lh      v0, PIECE_MOVED+2(a1)
    lh      a2, PIECE_MOVED+2(t0)
    subu    v0, v0, a2
    addiu   v0, v0, 1
    sltiu   v0, v0, 3
    addu    t7, t7, v0
@@neighbour_done:
    sltu    v0, a1, t0
    beqz    v0, @@judge
    nop
@@after:
    beq     t0, s1, @@judge
    nop
    b       @@neighbour
    addiu   a1, t0, PIECE_SIZE
@@judge:
    mov.s   f1, f13
    bnez    t7, @@limit
    li      v0, 2
    bne     v1, v0, @@move_next
    mov.s   f1, f12
@@limit:
    c.le.s  f0, f1
    lbu     t5, PIECE_CORNERS(t0)
    bc1f    @@move_next
    lbu     t6, PIECE_FLOATS(t0)
    li      a3, SmoothChanges
    lw      v1, 0(a3)
    sltiu   v0, v1, CHANGES_MOST - FLAT_CORNERS
    beqz    v0, @@done
    addu    v1, v1, t5
    sw      v1, 0(a3)
    lbu     t7, PIECE_STEP(t0)
    lw      a0, PIECE_AT(t0)
    move    a1, t0
    addiu   t9, t9, 1
@@corner:
    sw      a0, 0(t8)
    sw      t6, 4(t8)
    lwc1    f4, PIECE_PLACES(a1)
    lwc1    f5, PIECE_PLACES(t4)
    lwc1    f6, PIECE_PLACES+4(a1)
    lwc1    f7, PIECE_PLACES+4(t4)
    swc1    f4, 8(t8)               ; for floats
    swc1    f6, 12(t8)
    add.s   f4, f4, f5
    add.s   f6, f6, f7
    mul.s   f4, f4, f10
    beqz    t6, @@whole
    mul.s   f6, f6, f10
    swc1    f4, 0(a0)
    b       @@corner_next
    swc1    f6, 4(a0)
@@whole:
    trunc.w.s f4, f4
    trunc.w.s f6, f6
    lhu     v0, 0(a0)
    lhu     v1, 2(a0)
    sw      v0, 8(t8)
    sw      v1, 12(t8)
    mfc1    v0, f4
    mfc1    v1, f6
    sh      v0, 0(a0)
    sh      v1, 2(a0)
@@corner_next:
    addiu   t8, t8, 16
    addu    a0, a0, t7
    addiu   a1, a1, 8
    addiu   t5, t5, -1
    bnez    t5, @@corner
    addiu   t4, t4, 8
@@move_next:
    bne     t0, s1, @@move
    addiu   t0, t0, PIECE_SIZE
@@done:
    move    v0, t9
    lw      s0, 0x0C(sp)
    lw      s1, 0x08(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = the list whose picture in between is finished): it gets its own matrices and places back.
; At a refresh of the screen, so it has to be short, and must not touch the numbers with a point (f0-f31).
SmoothRestore:
    li      t0, Smooth
    li      t2, Matrices
    beqz    a0, @@room
    sll     v0, a0, 2
    li      t2, Matrices + MATRICES_MOST*M_SIZE
@@room:
    addu    v0, v0, t0
    lw      t1, S_COUNTS(v0)
@@matrix:
    addiu   t1, t1, -1
    blez    t1, @@flat              ; counted with 1 more
    lw      v0, M_CHANGED(t2)
    beqzl   v0, @@matrix
    addiu   t2, t2, M_SIZE
    lw      t3, M_AT(t2)
    li      t4, 12
@@number:
    lw      v0, M_NUMBERS(t2)
    addiu   t4, t4, -1
    sw      v0, 0(t3)
    addiu   t2, t2, 4
    bnez    t4, @@number
    addiu   t3, t3, 4
    b       @@matrix
    addiu   t2, t2, M_SIZE - 48
@@flat:
    lw      t1, S_CHANGES(t0)
    li      t2, Changes
@@corner:
    beqz    t1, @@done
    lw      t3, 0(t2)
    lw      v0, 4(t2)
    lw      v1, 12(t2)
    beqz    v0, @@whole
    addiu   t1, t1, -1
    lw      v0, 8(t2)
    sw      v0, 0(t3)
    sw      v1, 4(t3)
    b       @@corner
    addiu   t2, t2, 16
@@whole:
    lw      v0, 8(t2)
    sh      v0, 0(t3)
    sh      v1, 2(t3)
    b       @@corner
    addiu   t2, t2, 16
@@done:
    jr      ra
    nop
