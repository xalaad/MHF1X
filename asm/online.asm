; Changing equipment or eating in the online Gathering Hall. The game sends a player's look
; (equipment and Felyne skills) only on joining, so the mod sends it again after a change.
; It is a message of a type the game does not know: without the mod it is ignored.

LOOK_MESSAGE    equ 0x4D            ; the game's own are 0 to 15
LOOK_MARK       equ 0x3158484D      ; "MHX1": raise the digit if the layout changes
LOOK_SIZE       equ 0x20
PACKET_TO       equ 4               ; 6 bytes, all FF for everybody
PACKET_DATA     equ 0xC
PACKET_LENGTH   equ 0x300           ; u16
SENDER          equ 0x28            ; in the frame of the game's receiving function

; In place of the call that makes the player's own look, at the end of a change of equipment.
; a0 = save
LookHook:
    addiu   sp, sp, -0x10
    sw      ra, 0xC(sp)
    jal     MakeLook
    nop
    lw      ra, 0xC(sp)
    j       SendLook
    addiu   sp, sp, 0x10

; In place of the call that tells the others that a player has been loaded. Someone who joined
; later has our look from when we joined, so they get the current one.
LoadedHook:
    addiu   sp, sp, -0x10
    sw      ra, 0xC(sp)
    jal     SendMessage
    nop
    lw      ra, 0xC(sp)
    addiu   sp, sp, 0x10

SendLook:
    addiu   sp, sp, -0x320
    sw      ra, 0x31C(sp)
    lui     v0, hi(ONLINE_PTR)
    jal     IsOnline
    lw      a0, lo(ONLINE_PTR)(v0)
    beqz    v0, @@return
    lui     v0, hi(NETWORK_PTR)
    lw      v0, lo(NETWORK_PTR)(v0)
    lbu     v0, NETWORK_STATE(v0)
    addiu   v0, v0, -2              ; the game sends nothing in the states 0, 1 and 5 either
    sltiu   v0, v0, 3
    beqz    v0, @@return
    li      v0, LOOK_MESSAGE
    sw      v0, 0x10(sp)
    li      v0, -1
    sw      v0, 0x10 + PACKET_TO(sp)
    sh      v0, 0x10 + PACKET_TO + 4(sp)
    li      v0, LOOK_MARK
    sw      v0, 0x10 + PACKET_DATA(sp)
    li      v0, PACKET_DATA + 4 + LOOK_SIZE
    sh      v0, 0x10 + PACKET_LENGTH(sp)
    addiu   a0, sp, 0x10 + PACKET_DATA + 4
    lui     v0, hi(SAVE_PTR)
    lw      a1, lo(SAVE_PTR)(v0)
    addiu   a1, a1, SAVE_LOOK
    jal     CopyBytes
    li      a2, LOOK_SIZE
    jal     SendToAll
    addiu   a0, sp, 0x10
    ; Our own entry in the list of members too, or it would keep the old look.
    lui     v0, hi(SCENE_PTR)
    lw      a1, lo(SCENE_PTR)(v0)
    lui     v0, hi(NETWORK_PTR)
    lw      a0, lo(NETWORK_PTR)(v0)
    jal     FindMember
    addiu   a1, a1, SCENE_HUNTERS
    beqz    v0, @@return
    addiu   a0, v0, MEMBER_LOOK
    addiu   a1, sp, 0x10 + PACKET_DATA + 4
    jal     CopyBytes
    li      a2, LOOK_SIZE
@@return:
    lw      ra, 0x31C(sp)
    jr      ra
    addiu   sp, sp, 0x320

; Jumped to where the game looks up the type of a message, only in towns.
; v1 = type, s1 = message, s2 = network. s0 to s2 are restored at RECEIVE_DONE.
ReceiveHook:
    sltiu   v0, v1, 0x10
    beqz    v0, @@not_known
    li      v0, LOOK_MESSAGE
    j       RECEIVE_KNOWN
    nop
@@not_known:
    bne     v1, v0, @@done
    lw      v0, PACKET_DATA(s1)
    li      v1, LOOK_MARK
    bne     v0, v1, @@done
    move    a0, s2
    jal     FindMember
    addiu   a1, sp, SENDER
    beqz    v0, @@done
    addiu   s2, v0, MEMBER_LOOK
    ; The same look again changes nothing. Without this, two games would answer each other forever.
    move    a0, s2
    addiu   a1, s1, PACKET_DATA + 4
    jal     CompareBytes
    li      a2, LOOK_SIZE
    beqz    v0, @@done
    move    a0, s2
    addiu   a1, s1, PACKET_DATA + 4
    jal     CopyBytes
    li      a2, LOOK_SIZE
    ; The game draws only the hunters of our own quest, up to 3. For the others the list is
    ; enough: they are loaded from it when they join. One still being loaded is loaded again.
    lui     v0, hi(SCENE_PTR)
    lw      s1, lo(SCENE_PTR)(v0)
    li      s0, 1                   ; 0 is our own
    addiu   s1, s1, SCENE_HUNTERS + 8
@@hunter:
    move    a0, s1
    addiu   a1, sp, SENDER
    jal     CompareBytes
    li      a2, 6
    beqz    v0, @@drawn
    addiu   s1, s1, 8
    addiu   s0, s0, 1
    sltiu   v0, s0, 4
    bnez    v0, @@hunter
    nop
    b       @@done
    nop
@@drawn:
    move    a0, s0
    jal     LoadAgain
    move    a1, s2
@@done:
    j       RECEIVE_DONE
    nop

; (a0 = slot, a1 = look): a hunter who is drawn is taken away first. Loaded over the files that are being drawn, the game stands still.
LoadAgain:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    jal     CancelLoad
    sw      a1, 0x04(sp)
    lui     v0, hi(LOADER_PTR)
    lw      a0, lo(LOADER_PTR)(v0)
    jal     UnloadPlayer
    lw      a1, 0x08(sp)
    lui     v0, hi(LOADER_PTR)
    lw      a0, lo(LOADER_PTR)(v0)
    lw      a1, 0x08(sp)
    jal     LoadPlayer              ; the game's own way to draw a player who joined
    lw      a2, 0x04(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = slot): its loads that did not begin yet are forgotten
CancelLoad:
    lui     v0, hi(LOADER_PTR)
    lw      t0, lo(LOADER_PTR)(v0)
    li      t1, LOADER_JOBS - 1     ; jobs to look at
    addiu   t0, t0, LOADER_JOB
@@job:
    lw      v0, 0(t0)
    li      v1, 1
    bne     v0, v1, @@next
    lw      v0, 4(t0)
    bne     v0, a0, @@next
    move    t2, t0
    li      t3, LOADER_JOB/4        ; the later ones move up
    mult    t3, t1
    mflo    t3
    addiu   t3, t3, -LOADER_JOB/4
@@word:
    blez    t3, @@last
    lw      v0, LOADER_JOB(t2)
    sw      v0, 0(t2)
    addiu   t3, t3, -1
    b       @@word
    addiu   t2, t2, 4
@@last:
    sw      zero, 0(t2)
    addiu   t1, t1, -1
    bnez    t1, @@job               ; the one that moved here
    nop
    jr      ra
    nop
@@next:
    addiu   t1, t1, -1
    bnez    t1, @@job
    addiu   t0, t0, LOADER_JOB
    jr      ra
    nop

; In place of the call that queues our own hunter after a change of equipment: (a0 = loader). The game puts the new files together in
; slot 1 and empties it, as nobody else is in one's house. In a hall the hunter of that slot is taken away first, and comes back after.
OwnHook:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, 0x08(sp)
    jal     CancelLoad
    li      a0, 1
    lw      a0, 0x08(sp)
    jal     UnloadPlayer
    li      a1, 1
    jal     LoadOwn
    lw      a0, 0x08(sp)
    lui     v0, hi(SCENE_PTR)
    lw      a1, lo(SCENE_PTR)(v0)
    beqz    a1, @@return
    lui     v0, hi(NETWORK_PTR)
    lw      a0, lo(NETWORK_PTR)(v0)
    beqz    a0, @@return
    lw      v0, SCENE_HUNTERS + 8(a1)
    lhu     v1, SCENE_HUNTERS + 12(a1)
    or      v0, v0, v1
    beqz    v0, @@return            ; nobody there
    nop
    jal     FindMember
    addiu   a1, a1, SCENE_HUNTERS + 8
    beqz    v0, @@return
    addiu   a2, v0, MEMBER_LOOK
    lw      a0, 0x08(sp)
    jal     LoadPlayer
    li      a1, 1
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10
