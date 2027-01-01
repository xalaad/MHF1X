; The ways to the village's quest board (village.asm), to the time of a hunt that ran already (late.asm) and to faster
; loading (files.asm)

.org GAPS + 65*512
.area GAP_SIZE
; Jumped to for circle at a quest board: s1 = menu, s3 = player. The one in the village is only there once ExtraState is -1
VillageGate:
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_ROOM(v0)
    li      v1, ROOM_VILLAGE
    bne     v0, v1, @@game
    nop
    jal     VillageOpen
    nop
    j       SPOT_DONE
    nop
@@game:
    j       SPOT_BOARD
    nop

; In place of the call that asks whether the hunter is online, for the text at a quest board: (a0)
VillageHint:
    lui     v0, hi(SAVE_PTR)
    lw      v0, lo(SAVE_PTR)(v0)
    lbu     v0, SAVE_ROOM(v0)
    li      v1, ROOM_VILLAGE
    bne     v0, v1, @@game
    nop
    jr      ra
    li      v0, 1
@@game:
    j       IsOnlineToo
    nop

; In place of the call that writes "Time limit": (a0 = quest, a1 = to, a2 = text, a3 = minutes)
TimeGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       LateTimeText
    nop
@@game:
    j       QuestPrint
    nop

; In place of the queue's turn in each frame: (a0 = queue)
FilesGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       FilesFrame
    nop
@@game:
    j       QueueFrame
    nop

; A bug of the game: in towns there is no list of monsters, but behind the map's edge the camera reads it: a crash, if one is unlucky
CameraGate:
    lui     v0, hi(MONSTERS_PTR)
    lw      v0, lo(MONSTERS_PTR)(v0)
    beqz    v0, @@none
    nop
    j       CameraBodies
    nop
@@none:
    jr      ra
    nop
.endarea
