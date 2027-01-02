; Only in builds made with --debug: catches what goes wrong online in the moment it does, and keeps the first of each kind with the last
; messages before it. The games tell each other twice a second what they think (BUG_MARK), and each compares that with its own.
; Read by tests/bench/bugs.py from the memory, and from ms0:/PSP/SAVEDATA/MHF1XBUG.BIN of any device.

BUG_MARK        equ 0x4358484D          ; "MHXC"
BUG_ZERO        equ 1                   ; the kinds, as in BugNames. The hunter is at 0,0
BUG_STAYED      equ 2                   ; the area is another one, the place is not
BUG_TWO         equ 3                   ; two lead a monster
BUG_NONE        equ 4                   ; nobody does
BUG_AREA        equ 5                   ; we see another hunter in an area where it is not
BUG_HEALTH      equ 6                   ; a monster's health differs, and nobody hits it
BUG_FAINTS      equ 7                   ; the quest's faints differ
BUG_JOIN        equ 8                   ; the way into a hunt does not end,
BUG_LET         equ 9                   ; or letting somebody in,
BUG_LOAD        equ 10                  ; or the loading of a hunter in a hall,
BUG_FAINT       equ 11                  ; or a faint,
BUG_WAY         equ 12                  ; or the way to another area
BUG_HOOK        equ 13                  ; a function of ours changed a register that it has to keep
BUG_STANDS      equ 14                  ; no picture for some seconds
BUG_BOARD       equ 15                  ; a quest board, or the way to its quest, holds the hunter
BUG_MOST        equ 16                  ; in the log
; One in the log
BL_KIND         equ 0
BL_CLOCK        equ 4                   ; microseconds
BL_TIME         equ 8                   ; of the quest
BL_WHERE        equ 12                  ; u8 own place, area, loaded area, the network's state
BL_DOES         equ 16                  ; u8 class, action, on the way, the link's state
BL_SPOT         equ 20                  ; 3 floats
BL_HEALTH       equ 32
BL_KEY          equ 36                  ; what was wrong,
BL_DETAIL       equ 40                  ; with whom or which
BL_MESSAGES     equ 44                  ; how many there had been
BL_REGISTERS    equ 48                  ; s0 to s7, fp, gp, sp, ra. Of BUG_HOOK as they came back, KEY = the function, DETAIL = which
BL_SIZE         equ 96
; A message
BM_MOST         equ 128
BM_CLOCK        equ 0
BM_KIND         equ 4                   ; u16: 1 sent, 2 came, by the game's links; 3, 4 by its broadcasts; 5, 6 by ours
BM_LENGTH       equ 6                   ; u16
BM_WHO          equ 8                   ; the channel, or the last four bytes of the address
BM_DATA         equ 12
BM_SIZE         equ 32
; What the games tell
BT_PLACE        equ 4                   ; u8
BT_AREA         equ 5
BT_MOVES        equ 6
BT_FAINTS       equ 7
BT_LEADS        equ 8                   ; a bit for each monster
BT_KINDS        equ 12                  ; 20 u8
BT_HEALTH       equ 32                  ; 20 s16
BT_BYTES        equ 72
BP_FROM         equ 72                  ; kept with it: the address, and when it came
BP_CLOCK        equ 80
BP_SIZE         equ 84
BUG_EVERY       equ 500000
BUG_FRESH       equ 1500000
; Places in BugSlots
BG_TWO          equ 16
BG_NONE         equ 36
BG_HEALTH       equ 56
BG_AREA         equ 76
BG_FAINTS       equ 80
BG_HUNT         equ 84                  ; those before, from 4 on, are forgotten outside of a hunt
BG_OPEN         equ 84
BG_PHASE        equ 85
BG_STEP         equ 86
BG_COUNT        equ 87
BUG_STEPS       equ 0x01C661E0          ; those steps of the game's board that wait for the network or a file, and not for a button
BUG_LOADER      equ 0x09942690          ; pointer, in lobby_task.ovl. Its first job, and how far that is:
BUG_LOADER_STEP equ 0x140

.align 4
BugSlots:       .fill BG_COUNT*16       ; what is wrong or 0, since when
BugPeers:       .fill 4*BP_SIZE
BugOut:         .word BUG_MARK
                .fill BT_BYTES - 4
BugTold:        .word 0                 ; a bit for each kind
BugFrameAt:     .word 0                 ; clock of the last frame
BugSentAt:      .word 0
BugMe:          .word 0                 ; our hunter in a hunt, or 0
BugLast:        .word 0, 0, 0           ; area and place in the last frame
BugFrom:        .word 0, 0, 0           ; 1: the area has changed since, and the place before
BugShow:        .word 0                 ; the kind to say on the screen
BugKeep:        .word 0                 ; 1: to be written
BugBreak:       .word 0                 ; for the test: 1 = a function of ours changes s3
HookFrames:     .fill 16*HF_SIZE
BugFile:        .ascii "MH1B"
                .word BL_SIZE, BUG_MOST, BM_SIZE, BM_MOST
BugCount:       .word 0
BugMessages:    .word 0                 ; how many there have been. None is kept after the first bug
BugLog:         .fill BUG_MOST*BL_SIZE
BugRing:        .fill BM_MOST*BM_SIZE
BugFileEnd:

; Once a frame, everywhere, in the game's main thread
BugFrame:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s0, 0x38(sp)
    sw      s1, 0x34(sp)
    sw      s2, 0x30(sp)
    sw      s3, 0x2C(sp)
    sw      s4, 0x28(sp)
    sw      s5, 0x24(sp)
    sw      s6, 0x20(sp)
    sw      s7, 0x1C(sp)
    jal     SystemTimeLow
    nop
    move    s7, v0
    li      t0, BugFrameAt
    sw      s7, 0(t0)
    ; From now on the hooks are looked after, in this thread
    li      t0, HookTop
    lw      v0, 0(t0)
    bnez    v0, @@hooks
    addiu   t1, sp, 0x800
    li      v0, HookFrames + HF_SIZE
    sw      v0, 0(t0)
    li      v1, -1
    sw      v1, HF_SP-HF_SIZE(v0)
    li      t0, HookMain
    sw      t1, 0(t0)
@@hooks:
    li      t0, BugBreak
    lw      v0, 0(t0)
    beqz    v0, @@kept
    sw      zero, 0(t0)
    la      at, BugBreaker
    jal     HookEnter
    nop
@@kept:
    li      t0, HookBad
    lw      v0, 0(t0)
    beqz    v0, @@hook_fine
    move    a1, v0
    lw      a3, 4(t0)
    li      a0, 0
    li      a2, 0
    jal     BugRule
    li      t0, BUG_HOOK
@@hook_fine:

    ; s1 = save, s4 = network or 0, s6 = its state
    lui     v0, hi(SAVE_PTR)
    lw      s1, lo(SAVE_PTR)(v0)
    li      s6, 0
    li      v1, PingGate
    lw      v0, PG_NETWORK(v1)
    beqz    v0, @@state
    lui     v0, hi(NETWORK_PTR)
    lw      s4, lo(NETWORK_PTR)(v0)
    move    a0, s4
    jal     BugPointer
    nop
    beqz    v0, @@state
    nop
    lbu     s6, NETWORK_STATE_(s4)
@@state:
    ; A hunter that is being loaded in a hall
    li      a1, 0
    addiu   v0, s6, -2
    sltiu   v0, v0, 2
    beqz    v0, @@loads
    lbu     v0, SAVE_ROOM(s1)
    li      v1, ROOM_HALL
    bne     v0, v1, @@loads
    lui     v0, hi(BUG_LOADER)
    lw      s0, lo(BUG_LOADER)(v0)
    jal     BugPointer
    move    a0, s0
    li      a1, 0
    beqz    v0, @@loads
    nop
    lw      v0, 0(s0)
    beqz    v0, @@loads
    lw      v1, BUG_LOADER_STEP(s0)
    sll     v0, v0, 24
    lw      a3, 4(s0)
    andi    v1, v1, 0xFFFF
    or      a1, v0, v1
@@loads:
    li      a0, 1
    li      a2, 12000000
    jal     BugRule
    li      t0, BUG_LOAD

    ; The ways in
    li      t1, Late
    li      a1, 0
    li      v1, 5
    bne     s6, v1, @@guest
    lw      v0, LT_GUEST(t1)
    xori    v0, v0, 1
    sltiu   a1, v0, 1
@@guest:
    lw      a3, LT_STEP(t1)
    li      a0, 2
    li      a2, 60000000
    jal     BugRule
    li      t0, BUG_JOIN
    li      t1, Late
    lw      a1, LT_BUSY(t1)
    beqz    a1, @@busy
    lw      a3, LT_PLACE(t1)
    li      t2, LINK
    lbu     t2, LK_STATE(t2)
    xori    t2, t2, 4
    bnezl   t2, @@busy              ; the hunt is over, and with it that: the hunter reads its end, or saves
    li      a1, 0
    lw      v0, LT_START(t1)
    ori     a1, v0, 1               ; each on its own
@@busy:
    li      a0, 3
    li      a2, 70000000
    jal     BugRule
    li      t0, BUG_LET
    jal     BugBoards
    nop
    jal     BugHunt
    nop

    ; Say it, and keep it
    li      t0, BugShow
    lw      a3, 0(t0)
    beqz    a3, @@shown
    sw      zero, 0(t0)
    sll     v0, a3, 2
    li      a1, BugNames
    addu    a1, a1, v0
    lw      a1, 0(a1)
    li      a0, ToastBug
    move    a2, a3
    jal     ToastAdd
    li      t1, 0
@@shown:
    li      t0, BugKeep
    lw      v0, 0(t0)
    beqz    v0, @@return
    sw      zero, 0(t0)
    jal     BugWriteFile
    nop
@@return:
    lw      s7, 0x1C(sp)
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

; Our boards, the game's own, and the way to a quest. s1 = save, s7 = clock
BugBoards:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sw      s2, 0x14(sp)
    li      s2, Board
    lui     v0, hi(MENU_PTR)
    lw      s0, lo(MENU_PTR)(v0)
    lbu     v0, SAVE_ROOM(s1)
    li      v1, ROOM_HALL
    beq     v0, v1, @@town
    li      v1, ROOM_VILLAGE
    bne     v0, v1, @@none          ; elsewhere the menu is not there
    nop
@@town:
    jal     BugPointer
    move    a0, s0
    beqz    v0, @@none
    nop
    ; Open for us, but the game has closed it
    lw      a3, 0(s0)
    lw      a1, B_OPEN(s2)
    xori    v0, a3, MENU_BOARD
    bnez    v0, @@open
    nop
    li      a1, 0
@@open:
    li      a0, BG_OPEN
    li      a2, 3000000
    jal     BugRule
    li      t0, BUG_BOARD
    ; On the way. While it looks for the quest the hunter can use another menu
    lw      a1, B_PHASE(s2)
    li      v1, 4
    lw      v0, B_START(s2)
    beql    a1, v1, @@phase         ; each answer that it has to wait for its turn begins anew
    ori     a1, v0, 1
    sltiu   v0, a1, 3
    bnez    v0, @@phase
    lw      v0, 0(s0)
    sltiu   v0, v0, 2               ; no menu, or the card on the board
    bnez    v0, @@phase
    nop
    li      a1, 0
@@phase:
    li      a0, BG_PHASE
    li      a2, 45000000
    lw      a3, B_MARK(s2)
    jal     BugRule
    li      t0, BUG_BOARD
    ; The game's board waits
    li      a1, 0
    lw      v0, B_OPEN(s2)
    xori    v0, v0, 2
    bnez    v0, @@step
    lbu     a3, GAME_BOARD(s0)
    sltiu   v0, a3, 32
    beqz    v0, @@step
    nop
    li      v0, BUG_STEPS
    srlv    v0, v0, a3
    andi    v0, v0, 1
    beqz    v0, @@step
    nop
    addiu   a1, a3, 0x100
@@step:
    li      a0, BG_STEP
    li      a2, 30000000
    jal     BugRule
    li      t0, BUG_BOARD
    b       @@return
    nop
@@none:
    li      t0, BugSlots + BG_OPEN*16
    sw      zero, 0(t0)
    sw      zero, 16(t0)
    sw      zero, 32(t0)
@@return:
    lw      s2, 0x14(sp)
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0): v0 = 1 if that can be a pointer. Changes only v0 and v1
BugPointer:
    andi    v0, a0, 3
    bnez    v0, @@no
    lui     v1, 0x0880
    sltu    v0, a0, v1
    bnez    v0, @@no
    lui     v1, 0x0A00
    jr      ra
    sltu    v0, a0, v1
@@no:
    jr      ra
    li      v0, 0

; For the test
BugBreaker:
    jr      ra
    addiu   s3, s3, 1

; What only a hunt can have. s1 = save, s4 = network, s6 = its state, s7 = clock
BugHunt:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      s1, 0x38(sp)
    sw      s4, 0x34(sp)
    sw      s6, 0x30(sp)
    sw      fp, 0x2C(sp)
    li      v1, 5
    bne     s6, v1, @@none
    nop
    li      t0, LINK
    lbu     v0, LK_STATE(t0)
    li      v1, 4
    bne     v0, v1, @@none
    lbu     fp, LK_OWN(t0)
    sltiu   v0, fp, 4
    beqz    v0, @@none
    addu    t1, t0, fp
    lbu     v0, LK_PEER(t1)
    li      v1, 3
    bne     v0, v1, @@none
    lui     v0, hi(UNITS_PTR)
    lw      a0, lo(UNITS_PTR)(v0)
    jal     BugPointer
    move    s2, a0
    beqz    v0, @@none
    sll     v0, fp, 2
    addu    v0, v0, s2
    lw      s0, 0x0C(v0)
    jal     BugPointer
    move    a0, s0
    beqz    v0, @@none
    lui     v0, hi(MONSTERS_PTR)
    lw      s3, lo(MONSTERS_PTR)(v0)
    jal     BugPointer
    move    a0, s3
    beqz    v0, @@none
    nop
    b       @@hunts
    nop
@@none:
    li      t0, BugMe
    sw      zero, 0(t0)
    li      t0, BugLast
    sw      zero, 0(t0)
    li      t0, BugFrom
    sw      zero, 0(t0)
    li      t0, BugSlots + 4*16
    li      t1, BG_HUNT - 4
@@forget:
    sw      zero, 0(t0)
    addiu   t1, t1, -1
    bnez    t1, @@forget
    addiu   t0, t0, 16
    b       @@return
    nop

@@hunts:
    li      t0, BugMe
    sw      s0, 0(t0)
    ; At 0,0
    lw      v0, UNIT_SPOT(s0)
    lw      v1, UNIT_SPOT+8(s0)
    or      v0, v0, v1
    sll     v0, v0, 1               ; -0.0 too
    sltiu   a1, v0, 1
    li      a0, 4
    li      a2, 500000
    lbu     a3, UNIT_AREA(s0)
    jal     BugRule
    li      t0, BUG_ZERO
    ; Another area, the same place
    li      t0, BugLast
    li      t1, BugFrom
    lw      v0, 0(t0)
    lbu     v1, UNIT_AREA(s0)
    lw      t2, UNIT_SPOT(s0)
    lw      t3, UNIT_SPOT+8(s0)
    beqz    v0, @@arrived
    addiu   v1, v1, 1               ; 0 = not known
    beq     v0, v1, @@arrived
    li      t4, 1
    lw      t5, 4(t0)
    lw      t6, 8(t0)
    sw      t4, 0(t1)
    sw      t5, 4(t1)
    sw      t6, 8(t1)
@@arrived:
    sw      v1, 0(t0)
    sw      t2, 4(t0)
    sw      t3, 8(t0)
    lw      a1, 0(t1)
    beqz    a1, @@stayed
    lw      v0, 4(t1)
    bne     v0, t2, @@away
    lw      v0, 8(t1)
    beq     v0, t3, @@stayed
    nop
@@away:
    sw      zero, 0(t1)
    li      a1, 0
@@stayed:
    li      a0, 5
    li      a2, 4000000
    lbu     a3, UNIT_AREA(s0)
    jal     BugRule
    li      t0, BUG_STAYED
    lbu     a3, UNIT_AREA(s0)
    lbu     v0, SAVE_ROOM(s1)
    xor     a1, a3, v0
    lbu     v0, 0x2B(s1)            ; as QuestEnded: behind the end the game takes the area away
    sltiu   v0, v0, 3
    beqzl   v0, @@ended
    li      a1, 0
@@ended:
    li      a0, 6
    li      a2, 4000000
    jal     BugRule
    li      t0, BUG_STAYED
    ; A faint, and a way
    lbu     v0, UNIT_CLASS(s0)
    addiu   v0, v0, -3
    sltiu   a1, v0, 2
    li      a0, 7
    li      a2, 30000000
    lbu     a3, UNIT_ACTION(s0)
    jal     BugRule
    li      t0, BUG_FAINT
    lbu     a1, UNIT_MOVES(s0)
    sltu    a1, zero, a1
    li      a0, 8
    li      a2, 15000000
    lbu     a3, UNIT_AREA(s0)
    jal     BugRule
    li      t0, BUG_WAY

    ; The other hunters, by place. s5 = place, s6 = its word. 0x10(sp) = those in our area who told, 0x14(sp) = all in our area
    sw      zero, 0x10(sp)
    sw      zero, 0x14(sp)
    li      s5, 0
    li      s6, BugPeers
@@hunter:
    beq     s5, fp, @@next_hunter
    nop
    jal     BugHears
    nop
    sw      v0, 0x18(sp)
    sll     v1, s5, 2
    addu    v1, v1, s2
    lw      a0, 0x0C(v1)
    sw      a0, 0x1C(sp)
    jal     BugPointer
    nop
    beqz    v0, @@no_hunter
    lw      a0, 0x1C(sp)
    lbu     t1, UNIT_AREA(a0)
    lbu     t2, UNIT_AREA(s0)
    bne     t1, t2, @@elsewhere
    lw      v0, 0x14(sp)
    addiu   v0, v0, 1
    sw      v0, 0x14(sp)
@@elsewhere:
    lw      v0, 0x18(sp)
    beqz    v0, @@no_hunter
    lbu     v0, BT_MOVES(s6)
    bnez    v0, @@no_hunter
    lbu     a3, BT_AREA(s6)
    bne     a3, t2, @@not_here
    lw      v0, 0x10(sp)
    li      v1, 1
    sllv    v1, v1, s5
    or      v0, v0, v1
    sw      v0, 0x10(sp)
@@not_here:
    xor     a1, a3, t1
    sll     v0, s5, 8
    or      a3, a3, v0
    addiu   a0, s5, BG_AREA
    li      a2, 2000000
    jal     BugRule
    li      t0, BUG_AREA
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    lbu     v0, QUEST_GOALS + QUEST_FAINTS(v0)
    lbu     a3, BT_FAINTS(s6)
    xor     a1, a3, v0
    sll     v0, s5, 8
    or      a3, a3, v0
    addiu   a0, s5, BG_FAINTS
    li      a2, 2000000
    jal     BugRule
    li      t0, BUG_FAINTS
    b       @@next_hunter
    nop
@@no_hunter:
    addiu   a0, s5, BG_AREA
    jal     BugRule
    li      a1, 0
    addiu   a0, s5, BG_FAINTS
    jal     BugRule
    li      a1, 0
@@next_hunter:
    addiu   s5, s5, 1
    sltiu   v0, s5, 4
    bnez    v0, @@hunter
    addiu   s6, s6, BP_SIZE

    ; The monsters. s5 = which, s6 = it, s1 = those we lead
    li      s5, 0
    li      s1, 0
@@monster:
    sll     v0, s5, 2
    addu    v0, v0, s3
    lw      s6, MONSTERS_FIRST(v0)
    li      t0, BugOut
    addu    t1, t0, s5
    sb      zero, BT_KINDS(t1)
    jal     BugPointer
    move    a0, s6
    beqz    v0, @@nothing
    lbu     t2, UNIT_ID(s6)
    li      t0, BugOut
    addu    t1, t0, s5
    addu    t3, t1, s5
    lbu     v0, UNIT_AREA(s6)
    lbu     v1, UNIT_AREA(s0)
    bne     v0, v1, @@nothing
    lh      t4, UNIT_HP(s6)
    blez    t4, @@nothing
    li      v0, ID_ROCK             ; each game has its own of these
    beq     t2, v0, @@nothing
    li      v0, ID_ELDER
    beq     t2, v0, @@nothing
    li      v0, ID_CART
    beq     t2, v0, @@nothing
    sb      t2, BT_KINDS(t1)
    sh      t4, BT_HEALTH(t3)
    ; What the others in this area say about it
    lbu     t5, UNIT_MINE(s6)
    sltu    t5, zero, t5
    sllv    v0, t5, s5
    or      s1, s1, v0
    move    t6, t5                  ; so many lead it
    li      t7, 0                   ; who else
    li      t8, 0                   ; health that differs
    li      t3, 0
    li      t0, BugPeers
@@peer:
    lw      v0, 0x10(sp)
    srlv    v0, v0, t3
    andi    v0, v0, 1
    beqz    v0, @@next_peer
    addu    v1, t0, s5
    lbu     v0, BT_KINDS(v1)
    bne     v0, t2, @@next_peer
    addu    v1, v1, s5
    lh      v0, BT_HEALTH(v1)
    beq     v0, t4, @@leads
    andi    v1, t4, 0xFFFF
    sll     v0, v0, 16
    or      t8, v0, v1
@@leads:
    lw      v0, BT_LEADS(t0)
    srlv    v0, v0, s5
    andi    v0, v0, 1
    beqz    v0, @@next_peer
    nop
    addiu   t6, t6, 1
    addiu   t7, t3, 1
@@next_peer:
    addiu   t3, t3, 1
    sltiu   v0, t3, 4
    bnez    v0, @@peer
    addiu   t0, t0, BP_SIZE
    sw      t8, 0x20(sp)
    sw      t6, 0x24(sp)
    ; Two, for more than a second
    li      a1, 0
    sltiu   v0, t6, 2
    bnez    v0, @@led
    sll     a3, t2, 8
    move    a1, t7
@@led:
    or      a3, a3, s5
    sw      a3, 0x28(sp)
    addiu   a0, s5, BG_TWO
    li      a2, 1500000             ; what the others say is up to half a second old
    jal     BugRule
    li      t0, BUG_TWO
    ; None. Who comes into an area listens for 2.5 seconds first. Only if all who are here have told
    lw      a1, 0x24(sp)
    sltiu   a1, a1, 1
    lw      v0, 0x10(sp)
    lw      v1, 0x14(sp)
@@bits:
    beqz    v0, @@told
    andi    t1, v0, 1
    subu    v1, v1, t1
    b       @@bits
    srl     v0, v0, 1
@@told:
    bnezl   v1, @@nobody
    li      a1, 0
@@nobody:
    addiu   a0, s5, BG_NONE
    li      a2, 4500000
    lw      a3, 0x28(sp)
    jal     BugRule
    li      t0, BUG_NONE
    lw      a1, 0x20(sp)
    addiu   a0, s5, BG_HEALTH
    li      a2, 2000000
    lw      a3, 0x28(sp)
    jal     BugRule
    li      t0, BUG_HEALTH
    b       @@next_monster
    nop
@@nothing:
    addiu   a0, s5, BG_TWO
    jal     BugRule
    li      a1, 0
    addiu   a0, s5, BG_NONE
    jal     BugRule
    li      a1, 0
    addiu   a0, s5, BG_HEALTH
    jal     BugRule
    li      a1, 0
@@next_monster:
    addiu   s5, s5, 1
    sltiu   v0, s5, MONSTER_SLOTS
    bnez    v0, @@monster
    nop

    ; Tell it
    li      t0, BugSentAt
    lw      v0, 0(t0)
    subu    v0, s7, v0
    li      v1, BUG_EVERY
    sltu    v0, v0, v1
    bnez    v0, @@return
    nop
    sw      s7, 0(t0)
    li      a0, BugOut
    sw      s1, BT_LEADS(a0)
    sb      fp, BT_PLACE(a0)
    lbu     v0, UNIT_AREA(s0)
    sb      v0, BT_AREA(a0)
    lbu     v0, UNIT_MOVES(s0)
    sb      v0, BT_MOVES(a0)
    lui     v0, hi(QUEST_PTR)
    lw      v0, lo(QUEST_PTR)(v0)
    lbu     v0, QUEST_GOALS + QUEST_FAINTS(v0)
    sb      v0, BT_FAINTS(a0)
    jal     SmallSend
    li      a1, BT_BYTES
@@return:
    lw      fp, 0x2C(sp)
    lw      s6, 0x30(sp)
    lw      s4, 0x34(sp)
    lw      s1, 0x38(sp)
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; s5 = place, s6 = its word, s4 = network, s7 = clock: v0 = 1 if that is the hunter of this quest, plays, and told lately
BugHears:
    li      t0, LINK
    addu    t0, t0, s5
    lbu     v0, LK_PEER(t0)
    li      v1, 3
    bne     v0, v1, @@no
    li      v0, MEMBER_SIZE
    mult    s5, v0
    mflo    v0
    addu    v0, v0, s4
    lhu     t1, QUEST_MEMBERS+2(v0)
    lhu     t2, BP_FROM+2(s6)
    bne     t1, t2, @@no
    lhu     t1, QUEST_MEMBERS+4(v0)
    lhu     t2, BP_FROM+4(s6)
    bne     t1, t2, @@no
    lw      v0, BP_CLOCK(s6)
    subu    v0, s7, v0
    li      v1, BUG_FRESH
    jr      ra
    sltu    v0, v0, v1
@@no:
    jr      ra
    li      v0, 0

; (a0 = place in BugSlots, a1 = what is wrong or 0, a2 = how long that may last, a3 = detail, t0 = kind), s7 = clock.
; Something else that is wrong there begins anew
BugRule:
    sll     a0, a0, 4
    li      t1, BugSlots
    addu    t1, t1, a0
    beqz    a1, @@return
    lw      v0, 0(t1)
    beq     v0, a1, @@lasts
    nop
    sw      s7, 4(t1)
    bnez    a2, @@return
    nop
@@lasts:
    lw      v0, 4(t1)
    subu    v0, s7, v0
    sltu    v0, v0, a2
    bnez    v0, @@return
    nop
    li      t2, BugTold
    lw      v0, 0(t2)
    li      v1, 1
    sllv    v1, v1, t0
    and     t3, v0, v1
    bnez    t3, @@return
    or      v0, v0, v1
    sw      v0, 0(t2)
    sw      a1, 0(t1)
    j       BugWrite
    nop
@@return:
    jr      ra
    sw      a1, 0(t1)

; (a1 = what, a3 = detail, t0 = kind), s7 = clock
BugWrite:
    li      t1, BugCount
    lw      v0, 0(t1)
    sltiu   v1, v0, BUG_MOST
    beqz    v1, @@return
    li      v1, BL_SIZE
    mult    v0, v1
    addiu   v0, v0, 1
    mflo    v1
    li      t2, BugLog
    addu    t2, t2, v1
    sw      t0, BL_KIND(t2)
    sw      s7, BL_CLOCK(t2)
    sw      a1, BL_KEY(t2)
    sw      a3, BL_DETAIL(t2)
    li      t3, BugMessages
    lw      v1, 0(t3)
    sw      v1, BL_MESSAGES(t2)
    sw      s0, BL_REGISTERS(t2)
    sw      s1, BL_REGISTERS+4(t2)
    sw      s2, BL_REGISTERS+8(t2)
    sw      s3, BL_REGISTERS+12(t2)
    sw      s4, BL_REGISTERS+16(t2)
    sw      s5, BL_REGISTERS+20(t2)
    sw      s6, BL_REGISTERS+24(t2)
    sw      s7, BL_REGISTERS+28(t2)
    sw      fp, BL_REGISTERS+32(t2)
    sw      gp, BL_REGISTERS+36(t2)
    sw      sp, BL_REGISTERS+40(t2)
    sw      ra, BL_REGISTERS+44(t2)
    li      v1, BUG_HOOK
    bne     t0, v1, @@where
    nop
    li      t3, HookRegisters
    addiu   t4, t2, BL_REGISTERS
    li      t5, 12
@@register:
    lw      v1, 0(t3)
    sw      v1, 0(t4)
    addiu   t3, t3, 4
    addiu   t5, t5, -1
    bnez    t5, @@register
    addiu   t4, t4, 4
@@where:
    lui     v1, hi(SAVE_PTR)
    lw      t3, lo(SAVE_PTR)(v1)
    lbu     v1, SAVE_PLACE(t3)
    sb      v1, BL_WHERE(t2)
    lbu     v1, SAVE_ROOM(t3)
    sb      v1, BL_WHERE+2(t2)
    li      v1, PingGate
    lw      v1, PG_NETWORK(v1)
    beqz    v1, @@offline
    lui     v1, hi(NETWORK_PTR)
    lw      v1, lo(NETWORK_PTR)(v1)
    lbu     v1, NETWORK_STATE_(v1)
    sb      v1, BL_WHERE+3(t2)
@@offline:
    li      t3, LINK
    lbu     v1, LK_STATE(t3)
    sb      v1, BL_DOES+3(t2)
    li      t3, BugMe
    lw      t3, 0(t3)
    beqz    t3, @@written
    lbu     v1, UNIT_AREA(t3)
    sb      v1, BL_WHERE+1(t2)
    lbu     v1, UNIT_CLASS(t3)
    sb      v1, BL_DOES(t2)
    lbu     v1, UNIT_ACTION(t3)
    sb      v1, BL_DOES+1(t2)
    lbu     v1, UNIT_MOVES(t3)
    sb      v1, BL_DOES+2(t2)
    lw      v1, UNIT_SPOT(t3)
    sw      v1, BL_SPOT(t2)
    lw      v1, UNIT_SPOT+4(t3)
    sw      v1, BL_SPOT+4(t2)
    lw      v1, UNIT_SPOT+8(t3)
    sw      v1, BL_SPOT+8(t2)
    lh      v1, UNIT_HP(t3)
    sw      v1, BL_HEALTH(t2)
    lui     v1, hi(QUEST_PTR)
    lw      v1, lo(QUEST_PTR)(v1)
    lw      v1, QUEST_STEPS(v1)
    sw      v1, BL_TIME(t2)
@@written:
    sw      v0, 0(t1)
    li      t3, BugShow
    sw      t0, 0(t3)
    li      t3, BugKeep
    li      v1, 1
    sw      v1, 0(t3)
@@return:
    jr      ra
    nop

; All of it to the memory stick
BugWriteFile:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s0, 0x08(sp)
    li      a0, BugPath
    li      a1, 0x602               ; write, create, truncate
    jal     IoOpen
    li      a2, 0x1FF
    bltz    v0, @@return
    move    s0, v0
    move    a0, s0
    li      a1, BugFile
    li      a2, BugFileEnd - BugFile
    jal     IoWrite
    nop
    jal     IoClose
    move    a0, s0
@@return:
    lw      s0, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In the thread of the ping, which goes on when the game stands still: have there been pictures?
BugWatch:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s7, 0x14(sp)
    li      t0, BugFrameAt
    lw      v0, 0(t0)
    beqz    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    move    s7, v0
    li      t0, BugFrameAt
    lw      t1, 0(t0)
    subu    a1, s7, t1
    bltz    a1, @@return            ; a frame has come meanwhile
    li      v0, 4000000
    sltu    v0, a1, v0
    bnez    v0, @@return
    nop
    li      t0, BugTold
    lw      v0, 0(t0)
    li      v1, 1 << BUG_STANDS
    and     t1, v0, v1
    bnez    t1, @@return
    or      v0, v0, v1
    sw      v0, 0(t0)
    li      v0, BugSlots + 16       ; which hunter was being loaded, and how far
    lw      a3, 0(v0)
    jal     BugWrite
    li      t0, BUG_STANDS
    jal     BugWriteFile
    nop
@@return:
    lw      s7, 0x14(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; In the same thread: (what came is in PingIn, from PingFrom)
BugTake:
    li      t0, PingIn
    lw      v0, 0(t0)
    li      v1, BUG_MARK
    bne     v0, v1, @@return
    nop
    li      v0, PingLength
    lw      v0, 0(v0)
    li      v1, BT_BYTES
    bne     v0, v1, @@return
    lbu     t1, BT_PLACE(t0)
    sltiu   v0, t1, 4
    beqz    v0, @@return
    li      v0, BP_SIZE
    mult    t1, v0
    mflo    v0
    li      t1, BugPeers
    addu    t1, t1, v0
    li      t2, BT_BYTES/4
    move    t3, t1
@@word:
    lw      v0, 0(t0)
    sw      v0, 0(t3)
    addiu   t0, t0, 4
    addiu   t2, t2, -1
    bnez    t2, @@word
    addiu   t3, t3, 4
    li      t0, PingFrom
    lw      v0, 0(t0)
    sw      v0, BP_FROM(t1)
    lw      v0, 4(t0)
    sw      v0, BP_FROM+4(t1)
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SystemTimeLow
    sw      t1, 0x08(sp)
    lw      t1, 0x08(sp)
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
    sw      v0, BP_CLOCK(t1)
@@return:
    jr      ra
    nop

; In place of the calls that send and receive, with their arguments. Each message is noted
BugPtpSend:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a0, 0x10(sp)
    sw      a1, 0x14(sp)
    jal     PtpSend
    sw      a2, 0x18(sp)
    bltz    v0, BugNoted
    li      a0, 1
    lw      a1, 0x10(sp)
    lw      a2, 0x18(sp)
    lw      a2, 0(a2)
    jal     BugNote
    lw      a3, 0x14(sp)
BugNoted:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
; A bad line, for the tests: what comes is held back and let through in bursts, some of it is lost, or nothing comes at all for a time
BadLine:
BadEvery:       .word 0                 ; the longest time between two bursts in microseconds, 0 = a good line
BadLoss:        .word 0                 ; so many of 1000 are lost, only of those messages that may get lost (pdp)
BadSeed:        .word 1
BadCutFor:      .word 0                 ; to be cut for so long, from now on
BadCut:         .word 0                 ; cut until then
BadNext:        .word 0                 ; when the next burst begins
BAD_BURST       equ 50000               ; longer than a frame, or it could fall between two questions
BAD_NOTHING     equ 0x80410709          ; "nothing has come yet"

; v0 = the time until the line is open, 0 = now
BadWait:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, BadLine
    lw      v0, 0(t0)
    lw      v1, 12(t0)
    or      v0, v0, v1
    lw      v1, 16(t0)
    or      v0, v0, v1
    beqz    v0, @@return
    nop
    jal     SystemTimeLow
    nop
    move    t1, v0
    li      t0, BadLine
    lw      v1, 12(t0)
    beqz    v1, @@cut
    addu    v1, v1, t1
    ori     v1, v1, 1
    sw      v1, 16(t0)
    sw      zero, 12(t0)
@@cut:
    lw      v1, 16(t0)
    beqz    v1, @@bursts
    subu    v0, v1, t1
    bgtz    v0, @@return
    nop
    sw      zero, 16(t0)
@@bursts:
    lw      t2, 0(t0)
    beqz    t2, @@return
    li      v0, 0
    lw      v1, 20(t0)
    subu    v0, v1, t1
    bgtz    v0, @@far
    subu    v1, t1, v1
    li      t3, BAD_BURST
    sltu    v0, v1, t3
    bnez    v0, @@return
    li      v0, 0
@@new:
    jal     BadChance
    nop
    divu    v0, t2
    mfhi    v0
    addu    v1, v0, t1
    sw      v1, 20(t0)
    b       @@return
    addiu   v0, v0, 1
@@far:                                  ; from a saved state, with another clock
    sltu    v1, t2, v0
    bnez    v1, @@new
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; v0 = a number below 2^31. Changes v1 too
BadChance:
    li      v1, BadSeed
    lw      v0, 0(v1)
    li      t4, 1103515245
    mult    v0, t4
    mflo    v0
    addiu   v0, v0, 12345
    sw      v0, 0(v1)
    srl     v1, v0, 16
    sll     v0, v0, 15
    xor     v0, v0, v1
    sll     v0, v0, 1
    jr      ra
    srl     v0, v0, 1

; v0 = 1: this message is lost
BadLoses:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      t0, BadLoss
    lw      t0, 0(t0)
    beqz    t0, @@return
    li      v0, 0
    jal     BadChance
    nop
    srl     v0, v0, 8
    li      v1, 1000
    divu    v0, v1
    mfhi    v0
    sltu    v0, v0, t0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; For who waits until something comes: it has come, but is given out only when the line is open
BadHold:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
@@wait:
    jal     BadWait
    nop
    blez    v0, @@return
    nop
    jal     DelayThread
    move    a0, v0
    b       @@wait
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

BugPtpRecv:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      a0, 0x10(sp)
    sw      a1, 0x14(sp)
    sw      a2, 0x18(sp)
    sw      a3, 0x1C(sp)
    sw      t0, 0x20(sp)
    beqz    t0, @@take
    nop
    jal     BadWait
    nop
    blez    v0, @@take
    nop
    li      v0, BAD_NOTHING
    b       @@return
    nop
@@take:
    lw      a0, 0x10(sp)
    lw      a1, 0x14(sp)
    lw      a2, 0x18(sp)
    lw      a3, 0x1C(sp)
    jal     PtpRecv
    lw      t0, 0x20(sp)
    bltz    v0, @@return
    sw      v0, 0x24(sp)
    lw      t0, 0x20(sp)
    bnez    t0, @@note
    nop
    jal     BadHold
    nop
@@note:
    lw      v0, 0x24(sp)
    li      a0, 2
    lw      a1, 0x10(sp)
    lw      a2, 0x18(sp)
    lw      a2, 0(a2)
    jal     BugNote
    lw      a3, 0x14(sp)
@@return:
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40
BugPdpSend:                             ; of the game
    b       BugPdpOut
    li      t4, 3
BugSendPing:                            ; ours
    li      t4, 5
BugPdpOut:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      t4, 0x10(sp)
    lwl     v0, 5(a1)
    lwr     v0, 2(a1)
    sw      v0, 0x14(sp)
    sw      a3, 0x18(sp)
    jal     PdpSend
    sw      t0, 0x0C(sp)
    bltz    v0, BugNoted
    lw      a0, 0x10(sp)
    lw      a1, 0x14(sp)
    lw      a2, 0x0C(sp)
    jal     BugNote
    lw      a3, 0x18(sp)
    b       BugNoted
    nop
BugPdpRecv:
    b       BugPdpIn
    li      t4, 4
BugTakePing:
    li      t4, 6
BugPdpIn:
    addiu   sp, sp, -0x40
    sw      ra, 0x3C(sp)
    sw      a0, 0x10(sp)
    sw      a1, 0x14(sp)
    sw      a2, 0x18(sp)
    sw      a3, 0x1C(sp)
    sw      t0, 0x20(sp)
    sw      t1, 0x24(sp)
    sw      t2, 0x28(sp)
    sw      t4, 0x2C(sp)
    beqz    t2, @@take
    nop
    jal     BadWait
    nop
    blez    v0, @@take
    nop
    li      v0, BAD_NOTHING
    b       @@return
    nop
@@take:
    lw      a0, 0x10(sp)
    lw      a1, 0x14(sp)
    lw      a2, 0x18(sp)
    lw      a3, 0x1C(sp)
    lw      t0, 0x20(sp)
    lw      t1, 0x24(sp)
    jal     FromPdp
    lw      t2, 0x28(sp)
    bltz    v0, @@return
    sw      v0, 0x30(sp)
    lw      t2, 0x28(sp)
    bnez    t2, @@chance
    nop
    jal     BadHold
    nop
@@chance:
    jal     BadLoses
    nop
    bnez    v0, @@lost
    lw      v1, 0x14(sp)
    lw      v0, 0x30(sp)
    lwl     a1, 5(v1)
    lwr     a1, 2(v1)
    lw      a0, 0x2C(sp)
    lw      a2, 0x20(sp)
    lw      a2, 0(a2)
    jal     BugNote
    lw      a3, 0x1C(sp)
    b       @@return
    nop
@@lost:
    li      v0, BAD_NOTHING
@@return:
    lw      ra, 0x3C(sp)
    jr      ra
    addiu   sp, sp, 0x40

; (a0 = BM_KIND, a1 = BM_WHO, a2 = length, a3 = where it is). Keeps v0
BugNote:
    li      t0, BugCount
    lw      t1, 0(t0)
    bnez    t1, @@full
    nop
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      v0, 0x18(sp)
    lw      t1, 4(t0)
    addiu   t2, t1, 1
    sw      t2, 4(t0)
    andi    t1, t1, BM_MOST - 1
    sll     t1, t1, 5
    li      t0, BugRing
    addu    t0, t0, t1
    sh      a0, BM_KIND(t0)
    sh      a2, BM_LENGTH(t0)
    sw      a1, BM_WHO(t0)
    addiu   t3, t0, BM_DATA
    addiu   t4, t0, BM_SIZE
@@byte:
    li      t1, 0
    blez    a2, @@put
    addiu   a2, a2, -1
    lbu     t1, 0(a3)
@@put:
    sb      t1, 0(t3)
    addiu   t3, t3, 1
    bne     t3, t4, @@byte
    addiu   a3, a3, 1
    sw      t0, 0x14(sp)
    jal     SystemTimeLow
    nop
    lw      t0, 0x14(sp)
    sw      v0, BM_CLOCK(t0)
    lw      v0, 0x18(sp)
    lw      ra, 0x1C(sp)
    addiu   sp, sp, 0x20
@@full:
    jr      ra
    nop

ToastBug:       .asciiz "Bug %d"
BugName1:       .asciiz "The hunter is at 0,0"
BugName2:       .asciiz "New area, old place"
BugName3:       .asciiz "A monster has two leaders"
BugName4:       .asciiz "A monster has no leader"
BugName5:       .asciiz "A hunter is in another area"
BugName6:       .asciiz "A monster's health differs"
BugName7:       .asciiz "The faints differ"
BugName8:       .asciiz "Joining does not end"
BugName9:       .asciiz "Letting in does not end"
BugName10:      .asciiz "Loading a hunter does not end"
BugName11:      .asciiz "A faint does not end"
BugName12:      .asciiz "The way does not end"
BugName13:      .asciiz "A hook changed a register"
BugName14:      .asciiz "The game stands still"
BugName15:      .asciiz "A board holds the hunter"
BugPath:        .asciiz "ms0:/PSP/SAVEDATA/MHF1XBUG.BIN"
.align 4
BugNames:       .word BugName1, BugName1, BugName2, BugName3, BugName4, BugName5, BugName6, BugName7, BugName8, BugName9, BugName10
                .word BugName11, BugName12, BugName13, BugName14, BugName15
