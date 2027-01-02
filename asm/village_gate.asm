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

; In place of the calls that show the time of a quest, at its start and later: (a0 = hud, a1 = text, on the stack)
BeginsGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       ToastBegins
    nop
@@game:
    j       ShowCopy
    nop
TimeGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       ToastTime
    nop
@@game:
    j       ShowCopy
    nop

; In place of the game's line that somebody broke off from the group: our pop-up has told it ten seconds before (toast.asm)
BrokeOffGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bltz    v0, @@told
    nop
    j       AddMessage
    nop
@@told:
    jr      ra
    nop

; In place of LinkGone: (link, places)
GoneGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       LateGossip
    nop
@@game:
    j       LinkGone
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

.org GAPS + 73*512
.area GAP_SIZE
; In place of GameHallLog: (hud)
HallLogGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       HallLog
    nop
@@game:
    j       GameHallLog
    nop
.endarea

.org GAPS + 74*512
.area GAP_SIZE
; In place of GameAskPosted: (network)
AskPostedGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       PostedAsk
    nop
@@game:
    j       GameAskPosted
    nop
.endarea

.org GAPS + 75*512
.area GAP_SIZE
; The screen with the rewards (rewards.asm)
RewardKeysGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       RewardButtons
    nop
@@game:
    j       GetButtons
    nop
RewardMoveGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       RewardMove
    nop
@@game:
    j       MoveRow
    nop
RewardRowsGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       RewardWindow
    nop
@@game:
    j       DrawHallWindow
    nop
RewardGridGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       RewardGrid
    nop
@@game:
    j       DrawRewards
    nop
RewardHelpGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       RewardHelp
    nop
@@game:
    j       DrawHelp
    nop
RewardTimeGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       RewardTime
    nop
@@game:
    j       DrawBox
    nop
.endarea
