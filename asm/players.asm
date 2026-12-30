; The players in the chosen hall, beside the list of online halls. A hall only tells the names set
; in the PSP or the emulator: hunters are exchanged after really entering.

PLAYERS_SHOWN   equ 10
NAME_SIZE       equ 12
PEER_NAME       equ 4
HALL_NO_ANSWER  equ 0xFE            ; in HallCounts, and above it: not known
PEERS_FRAME     equ (0x30 + PLAYERS_SHOWN*PEER_SIZE)

; a0 = hall, a1 = number of players: keeps their names
KeepPlayers:
    addiu   sp, sp, -PEERS_FRAME
    sw      ra, 0x1C(sp)
    sw      s0, 0x18(sp)
    sll     v0, a0, 7               ; 120 bytes each
    sll     v1, a0, 3
    subu    v0, v0, v1
    li      s0, PlayerNames         ; in the room of a drawing (weakness.asm), which has to be read again
    addu    s0, s0, v0
    li      v0, WeakShown
    sw      zero, 0(v0)
    move    a0, s0
    move    v0, zero
    addiu   v1, s0, PLAYERS_SHOWN*NAME_SIZE
@@clear:
    sw      zero, 0(a0)
    addiu   a0, a0, 4
    bne     a0, v1, @@clear
    nop
    sltiu   v0, a1, PLAYERS_SHOWN
    bnez    v0, @@size
    li      v0, PEER_SIZE
    li      a1, PLAYERS_SHOWN
@@size:
    mult    a1, v0
    mflo    v0
    sw      v0, 0x10(sp)
    addiu   a0, sp, 0x10
    jal     AdhocPeers
    addiu   a1, sp, 0x20
    bltz    v0, @@return
    lw      a0, 0x10(sp)            ; bytes written
    addiu   a1, sp, 0x20
    addu    a0, a0, a1              ; their end
@@player:
    sltu    v0, a1, a0
    beqz    v0, @@return
    li      t0, 0
@@letter:
    addu    v0, a1, t0
    lbu     v1, PEER_NAME(v0)
    beqz    v1, @@next
    addiu   v0, v1, -0x20
    sltiu   v0, v0, 0x5F
    bnez    v0, @@plain
    addu    v0, s0, t0
    li      v1, 0x3F                ; "?" for what the font may not have
@@plain:
    sb      v1, 0(v0)
    addiu   t0, t0, 1
    slti    v0, t0, NAME_SIZE - 1
    bnez    v0, @@letter
    nop
@@next:
    addiu   s0, s0, NAME_SIZE
    b       @@player
    addiu   a1, a1, PEER_SIZE
@@return:
    lw      s0, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, PEERS_FRAME

; a0 = menu, s1 = font
DrawPlayers:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s0, 0x28(sp)
    sw      s2, 0x24(sp)
    sw      s3, 0x20(sp)
    lb      v0, MENU_CURSOR(a0)
    li      v1, HallCounts
    addu    v1, v1, v0
    lbu     s2, 0(v1)
    sll     v1, v0, 7
    sll     v0, v0, 3
    subu    v1, v1, v0
    li      s3, PlayerNames
    addu    s3, s3, v1
    li      v0, HALL_NO_ANSWER
    sltu    v0, s2, v0
    beqz    v0, @@return            ; not known: no box
    li      s0, 1                   ; lines
    beqz    s2, @@box
    sltiu   v0, s2, PLAYERS_SHOWN
    bnez    v0, @@box
    move    s0, s2
    li      s0, PLAYERS_SHOWN
@@box:
    lui     a0, hi(HUD_PTR)
    lw      a0, lo(HUD_PTR)(a0)
    li      a1, PLAYERS_X
    li      a2, HALLS_WINDOW_Y
    li      a3, PLAYERS_W
    sll     t0, s0, 4
    addiu   t0, t0, 42
    jal     DrawCardBox
    li      t1, 0xFF
    li      a1, PLAYERS_X + 14
    li      a2, HALLS_WINDOW_Y + 12
    li      a3, TextPlayers
    jal     DrawColoured
    li      t4, C_YELLOW
    bnez    s2, @@names
    li      s2, HALLS_WINDOW_Y + 30 ; y
    li      a1, PLAYERS_X + 14
    move    a2, s2
    li      a3, TextNobodyHere
    jal     DrawColoured
    li      t4, C_GREY
    b       @@return
    nop
@@names:
    sb      zero, FONT_STYLE+2(s1)
    move    t0, s3
    lbu     v0, 0(s3)
    bnez    v0, @@named
    nop
    li      t0, TextNoName
@@named:
    li      a3, TextPlayer
    move    a0, s1
    li      a1, PLAYERS_X + 14
    jal     DrawText
    move    a2, s2
    addiu   s3, s3, NAME_SIZE
    addiu   s0, s0, -1
    bnez    s0, @@names
    addiu   s2, s2, 16
@@return:
    sb      zero, FONT_STYLE+2(s1)
    lw      s3, 0x20(sp)
    lw      s2, 0x24(sp)
    lw      s0, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

TextPlayers:    .asciiz "Players"
TextNobodyHere: .asciiz "Nobody"
TextNoName:     .asciiz "No name"
TextPlayer:     .asciiz "%s"
.align 4
