; Repairs of the game's own bugs. The one for dropped button presses is in main.asm.

; Called when the game brings the hunter's guild card up to date on entering a town.
; (a0 = save), s5 = save after the delay slot: v0 = what the hook replaced, a0 = save.
; The card holds the PSP's network address from the day the hunter was made. Friends' games
; compare it with the real one, so friendship stopped growing after a move to another PSP.
CardHook:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      zero, 0x10(sp)
    sw      zero, 0x14(sp)
    jal     LoadSettings            ; the Gathering Hall option is needed from here on
    nop
    jal     GetNetworkAddress
    addiu   a0, sp, 0x10
    bltz    v0, @@return            ; none: keep the old one
    lw      v0, 0x10(sp)
    lhu     v1, 0x14(sp)
    or      t0, v0, v1
    beqz    t0, @@return
    nop
    sw      v0, SAVE_ADDRESS(s5)
    sh      v1, SAVE_ADDRESS+4(s5)
@@return:
    move    a0, s5
    lw      ra, 0x1C(sp)
    lbu     v0, 0x295(a0)
    jr      ra
    addiu   sp, sp, 0x20

; (v0 = save): v0 = the HP a Yian Garuga that got away comes back with, 0 for a new one.
; The game took any number but 0 for one that got away. A last hit can leave less than 0:
; from then on every Garuga of these quests was dead on arrival, and they couldn't be won.
GarugaHook:
    lh      v1, SAVE_GARUGA_HP(v0)
    bgtz    v1, @@return
    nop
    sw      zero, SAVE_GARUGA_PARTS(v0) ; nor the parts broken before
    li      v1, 0
@@return:
    jr      ra
    move    v0, v1

; (font, a1 = JIS code, v0 = the same): v0 = Unicode, 0x3F when it has none. The mod is where the
; codes without a letter were, so those are answered here.
LetterOf:
    beqz    v0, @@return
    addiu   v1, v0, -0xE0
    sltiu   v1, v1, 0x2121 - 0xE0
    bnez    v1, @@none
    sltiu   v1, v0, 0x7427
    beqz    v1, @@none
    sltiu   v1, v0, 0x2121
    bnez    v1, @@read
    andi    v1, v0, 0xFF            ; between the rows there is more of the mod
    addiu   v1, v1, -0x21
    sltiu   v1, v1, 94
    beqz    v1, @@none
    nop
@@read:
    sll     v1, v0, 1
    lui     v0, hi(LETTERS)
    addu    v0, v0, v1
    lhu     v0, lo(LETTERS)(v0)
    bnez    v0, @@return
    nop
@@none:
    li      v0, 0x3F
@@return:
    jr      ra
    nop

; Treshi only gives out treasure hunts online. In place of the call that asks: (a0 = connection): v0 = 1 if so
TreasureHook:
    li      v0, SettingValues
    lbu     v0, OPT_TREASURE(v0)
    beqz    v0, @@game
    nop
    jr      ra
    nop
@@game:
    j       IsOnline
    nop
