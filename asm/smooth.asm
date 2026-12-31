; 60 FPS: the game's logic stays at 30 a second, and the mod draws a picture in between.
;
; The game keeps two drawing lists. Every second refresh it starts the graphics chip on the finished one and
; fills the other. Everything that moves is in the list as a world matrix (camera and place in one) or a bone
; matrix, and menus, texts and the HUD are flat pieces with their corners in the list. So the finished list is
; drawn twice: at the first refresh with all of that halfway between the last frame and this one, and at the
; second with its own. No value of the game changes: hits, timers, saves and online play stay as they are.
;
; Here is when what is drawn. What goes halfway, and how, is in smooth_blend.asm, in the memory behind the
; game's. Without that (ExtraState), before a character is loaded and during movies the game draws as it always did.

.org GAPS + 17*512
.area GAP_SIZE
.align 4
Smooth:                             ; the variables
SmoothFront:    .word 0             ; the picture buffer on the screen, or to come next
SmoothState:    .word 0             ; 1 the picture in between is drawn, 2 it is finished, 3 the frame itself is drawn
SmoothRest:     .word 0
SmoothCounts:   .word 0, 0          ; matrices per list, and 1 more. 0 = the list was not read
SmoothFlat:     .word 0, 0          ; flat pieces per list
SmoothChanges:  .word 0             ; corners of flat pieces that are not where they belong
SmoothPenalty:  .word REST_LEAST    ; how long the next rest is
SmoothGood:     .word 0             ; frames in time since the last rest
S_STATE         equ 4
S_REST          equ 8
S_COUNTS        equ 12
S_FLAT          equ 20
S_CHANGES       equ 28
S_PENALTY       equ 32
S_GOOD          equ 36

; In place of ShowPicture: (a0 = object)
SmoothShow:
.if DEBUG_BUILD
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     DebugLag
    li      a0, LAG_FRAME
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
.endif
    li      a0, SmoothFront - GFX_LIST
    j       ShowPicture
    nop

; In place of the start of the list that clears the next picture buffer: (a0 = list, chosen by the game)
SmoothClear:
    li      v0, SmoothFront
    lw      v0, 0(v0)
    xori    v0, v0, 1
SmoothClearThis:                    ; (v0 = picture buffer)
    sll     v1, v0, 5
    sll     v0, v0, 4
    addu    v0, v0, v1
    li      a0, CLEAR_LISTS
    addu    a0, a0, v0
    li      a1, 0
    li      a2, -1
    j       GeListEnQueue
    li      a3, 0

; When the graphics chip has finished a list
SmoothFinish:
    li      t0, Smooth
    lw      v0, S_STATE(t0)
    li      v1, 1
    bne     v0, v1, @@frame
    li      v1, 2
    sw      v1, S_STATE(t0)         ; the refresh handler starts the frame itself
    lw      v0, 0(t0)
    xori    v0, v0, 1
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      v0, 0x10+GFX_LIST(sp)
.if DEBUG_BUILD
    jal     DebugLag
    li      a0, LAG_BETWEEN
.endif
    jal     ShowPicture             ; from the next refresh on
    addiu   a0, sp, 0x10
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
@@frame:
    li      v1, 3
    bne     v0, v1, @@done
    lui     v0, hi(REFRESHES)
    sw      zero, S_STATE(t0)
    lw      v0, lo(REFRESHES)(v0)
    sltiu   v0, v0, 2
    bnez    v0, @@done
    lw      v1, S_PENALTY(t0)       ; not in time for the frame's own refresh: a rest, longer each time
    sw      v1, S_REST(t0)
    sw      zero, S_GOOD(t0)
    sll     v1, v1, 2
    sltiu   v0, v1, REST_MOST
    beqzl   v0, @@longest
    li      v1, REST_MOST
@@longest:
    sw      v1, S_PENALTY(t0)
@@done:
    li      v1, 1
    lui     v0, hi(FRAME_DONE)
    jr      ra
    sb      v1, lo(FRAME_DONE)(v0)
.endarea

.org GAPS + 18*512
.area GAP_SIZE
; In place of StartList, once a frame: (a0 = object)
SmoothStart:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s1, 0x14(sp)
    sw      s2, 0x10(sp)
    move    s0, a0
.if DEBUG_BUILD
    jal     DebugLag
    li      a0, LAG_DRAWN
    move    a0, s0
.endif
    li      s1, Smooth
    lw      s2, GFX_LIST(s0)
    xori    s2, s2, 1               ; the finished list
    li      v0, SettingValues
    lbu     v0, OPT_SMOOTH(v0)
    beqz    v0, @@off
    lui     v1, hi(SAVE_PTR)
    lw      v1, lo(SAVE_PTR)(v1)
    beqz    v1, @@off
    nop
    lbu     v1, SAVE_ROOM(v1)
    li      v0, SAVE_ROOM_NONE      ; the opening, the title and its menus: until a character is loaded
    beq     v0, v1, @@off
    lui     v0, hi(GFX_MOVIE)
    addu    v0, v0, s0
    lbu     v0, lo(GFX_MOVIE)(v0)   ; a movie goes to the screen by itself, and the game's pictures stay hidden
    bnez    v0, @@off
    nop
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@off
    nop
    jal     SmoothCollect
    move    a1, s2
    sll     v1, s2, 2
    addu    v1, v1, s1
    sw      v0, S_COUNTS(v1)
    lw      v0, S_REST(s1)
    beqz    v0, @@blend
    addiu   v0, v0, -1
    b       @@plain
    sw      v0, S_REST(s1)
@@blend:
    lw      v0, S_COUNTS(s1)
    lw      v1, S_COUNTS+4(s1)
    beqz    v0, @@plain
    nop
    beqz    v1, @@plain
    nop
    jal     SmoothBlend             ; also if nothing moves: two pictures for every frame
    move    a0, s2
    jal     DcacheWritebackAll
    nop
    lw      v0, S_GOOD(s1)
    addiu   v0, v0, 1
    sltiu   v1, v0, REST_FORGET
    bnez    v1, @@good
    li      v1, REST_LEAST
    sw      v1, S_PENALTY(s1)
    li      v0, 0
@@good:
    sw      v0, S_GOOD(s1)
    li      v0, 1
    b       @@start
    sw      v0, S_STATE(s1)
@@off:
    sll     v1, s2, 2
    addu    v1, v1, s1
    sw      zero, S_COUNTS(v1)
@@plain:                            ; the other buffer is next, as the game does it
    sw      zero, S_STATE(s1)
    lw      v0, 0(s1)
    xori    v0, v0, 1
    sw      v0, 0(s1)
@@start:
    move    a0, s0
    lw      s2, 0x10(sp)
    lw      s1, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    j       StartList
    addiu   sp, sp, 0x20
.endarea

.org GAPS + 19*512
.area GAP_SIZE
; At every refresh, in place of the first two instructions of the game's handler
SmoothRefresh:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
.if DEBUG_BUILD
    jal     DebugLag
    li      a0, LAG_REFRESH
.endif
    li      t0, Smooth
    lw      v0, S_STATE(t0)
    li      v1, 2
    bne     v0, v1, @@done
    nop
    li      v0, 3
    sw      v0, S_STATE(t0)
    ; The picture in between is on the screen now. The list gets its own matrices back.
    lui     v0, hi(GFX_PTR)
    lw      a0, lo(GFX_PTR)(v0)
    lw      v0, GFX_LIST(a0)
    xori    v0, v0, 1
    jal     SmoothRestore
    move    a0, v0
    jal     DcacheWritebackAll
    nop
    li      v0, SmoothFront
    jal     SmoothClearThis
    lw      v0, 0(v0)
    lui     v0, hi(GFX_PTR)
    jal     StartList
    lw      a0, lo(GFX_PTR)(v0)
@@done:
    j       SMOOTH_REFRESH_DONE
    nop
.endarea

.org GAPS + 20*512
.area GAP_SIZE
; In place of the calls that let the system draw one of its own windows (saving, going online, keyboard, messages).
; It draws into the game's picture only, so it would be missing from the ones in between.
.macro system_window, name, function
name:
    li      t0, Smooth
    li      v0, REST_WINDOW
    j       function
    sw      v0, S_REST(t0)
.endmacro
    system_window NetWindow, UpdateNetWindow
    system_window SaveWindow, UpdateSaveWindow
    system_window MessageWindow, UpdateMessageWindow
    system_window KeyboardWindow, UpdateKeyboardWindow
.endarea
