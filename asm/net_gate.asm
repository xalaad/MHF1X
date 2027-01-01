; The part of the online screen that is always in memory. The screen itself (net.asm) is read from the disc
; to the room of the event quests, like the materials screens, when a hunter goes online with the option
; "Online Gathering Hall" on Manual. It is shown before the game connects, so it works offline too.
; In gaps of the table of letters, as settings_texts.asm.

NET_STAY        equ 0               ; what NetFrame returns
NET_GO          equ 1
NET_BACK        equ 2

.org GAPS + 28*512
.area GAP_SIZE
; In place of the start of state 1 of the online menu. s0 = menu, and its stack is there already
NetGate:
    li      v0, NetHop
    lw      v0, 0(v0)
    bnez    v0, @@go                ; the quest board has chosen the hall
    lui     v0, hi(SettingValues + OPT_HALL)
    lb      v0, lo(SettingValues + OPT_HALL)(v0)
    beqz    v0, @@go                ; Auto: the game finds a hall by itself
    nop
    li      v1, NetOpen
    lw      v0, 0(v1)
    bgtz    v0, @@frame
    nop
    bltz    v0, @@leaving
    nop
    li      v0, NetPicked
    li      v1, -1
    sw      v1, 0(v0)
    li      v0, EventLoaded         ; the screen takes the quest's place
    sw      zero, 0(v0)
    li      a0, NetPath
    li      a1, 0
    li      a2, NetSize
    li      a3, EventQuest
    jal     ReadDisc
    nop
    beqz    v0, @@go
    nop
    jal     DcacheWritebackAll
    nop
    jal     IcacheInvalidateAll
    nop
    li      v1, NetOpen
    li      v0, 1
    sw      v0, 0(v1)
    jal     StartNet
    nop
@@frame:
    jal     NetFrame
    nop
    beqz    v0, @@stay
    li      v1, NET_GO
    li      t0, NetOpen
    li      t1, -1
    bne     v0, v1, @@stay
    sw      t1, 0(t0)               ; left, but only once circle is up
    sw      zero, 0(t0)
@@go:
    lui     v0, hi(ONLINE_PTR)
    jal     OneMoreOnline
    lw      a0, lo(ONLINE_PTR)(v0)
    j       MENU_CONNECT
    nop
@@stay:
    j       MENU_NEXT_FRAME
    nop
; Circle also talks to the staff, and the hunter is moved after this in the same frame: leaving at once
; would open the screen again
@@leaving:
    lui     v0, hi(PAD_HELD)
    lw      v0, lo(PAD_HELD)(v0)
    lui     t0, hi(PRESSED)
    lhu     t0, lo(PRESSED)(t0)
    or      v0, v0, t0
    andi    v0, v0, BUTTON_CIRCLE
    bnez    v0, @@stay
    nop
    li      t0, NetOpen
    sw      zero, 0(t0)
    ; as after closing the connection, which takes one off again
    lui     v0, hi(ONLINE_PTR)
    jal     OneMoreOnline
    lw      a0, lo(ONLINE_PTR)(v0)
    j       MENU_LEAVE
    nop
.endarea

.org GAPS + 29*512
.area GAP_SIZE
; In place of reading the option, once after the game's search: v0 = 0 to let it find a hall.
; s0 = menu. The hall was chosen before, so the menu goes on with joining it.
HallsStart:
    li      v1, NetHop
    lw      v1, 0(v1)
    lui     v0, hi(SettingValues + OPT_HALL)
    lb      v0, lo(SettingValues + OPT_HALL)(v0)
    or      v0, v0, v1
    beqz    v0, @@return
    nop
    li      v1, NetPicked
    lw      v1, 0(v1)
    bltz    v1, @@return            ; the screen could not be read
    li      v0, 0
    sb      v1, MENU_CURSOR(s0)
    li      v1, STATE_LIST
    sw      v1, MENU_STATE(s0)
    li      v0, 1
@@return:
    jr      ra
    nop

.align 4
NetOpen:        .word 0             ; 1 while it is open, -1 until circle is up
NetPicked:      .word -1            ; the hall, 0 to 9
NetHop:         .word 0             ; 1: we go there by the quest board (board.asm)
NetKeepRead:    .word 0
NetKeep:        .ascii "MH1N"       ; the file:
NetWorld:       .byte 0             ; the world used last
NetCode:        .ascii "AAAAA"      ; of the private world
                .byte 0, 0
NET_KEEP_SIZE   equ 12
NetKeepPath:    .asciiz "ms0:/PSP/SAVEDATA/MHF1XNET.BIN"
NetPath:        .asciiz NET_PATH
.endarea
