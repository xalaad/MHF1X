; The START menu with eight rows a page and the notice of SOS flares (menu.asm), which are there only once ExtraState is -1.

.org GAPS + 59*512
.area GAP_SIZE
; In place of the calls that move the cursor of the menu: (a0 = hud, a1 = where the row is, a2 = buttons, a3 = 12)
TownMenuGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       TownMenuMove
    nop
@@game:
    j       MenuMove
    nop
QuestMenuGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       QuestMenuMove
    nop
@@game:
    j       MenuMove
    nop

; In place of the calls that draw its window: (a0 = hud, a1 = the window, a2 = title, a3 = row, t0, t1 = 1 in towns)
MenuBoxGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       MenuBox
    nop
@@game:
    j       DrawMenuBox
    nop

; In place of the calls that look up the text of the help below: (a0 = texts, a1 = id)
QuestHelpGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       QuestMenuHelp
    nop
@@game:
    j       QuestTextHook
    nop
TownHelpGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       TownMenuHelp
    nop
@@game:
    j       TownTextHook
    nop

; In place of a call that draws a town's HUD, once a frame: (a0 = hud)
TownHudGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@game
    nop
    j       TownHud
    nop
@@game:
    j       DrawTownHud
    nop

; In quests, once a frame: (a0 = hud)
ToastGate:
    li      v0, ExtraState
    lw      v0, 0(v0)
    bgez    v0, @@none
    nop
    j       ToastDraw
    nop
@@none:
    jr      ra
    nop
.endarea

.org GAPS + 64*512
.area GAP_SIZE
SetNotice:      .asciiz "SOS Notices"
SetNoticeHelp:  .ascii "In towns: tells you when hunters of any", 10, "server ask for help. See START, SOS Flares.", 0
.endarea
