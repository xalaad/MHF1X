; Only in builds made with --debug: a table of the movements of the player and of the monster nearby, in frames
; of the game's logic (30 a second), and a log of them for all monsters around.
;
; A movement ends when the unit's action or movement number changes. "Safe" are the frames in which nothing can
; hit (UNIT_SAFE), "hits" those in which the game asked whether its attack touches a hunter. It stops asking
; about a hunter who was hit, so that count is too low then.
; With 60 FPS on, the table counts frames of 60 a second. The log always counts the game's steps.

DEBUG_X         equ 4
DEBUG_X2        equ 344
DEBUG_Y         equ 90
DEBUG_STEP      equ 10
DEBUG_W         equ 132
DEBUG_W_YOU     equ 176
DEBUG_UNITS     equ (1 + MONSTER_SLOTS)     ; the player first
DEBUG_LOG_ROOM  equ 0x8000
DEBUG_LOG_LINE  equ 256                     ; more than any line
DEBUG_LOG_EVERY equ 300                     ; frames

; One movement
DBM_CLASS         equ 0               ; u8, u8 action, u16 movement
DBM_ACTION        equ 1
DBM_MOVEMENT      equ 2
DBM_FRAMES        equ 4               ; the rest are u16
DBM_SAFE_AT       equ 6               ; the first of them, from 1; 0 = none
DBM_SAFE          equ 8
DBM_LIVE_AT       equ 10
DBM_LIVE          equ 12
DBM_LOST          equ 14              ; health
DBM_CLOCK         equ 16              ; the movement's own frame, 60 a second
DBM_THROUGH       equ 19              ; u8, frames in which an attack touched it while it was safe
DBM_KIND          equ 18              ; u8, which dodge
DBM_START         equ 20              ; u32
DBM_SIZE          equ 24

; One unit, 256 bytes
DBU_UNIT          equ 0
DBU_COUNT         equ 4               ; movements that ended
DBU_HP            equ 8
DBU_NOW           equ 12              ; u8: 1 safe now, 2 its attack can hit now
DBU_ENTRY         equ 16
DBU_OLD           equ 40
DBU_KEPT          equ 8               ; power of two
DBU_SIZE          equ 256

; Once a frame in quests: s7 = hunter
DebugFrame:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    sw      s3, 0x14(sp)
    sw      s4, 0x10(sp)
    jal     InputStep
    nop
    li      s2, DebugUnits
    li      v0, SettingValues
    lbu     v0, OPT_DEBUG(v0)
    bnez    v0, @@on
    li      s3, 0
@@forget:                           ; off: begin anew when it is turned on
    sw      zero, DBU_UNIT(s2)
    addiu   s3, s3, 1
    slti    v0, s3, DEBUG_UNITS
    bnez    v0, @@forget
    addiu   s2, s2, DBU_SIZE
    b       @@done
    nop
@@on:
    li      v1, DebugTime
    lw      v0, 0(v1)
    addiu   v0, v0, 1
    sw      v0, 0(v1)
    move    a0, s2
    jal     DebugUnit
    move    a1, s7
    li      v1, DebugKind
    lw      v0, 0(v1)
    beqz    v0, @@monsters
    sw      zero, 0(v1)
    sb      v0, DBU_ENTRY + DBM_KIND(s2)
@@monsters:
    li      s4, MONSTER_LIST
    li      s3, MONSTER_SLOTS
@@next:
    addiu   s2, s2, DBU_SIZE
    lw      a1, 0(s4)
    jal     DebugUnit
    move    a0, s2
    addiu   s3, s3, -1
    bnez    s3, @@next
    addiu   s4, s4, 4
@@done:
    li      v0, DebugLive
    sw      zero, 0(v0)
    li      v0, DebugThreat
    sw      zero, 0(v0)
    jal     DebugAverage
    nop
    lw      s4, 0x10(sp)
    lw      s3, 0x14(sp)
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = its record, a1 = unit or 0)
DebugUnit:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    sw      s3, 0x14(sp)
    move    s2, a0
    move    s3, a1
    lw      v0, DBU_UNIT(s2)
    beq     v0, s3, @@same
    nop
    sw      s3, DBU_UNIT(s2)          ; someone else
    sw      zero, DBU_COUNT(s2)
    beqz    s3, @@return
    nop
    jal     DebugStart
    nop
    lh      v0, UNIT_HP(s3)
    b       @@count
    sw      v0, DBU_HP(s2)
@@same:
    beqz    s3, @@return
    lbu     v0, DBU_ENTRY + DBM_CLASS(s2)
    lbu     v1, UNIT_CLASS(s3)
    bne     v0, v1, @@ended
    lbu     v0, DBU_ENTRY + DBM_ACTION(s2)
    lbu     v1, UNIT_ACTION(s3)
    bne     v0, v1, @@ended
    lhu     v0, DBU_ENTRY + DBM_MOVEMENT(s2)
    lhu     v1, UNIT_MOVEMENT(s3)
    beq     v0, v1, @@count
    lhu     v0, DBU_ENTRY + DBM_FRAMES(s2)
    sltiu   v0, v0, 2               ; an action takes up its movement a frame later
    beqz    v0, @@ended
    nop
    b       @@count
    sh      v1, DBU_ENTRY + DBM_MOVEMENT(s2)
@@ended:
    jal     DebugLog
    nop
    lw      v0, DBU_COUNT(s2)         ; keep it for the table
    addiu   v1, v0, 1
    sw      v1, DBU_COUNT(s2)
    andi    v0, v0, DBU_KEPT - 1
    li      v1, DBM_SIZE
    mult    v0, v1
    mflo    v0
    addu    v0, v0, s2
    addiu   v0, v0, DBU_OLD
    addiu   v1, s2, DBU_ENTRY
    li      t0, DBM_SIZE
@@copy:
    lw      t1, 0(v1)
    sw      t1, 0(v0)
    addiu   v1, v1, 4
    addiu   t0, t0, -4
    bnez    t0, @@copy
    addiu   v0, v0, 4
    jal     DebugStart
    nop
@@count:
    lhu     t0, DBU_ENTRY + DBM_FRAMES(s2)
    addiu   t0, t0, 1
    sh      t0, DBU_ENTRY + DBM_FRAMES(s2)
    sb      zero, DBU_NOW(s2)
    lwc1    f0, UNIT_CLOCK(s3)
    trunc.w.s f0, f0
    mfc1    v0, f0
    sh      v0, DBU_ENTRY + DBM_CLOCK(s2)
    li      v0, DebugUnits
    bne     v0, s2, @@counted
    nop
    li      v0, DebugThreat
    lw      v1, 0(v0)
    lbu     v0, DBU_ENTRY + DBM_THROUGH(s2)
    addu    v0, v0, v1
    sb      v0, DBU_ENTRY + DBM_THROUGH(s2)
@@counted:
    lhu     v0, UNIT_SAFE(s3)
    beqz    v0, @@not_safe
    li      v0, 1
    sb      v0, DBU_NOW(s2)
    lhu     v0, DBU_ENTRY + DBM_SAFE_AT(s2)
    bnez    v0, @@safe
    lhu     v1, DBU_ENTRY + DBM_SAFE(s2)
    sh      t0, DBU_ENTRY + DBM_SAFE_AT(s2)
@@safe:
    addiu   v1, v1, 1
    sh      v1, DBU_ENTRY + DBM_SAFE(s2)
@@not_safe:
    li      t1, DebugLive           ; does it attack?
    lw      t2, 0(t1)
@@who:
    beqz    t2, @@health
    addiu   t2, t2, -1
    lw      v0, 4(t1)
    bne     v0, s3, @@who
    addiu   t1, t1, 4
    li      v0, 2
    sb      v0, DBU_NOW(s2)
    lhu     v0, DBU_ENTRY + DBM_LIVE_AT(s2)
    bnez    v0, @@live
    lhu     v1, DBU_ENTRY + DBM_LIVE(s2)
    sh      t0, DBU_ENTRY + DBM_LIVE_AT(s2)
@@live:
    addiu   v1, v1, 1
    sh      v1, DBU_ENTRY + DBM_LIVE(s2)
@@health:
    lh      v0, UNIT_HP(s3)
    lw      v1, DBU_HP(s2)
    sw      v0, DBU_HP(s2)
    subu    v1, v1, v0
    blez    v1, @@return
    lhu     v0, DBU_ENTRY + DBM_LOST(s2)
    addu    v0, v0, v1
    sh      v0, DBU_ENTRY + DBM_LOST(s2)
@@return:
    lw      s3, 0x14(sp)
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; s2 = record, s3 = unit: a new movement, without frames yet
DebugStart:
    lbu     v0, UNIT_CLASS(s3)
    sb      v0, DBU_ENTRY + DBM_CLASS(s2)
    lbu     v0, UNIT_ACTION(s3)
    sb      v0, DBU_ENTRY + DBM_ACTION(s2)
    lhu     v0, UNIT_MOVEMENT(s3)
    sh      v0, DBU_ENTRY + DBM_MOVEMENT(s2)
    sw      zero, DBU_ENTRY + 4(s2)
    sw      zero, DBU_ENTRY + 8(s2)
    sw      zero, DBU_ENTRY + 12(s2)
    sw      zero, DBU_ENTRY + 16(s2)
    li      v0, DebugTime
    lw      v0, 0(v0)
    jr      ra
    sw      v0, DBU_ENTRY + DBM_START(s2)

; s2 = record, s3 = unit: writes the movement that ended to the log
DebugLog:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s4, 0x18(sp)
    sw      s5, 0x14(sp)
    li      v0, SettingValues
    lbu     v0, OPT_DEBUG(v0)
    li      v1, 2
    bne     v0, v1, @@return
    li      s5, 0                   ; 0 = the player
    li      a0, DebugUnits
    beq     a0, s2, @@wanted
    subu    s5, s2, a0
    lbu     v0, UNIT_AREA(s3)       ; monsters: those in the area
    lbu     v1, UNIT_AREA(s7)
    bne     v0, v1, @@return
    srl     s5, s5, 8               ; its slot, from 1
@@wanted:
    li      v1, DebugLogLength
    lw      s4, 0(v1)
    sltiu   v0, s4, DEBUG_LOG_ROOM - DEBUG_LOG_LINE
    beqz    v0, @@return
    nop
    li      v0, DebugLogText
    addu    s4, s4, v0
    jal     DebugName
    nop
    move    t0, v0
    lw      a2, DBU_ENTRY + DBM_START(s2)
    move    a3, s5
    lbu     t1, DBU_ENTRY + DBM_CLASS(s2)
    lbu     t2, DBU_ENTRY + DBM_ACTION(s2)
    lhu     t3, DBU_ENTRY + DBM_MOVEMENT(s2)
    li      a1, DebugLine1
    jal     Sprintf
    move    a0, s4
    jal     DebugEnd
    move    a0, s4
    move    s4, v0
    lhu     a2, DBU_ENTRY + DBM_FRAMES(s2)
    lhu     a3, DBU_ENTRY + DBM_CLOCK(s2)
    lhu     t0, DBU_ENTRY + DBM_SAFE_AT(s2)
    lhu     t1, DBU_ENTRY + DBM_SAFE(s2)
    lhu     t2, DBU_ENTRY + DBM_LIVE_AT(s2)
    lhu     t3, DBU_ENTRY + DBM_LIVE(s2)
    li      a1, DebugLine2
    jal     Sprintf
    move    a0, s4
    jal     DebugEnd
    move    a0, s4
    move    s4, v0
    lhu     a2, DBU_ENTRY + DBM_LOST(s2)
    lbu     a3, DBU_ENTRY + DBM_KIND(s2)
    li      t2, SettingValues
    jal     DodgeSteps
    nop
    move    t0, v0
    lbu     t1, OPT_SMOOTH(t2)
    lbu     t2, UNIT_ID(s3)
    li      a1, DebugLine3
    jal     Sprintf
    move    a0, s4
    jal     DebugEnd
    move    a0, s4
    move    s4, v0
    lbu     a2, DBU_ENTRY + DBM_THROUGH(s2)
    lbu     v0, DBU_ENTRY + DBM_KIND(s2)
    li      a3, 0
    li      t0, 0
    beqz    v0, @@times
    li      t1, 0
    li      v0, DebugMeasured
    lw      a3, 0(v0)
    lw      t0, 4(v0)
    lw      t1, 8(v0)
    sw      zero, 0(v0)
    sw      zero, 4(v0)
    sw      zero, 8(v0)
@@times:
    li      a1, DebugLine4
    jal     Sprintf
    move    a0, s4
    jal     DebugEnd
    move    a0, s4
    li      v1, DebugLogText
    subu    v0, v0, v1
    li      v1, DebugLogLength
    sw      v0, 0(v1)
@@return:
    lw      s5, 0x14(sp)
    lw      s4, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = text): v0 = its end
DebugEnd:
    lbu     v0, 0(a0)
    bnez    v0, DebugEnd
    addiu   a0, a0, 1
    jr      ra
    addiu   v0, a0, -1

; s2 = record, s3 = unit: v0 = its name. Changes v1.
DebugName:
    li      v0, DebugUnits
    bne     v0, s2, @@monster
    nop
    li      v0, DebugYou
    jr      ra
    nop
@@monster:
    lbu     v1, UNIT_ID(s3)
    sltiu   v0, v1, MAX_ID + 1
    bnez    v0, @@known
    nop
    li      v1, 0
@@known:
    beqz    v1, @@none
    sll     v1, v1, 2
    li      v0, MonsterNames
    addu    v0, v0, v1
    lw      v0, 0(v0)
    beqz    v0, @@none
    nop
    jr      ra
    nop
@@none:
    li      v0, DebugUnknown
    jr      ra
    nop

; Once a frame everywhere: puts what there is of the log on the memory stick
DebugFlush:
    li      t0, DebugLogWait
    lw      v0, 0(t0)
    addiu   v0, v0, 1
    sw      v0, 0(t0)
    li      v1, DebugLogLength
    lw      v1, 0(v1)
    beqz    v1, @@none
    sltiu   v1, v1, DEBUG_LOG_ROOM / 2
    beqz    v1, @@write
    sltiu   v0, v0, DEBUG_LOG_EVERY
    beqz    v0, @@write
    nop
@@none:
    jr      ra
    nop
@@write:
    sw      zero, 0(t0)
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s0, 0x08(sp)
    li      a0, DebugLogPath
    li      a1, 0x302               ; write, append, create
    jal     IoOpen
    li      a2, 0x1FF
    bltz    v0, @@return
    move    s0, v0
    li      t0, DebugLogBegun
    lw      v0, 0(t0)
    bnez    v0, @@lines
    li      v0, 1
    sw      v0, 0(t0)
    move    a0, s0                  ; first what the columns are, once per start of the game
    li      a1, DebugLogHead
    li      a2, DebugLogHeadEnd - DebugLogHead
    jal     IoWrite
    nop
@@lines:
    move    a0, s0
    li      t0, DebugLogLength
    lw      a2, 0(t0)
    li      a1, DebugLogText
    jal     IoWrite
    nop
    li      t0, DebugLogLength
    sw      zero, 0(t0)
    jal     IoClose
    move    a0, s0
@@return:
    lw      s0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The table: s0 = hud, s1 = font, s7 = hunter
DebugDraw:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    li      v0, SettingValues
    lbu     v0, OPT_DEBUG(v0)
    beqz    v0, @@return
    nop
    li      a0, DebugUnits
    li      a1, DEBUG_X
    jal     DebugSide
    li      a2, 0
    jal     DebugLagDraw
    nop
    jal     DebugChoose
    nop
    beqz    v0, @@return
    move    a0, v0
    li      a1, DEBUG_X2
    jal     DebugSide
    li      a2, 1
@@return:
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; v0 = the record of the monster to show, or 0: the nearest large one in the hunter's area, else the nearest.
DebugChoose:
    li      t0, DebugUnits + DBU_SIZE
    li      t1, MONSTER_SLOTS
    li      v0, 0
    li      t9, 0x7F000000          ; the best distance yet, as a float
@@next:
    lw      t2, DBU_UNIT(t0)
    beqz    t2, @@skip
    nop
    lbu     v1, UNIT_AREA(t2)
    lbu     t3, UNIT_AREA(s7)
    bne     v1, t3, @@skip
    lh      v1, UNIT_HP(t2)
    blez    v1, @@skip
    lbu     v1, UNIT_ID(t2)
    beqz    v1, @@skip
    sltiu   t3, v1, MAX_ID + 1
    beqz    t3, @@skip
    li      t3, 400
    mult    v1, t3
    mflo    v1
    li      t3, MONSTER_STATS
    addu    v1, v1, t3
    lbu     t4, STATS_LARGE(v1)
    lwc1    f0, PLAYER_X(t2)
    lwc1    f1, PLAYER_X(s7)
    sub.s   f0, f0, f1
    mul.s   f0, f0, f0
    lwc1    f1, PLAYER_X + 8(t2)
    lwc1    f2, PLAYER_X + 8(s7)
    sub.s   f1, f1, f2
    mul.s   f1, f1, f1
    add.s   f0, f0, f1
    mfc1    v1, f0                  ; not negative: floats compare like whole numbers
    bnez    t4, @@large
    nop
    li      t3, 0x20000000          ; small ones after all large ones
    addu    v1, v1, t3
@@large:
    li      t3, DebugShown          ; the one shown stays for a little longer
    lw      t3, 0(t3)
    bne     t3, t0, @@compare
    lui     t3, 0x0080              ; as if at 0.7 of the distance
    sltu    t4, v1, t3
    bnez    t4, @@compare
    nop
    subu    v1, v1, t3
@@compare:
    sltu    t3, v1, t9
    beqz    t3, @@skip
    nop
    move    t9, v1
    move    v0, t0
@@skip:
    addiu   t1, t1, -1
    bnez    t1, @@next
    addiu   t0, t0, DBU_SIZE
    li      t3, DebugShown
    jr      ra
    sw      v0, 0(t3)

; (a0 = record, a1 = x, a2 = 0 the player, 1 a monster)
DebugSide:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s2, 0x28(sp)
    sw      s3, 0x24(sp)
    sw      s4, 0x20(sp)
    sw      s5, 0x1C(sp)
    sw      s6, 0x18(sp)
    move    s2, a0
    move    s4, a1
    move    s5, a2
    lw      s3, DBU_UNIT(s2)
    beqz    s3, @@return
    nop
    addiu   a1, s4, -2
    li      a2, DEBUG_Y - 2
    li      a3, DEBUG_W
    beqzl   s5, @@plate
    li      a3, DEBUG_W_YOU
@@plate:
    jal     DrawPlate
    li      t0, 2*DEBUG_STEP + (1 + DBU_KEPT - 1)*DEBUG_STEP + 3
    li      a0, 8
    jal     SetTextSize
    li      a1, 8
    jal     DebugName
    nop
    move    t0, v0
    move    a1, s4
    li      a2, DEBUG_Y
    li      a3, DebugTitle
    bnez    s5, @@title
    lbu     t1, UNIT_ID(s3)
    li      a3, DebugTitleYou
    li      v0, SettingValues
    lbu     v0, OPT_SMOOTH(v0)
    li      t1, 30
    sllv    t1, t1, v0
@@title:
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    jal     DrawText
    move    a0, s1
    move    a1, s4
    li      a2, DEBUG_Y + DEBUG_STEP
    li      a3, DebugHeadYou
    beqz    s5, @@head
    nop
    li      a3, DebugHeadMonster
@@head:
    li      v0, C_GREY
    sb      v0, FONT_STYLE+2(s1)
    jal     DrawText
    move    a0, s1
    ; The movement now: green while safe, red while its attack can hit
    lbu     v0, DBU_NOW(s2)
    li      t4, C_YELLOW
    beqz    v0, @@now
    li      v1, 1
    li      t4, C_GREEN
    beq     v0, v1, @@now
    nop
    li      t4, C_RED
@@now:
    addiu   a0, s2, DBU_ENTRY
    jal     DebugRow
    li      a2, DEBUG_Y + 2*DEBUG_STEP
    li      s6, 1
@@old:
    lw      v0, DBU_COUNT(s2)
    subu    v0, v0, s6
    bltz    v0, @@return
    andi    v0, v0, DBU_KEPT - 1
    li      v1, DBM_SIZE
    mult    v0, v1
    mflo    v0
    addu    a0, v0, s2
    addiu   a0, a0, DBU_OLD
    li      v1, DEBUG_STEP
    mult    s6, v1
    mflo    a2
    addiu   a2, a2, DEBUG_Y + 2*DEBUG_STEP
    jal     DebugRow
    li      t4, C_WHITE
    addiu   s6, s6, 1
    slti    v0, s6, DBU_KEPT
    bnez    v0, @@old
    nop
@@return:
    lw      s6, 0x18(sp)
    lw      s5, 0x1C(sp)
    lw      s4, 0x20(sp)
    lw      s3, 0x24(sp)
    lw      s2, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (a0 = movement, a2 = y, t4 = colour), s4 = x, s5 = 1 for a monster
DebugRow:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    sw      s3, 0x14(sp)
    sw      a2, 0x10(sp)
    sw      t4, 0x0C(sp)
    move    s2, a0
    bnez    s5, @@coloured
    lhu     v0, DBM_LOST(s2)
    bnez    v0, @@coloured
    li      t4, C_RED
    lbu     v0, DBM_KIND(s2)
    beqz    v0, @@given
    lbu     v0, DBM_THROUGH(s2)
    bnez    v0, @@coloured
    li      t4, C_GREEN
@@given:
    lw      t4, 0x0C(sp)
@@coloured:
    sb      t4, FONT_STYLE+2(s1)
    lbu     a2, DBM_CLASS(s2)
    lbu     a3, DBM_ACTION(s2)
    lhu     t0, DBM_MOVEMENT(s2)
    lhu     t1, DBM_FRAMES(s2)
    li      v0, SettingValues       ; with 60 FPS in frames of those, two for each of the game's steps
    lbu     v0, OPT_SMOOTH(v0)
    sllv    t1, t1, v0
    li      a1, DebugFormatRow
    li      a0, DebugText
    jal     Sprintf
    nop
    li      a0, DebugText
    jal     DebugEnd
    nop
    move    s3, v0
    lhu     a2, DBM_SAFE_AT(s2)
    lhu     a3, DBM_SAFE(s2)
    beqz    s5, @@span
    nop
    lhu     a2, DBM_LIVE_AT(s2)
    lhu     a3, DBM_LIVE(s2)
@@span:
    beqz    a3, @@kind
    addu    a3, a3, a2
    addiu   a3, a3, -1              ; the last one
    li      v0, SettingValues
    lbu     v0, OPT_SMOOTH(v0)
    sllv    a3, a3, v0
    sllv    a2, a2, v0
    subu    a2, a2, v0              ; step 2 is the frames 3 and 4
    li      a1, DebugFormatSpan
    jal     Sprintf
    move    a0, s3
    jal     DebugEnd
    move    a0, s3
    move    s3, v0
@@kind:
    lbu     a2, DBM_KIND(s2)
    beqz    a2, @@lost
    lbu     v1, DBM_THROUGH(s2)
    li      a1, DebugFormatThrough
    bnez    v1, @@name
    li      v0, 1
    li      a1, DebugFormatRoll
    beq     a2, v0, @@name
    nop
    li      a1, DebugFormatDodge
@@name:
    jal     Sprintf
    move    a0, s3
    jal     DebugEnd
    move    a0, s3
    move    s3, v0
@@lost:
    lhu     a2, DBM_LOST(s2)
    beqz    a2, @@draw
    nop
    bnez    s5, @@draw
    nop
    li      a1, DebugFormatHit
    jal     Sprintf
    move    a0, s3
@@draw:
    move    a1, s4
    lw      a2, 0x10(sp)
    li      a3, FormatText
    li      t0, DebugText
    jal     DrawText
    move    a0, s1
    lw      s3, 0x14(sp)
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; How long the player waits from pressing cross to seeing the dodge begin. The PSP stamps each look at the
; buttons with its time, and a picture is seen from the refresh after it was handed over; if two wait, the later.

; (a0 = LAG_...), also in interrupts
DebugEvent:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     MicroTime
    sw      a0, 0x08(sp)
    lw      a0, 0x08(sp)
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
    li      t0, DebugTimes
    lw      t1, LAG_STAGE(t0)
    li      v1, LAG_REFRESH
    beq     a0, v1, @@refresh
    li      v1, LAG_DODGE
    beq     a0, v1, @@dodge
    li      v1, LAG_DRAWN
    beq     a0, v1, @@drawn
    addiu   t2, a0, -LAG_BETWEEN + 1        ; handed over: 1 or 2
    li      v1, 2
    bne     t1, v1, @@next
    nop
    addiu   t2, t2, 2
@@next:
    jr      ra
    sw      t2, LAG_NEXT(t0)
@@drawn:
    li      v1, 1
    bne     t1, v1, @@return
    li      v1, 2
    sw      v1, LAG_STAGE(t0)
@@return:
    jr      ra
    nop
@@dodge:
    li      t3, DebugPress
    lw      v1, 4(t3)
    beqz    v1, @@return
    nop
    sw      zero, 4(t3)
    lw      v1, 0(t3)
    sw      v1, LAG_FROM(t0)
    subu    v0, v0, v1
    sw      v0, LAG_AT_DODGE(t0)
    sw      zero, LAG_AT_FIRST(t0)
    sw      zero, LAG_AT_FULL(t0)
    sw      zero, LAG_READY(t0)
    li      v1, 1
    jr      ra
    sw      v1, LAG_STAGE(t0)
@@refresh:
    lw      t2, LAG_NEXT(t0)
    beqz    t2, @@return
    sw      zero, LAG_NEXT(t0)
    andi    t3, t2, 1               ; count it
    xori    t3, t3, 1
    sll     t3, t3, 2
    addu    t3, t3, t0
    lw      v1, LAG_SHOWN(t3)
    addiu   v1, v1, 1
    sw      v1, LAG_SHOWN(t3)
    sltiu   v1, t2, 3
    bnez    v1, @@return
    li      v1, 2
    bne     t1, v1, @@return
    lw      v1, LAG_FROM(t0)
    subu    v0, v0, v1
    lw      v1, LAG_AT_FIRST(t0)
    bnez    v1, @@full
    li      v1, 4
    sw      v0, LAG_AT_FIRST(t0)
@@full:
    bne     t2, v1, @@return
    li      v1, 1
    sw      v0, LAG_AT_FULL(t0)
    sw      zero, LAG_STAGE(t0)
    jr      ra
    sw      v1, LAG_READY(t0)

; Once a frame: adds a measured dodge to the averages of 30 or 60 FPS
DebugAverage:
    li      t0, DebugTimes
    lw      v0, LAG_READY(t0)
    beqz    v0, @@return
    sw      zero, LAG_READY(t0)
    lw      t1, LAG_AT_DODGE(t0)
    li      v1, DebugMeasured       ; for the log, when the dodge ends
    sw      t1, 0(v1)
    lw      v0, LAG_AT_FIRST(t0)
    sw      v0, 4(v1)
    lw      v0, LAG_AT_FULL(t0)
    sw      v0, 8(v1)
    li      v0, LAG_MOST
    sltu    v0, v0, t1
    bnez    v0, @@return
    nop
    li      v0, SettingValues
    lbu     v0, OPT_SMOOTH(v0)
    sll     v0, v0, 4
    li      t2, DebugSums
    addu    t2, t2, v0
    lw      v0, 0(t2)
    addiu   v0, v0, 1
    sw      v0, 0(t2)
    lw      v0, 4(t2)
    lw      v1, LAG_AT_FIRST(t0)
    addu    v0, v0, v1
    sw      v0, 4(t2)
    lw      v0, 8(t2)
    lw      v1, LAG_AT_FULL(t0)
    addu    v0, v0, v1
    sw      v0, 8(t2)
@@return:
    jr      ra
    nop

; Under the player's table: s0 = hud, s1 = font
DebugLagDraw:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s2, 0x18(sp)
    sw      s3, 0x14(sp)
    li      a1, DEBUG_X - 2
    li      a2, DEBUG_Y + 10*DEBUG_STEP + 2
    li      a3, DEBUG_W
    jal     DrawPlate
    li      t0, 3*DEBUG_STEP + 1
    li      a0, 8
    jal     SetTextSize
    li      a1, 8
    li      v0, C_GREY
    sb      v0, FONT_STYLE+2(s1)
    li      a1, DEBUG_X
    li      a2, DEBUG_Y + 10*DEBUG_STEP + 3
    li      a3, FormatText
    li      t0, DebugLagHead
    jal     DrawText
    move    a0, s1
    li      v0, C_WHITE
    sb      v0, FONT_STYLE+2(s1)
    li      s2, DebugSums
    li      s3, 0
@@next:
    lw      t3, 0(s2)
    beqz    t3, @@skip
    li      v0, 1000
    mult    t3, v0
    mflo    v0
    lw      t1, 4(s2)
    divu    t1, v0
    mflo    t1
    lw      t2, 8(s2)
    divu    t2, v0
    mflo    t2
    li      t0, 30
    sllv    t0, t0, s3
    li      a1, DEBUG_X
    li      v0, DEBUG_STEP
    mult    s3, v0
    mflo    a2
    addiu   a2, a2, DEBUG_Y + 11*DEBUG_STEP + 3
    li      a3, DebugLagRow
    jal     DrawText
    move    a0, s1
@@skip:
    addiu   s3, s3, 1
    slti    v0, s3, 2
    bnez    v0, @@next
    addiu   s2, s2, 16
    lw      s3, 0x14(sp)
    lw      s2, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

DebugYou:       .asciiz "Hunter"
DebugUnknown:   .asciiz "?"
DebugTitle:     .asciiz "%s %d"
DebugTitleYou:  .asciiz "%s, %d FPS"
DebugHeadYou:   .asciiz "Act  Move Frames Safe"
DebugHeadMonster: .asciiz "Act  Move Frames Hits"
DebugFormatRow: .asciiz "%d.%-3d%4d %5d"
DebugFormatSpan: .asciiz "  %d-%d"
DebugFormatRoll: .asciiz " Roll"
DebugFormatDodge: .asciiz " Dodge %d"
DebugFormatThrough: .asciiz " THROUGH"
DebugFormatHit: .asciiz " HIT %d"
DebugLagHead:   .asciiz "Button to picture"
DebugLagRow:    .asciiz "%d FPS: %d ms, whole %d, x%d"
DebugLine1:     .asciiz "%d,%d,%s,%d,%d,%d"
DebugLine2:     .asciiz ",%d,%d,%d,%d,%d,%d"
DebugLine3:     .asciiz ",%d,%d,%d,%d,%d"
DebugLine4:     .ascii ",%d,%d,%d,%d", 13, 10, 0
DebugLogPath:   .asciiz "ms0:/PSP/SAVEDATA/MHF1XLOG.CSV"
DebugLogHead:   .ascii "start frame,slot (0 = you),who,class,action,movement,frames (30 a second),last movement frame (60 a second),"
                .ascii "safe from frame,safe frames,attack can hit from frame,attack frames,health lost,"
                .ascii "dodge (1 = roll),roll protection setting,60 FPS on,monster number,steps an attack touched it while safe,"
                .ascii "button to dodge (microseconds),button to first picture,button to finished picture", 13, 10
DebugLogHeadEnd:
.align 4
DebugText:      .fill 64
DebugTimes:     .fill 40
DebugMeasured:  .fill 12              ; the last dodge: LAG_AT_DODGE, LAG_AT_FIRST, LAG_AT_FULL
DebugSums:      .fill 32               ; 30 and 60 FPS: how many, microseconds to the first picture, to the finished
DebugTime:      .word 0
DebugShown:     .word 0
DebugLogWait:   .word 0
DebugLogBegun:  .word 0
DebugLogLength: .word 0
DebugUnits:     .fill DEBUG_UNITS*DBU_SIZE
DebugLogText:   .fill DEBUG_LOG_ROOM

.align 4
; In place of the test whether an attack hits a hunter: (a0 = attack, a1 = who attacks, a2 = hunter).
; The game only asks while the attack can hit, and leaves at once if the hunter is safe. For the player it looks
; anyway: would it have touched? The answer is kept, and the game is told that it misses.
DebugAttack:
    li      t8, DebugLive
    lw      t9, 0(t8)
    sltiu   v0, t9, DEBUG_LIVE_MOST
    beqz    v0, @@listed
    sll     v1, t9, 2
    addu    v1, v1, t8
    sw      a1, 4(v1)
    addiu   t9, t9, 1
    sw      t9, 0(t8)
@@listed:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@go
    nop
    li      t8, DebugUnits
    lw      t8, 0(t8)
    bne     t8, a2, @@go            ; not the player
    nop
    lhu     t9, UNIT_SAFE(a2)
    beqz    t9, @@go
    nop
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      t9, 0x08(sp)
    sw      a2, 0x04(sp)
    li      t8, DebugAsking
    li      v0, 1
    sw      v0, 0(t8)
    jal     AttackHits
    sh      zero, UNIT_SAFE(a2)
    li      t8, DebugAsking
    sw      zero, 0(t8)
    lw      a2, 0x04(sp)
    lw      t9, 0x08(sp)
    sh      t9, UNIT_SAFE(a2)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
@@go:
    j       AttackHits
    nop

; In place of the two tests in it whether the attack touches the body: v0 = 1 if so
DebugTouch1:
    li      t9, AttackTouch1
    b       DebugTouch
    nop
DebugTouch2:
    li      t9, AttackTouch2
DebugTouch:
    li      t8, DebugAsking
    lw      t8, 0(t8)
    bnez    t8, @@asking
    nop
    jr      t9
    nop
@@asking:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jalr    t9
    nop
    andi    v0, v0, 0xFF
    li      v1, 1
    bne     v0, v1, @@misses
    nop
    li      v0, DebugThreat
    sw      v1, 0(v0)
@@misses:
    li      v0, 0
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

DebugKind:      .word 0             ; the dodge that just began, 1 to 3
DebugThreat:    .word 0             ; an attack would have touched the player in this frame, who was safe
DebugAsking:    .word 0             ; 1 = only looking
DebugPress:     .word 0, 0          ; when cross was last pressed, and 1 until it began a dodge
DebugLive:      .word 0             ; how many, and who attacked in this frame
                .fill 4*DEBUG_LIVE_MOST
.align 4
