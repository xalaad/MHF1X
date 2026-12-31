; Where the ping (ping.asm) meets the game: it opens its channel only while the game's network is there.

; PingGate
PG_READY        equ 0               ; the thread runs
PG_NETWORK      equ 4               ; the game's network is there
PG_SOCKET       equ 8               ; 0 = none

.org GAPS + 60*512
.area GAP_SIZE
; In place of the call that starts the ad hoc functions
PingOpen:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     AdhocInit
    nop
    bltz    v0, @@return
    nop
    li      v1, PingGate
    li      t0, 1
    sw      zero, PG_SOCKET(v1)
    sw      t0, PG_NETWORK(v1)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; In place of the call that ends them: ours is closed first, or the system would refuse
PingClose:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v1, PingGate
    lw      a0, PG_SOCKET(v1)
    sw      zero, PG_NETWORK(v1)
    sw      zero, PG_SOCKET(v1)
    blez    a0, @@closed
    nop
    jal     PdpDelete
    li      a1, 0
@@closed:
    lw      ra, 0x0C(sp)
    j       AdhocTerm
    addiu   sp, sp, 0x10

; v0 = 1 if pings are to be shown: online, and not switched off
PingShown:
    li      v1, PingGate
    lw      v0, PG_READY(v1)
    lw      v1, PG_NETWORK(v1)
    and     v0, v0, v1
    beqz    v0, @@return
    lui     v1, hi(SettingValues + OPT_PARTY)
    lbu     v0, lo(SettingValues + OPT_PARTY)(v1)
@@return:
    jr      ra
    nop

.align 4
PingGate:       .word 0, 0, 0
.endarea
