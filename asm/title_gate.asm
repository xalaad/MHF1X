; The ways to title.asm from the Options of the title menu (option_task.ovl). Without the extra memory it stays as it was

.org GAPS + 79*512
.area GAP_SIZE
; In place of reading the buttons: (s0 = task): v1 = them
TitleInputGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bltz    v0, @@ours
    lui     v0, hi(PRESSED)
    jr      ra
    lw      v1, lo(PRESSED)(v0)
@@ours:
    j       TitleInput
    nop
; In place of the rows: (a0 = task)
TitleDrawGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bltz    v0, @@ours
    nop
    j       TitleRows
    nop
@@ours:
    j       TitleDraw
    nop
.endarea
