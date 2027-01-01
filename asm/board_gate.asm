; The way to the quest board of all halls (board.asm), which is there only once ExtraState is -1.

.org GAPS + 62*512
.area GAP_SIZE
; In place of the call that runs the quest board, once a frame while it is open: (a0 = it)
BoardGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       BoardRun
    nop
@@game:
    j       0x098F39A0
    nop
.endarea
