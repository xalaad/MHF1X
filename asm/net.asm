; The online screen, in steps: first the servers that answer, then the worlds and halls of the chosen one with
; the hunters in them. Beside them help, and if PPSSPP is set to another server, what to enter there: the
; screen notices the change by itself and joins. It is read from the disc (net_gate.asm).
;
; The game reaches other players through the ad hoc server set in PPSSPP. That server tells anybody who logs
; in which groups are open for a game, and whoever enters a group is told first who is in it, then the
; group's own address. So this screen logs in by itself with the PSP's internet functions, which the game
; has but never uses, asks for the groups, and enters every hall for the moment that takes.
; Nothing here waits: every frame does what is possible and leaves.
;
; A world is ten halls whose names start differently. The game makes the names from HALL_PREFIX.

; From Net
N_TAB           equ 0
N_ROW           equ 4               ; the chosen hall
N_SERVER        equ 8               ; the server at the cursor
N_PAGE          equ 12              ; the chosen page of the help
N_COUNT         equ 16              ; servers
N_MINE          equ 20              ; the record of the server PPSSPP is set to
N_CODE          equ 24              ; 1 while the code is changed
N_LETTER        equ 28
N_MOVED         equ 32              ; the player has moved the cursor of the halls
N_WLAN          equ 36              ; from PPSSPP's settings, 0 or 1
N_BUILTIN       equ 40
N_VIEW          equ 44              ; the record of the server whose halls are shown, or 0
N_LOCAL         equ 48              ; the search in the Wi-Fi: 0 not yet, 1 now, 2 done, 3 not possible
N_NEXT          equ 52              ; the last number of the address it tries next
N_MYIP          equ 56
N_DNS           equ 60              ; socket or -1
N_DNS_TIMER     equ 64
N_DNS_TRY       equ 68
N_HELPED        equ 72              ; the help was opened by itself already
N_ASKING        equ 76              ; 0, or 1 and more frames while it waits for PPSSPP's setting to change
N_SHOWN         equ 80              ; servers in Order
N_PLACE         equ 84              ; the cursor's place in it
N_CHOSE         equ 88              ; the player has moved the cursor of the servers
NET_WORDS       equ 96
TAB_SERVERS     equ 0
TAB_HALLS       equ 1
TAB_HELP        equ 2
NET_TABS        equ 3
ASK_FRAMES      equ 60              ; how often it looks at PPSSPP's settings

; A server
SV_HOST         equ 0
SV_PLACE        equ 4
SV_IP           equ 8               ; 0 = not known yet
SV_SOCKET       equ 12              ; or -1
SV_TIMER        equ 16
SV_START        equ 20
SV_MS           equ 24
SV_KNOWN        equ 28              ; the address it had when this was written, or 0
SV_STATE        equ 32              ; u8
SV_NOW          equ 33              ; the hall being counted
SV_PEERS        equ 34
SV_HUNTERS      equ 35              ; in all halls
SV_OPEN         equ 36              ; halls with hunters
SV_LOCAL        equ 37              ; found in the Wi-Fi
SV_OP           equ 38              ; the message being received
SV_AT           equ 39              ; how much of it was
SV_KEEP         equ 40              ; its first 16 bytes
SV_HALLS        equ 56              ; hunters in each hall of each world
SV_SEEN         equ 106             ; it answers: only such servers are shown. Stays while it is asked again
SV_SIZE         equ 108
SERVERS_MOST    equ 10
KNOWN_SIZE      equ 12              ; of KnownServers: host, place, address

ST_LOOK         equ 0               ; its address is not known yet
ST_CONNECT      equ 1
ST_LIST         equ 2
ST_COUNT        equ 3
ST_DONE         equ 4
ST_FAILED       equ 5

WORLDS          equ 5
WORLD_PRIVATE   equ 4
PREFIX_SIZE     equ 6
WORLD_HALLS     equ (WORLDS*10)
ASK             equ 0xFF            ; in SV_HALLS: open, not counted yet
FULL            equ 10
CODE_SIZE       equ 5

NAMES_MOST      equ 60
NAME_SIZE       equ 20              ; u8 hall of all worlds, then the name

SERVER_PORT     equ 0xB06A0210      ; a socket address starts with: size, kind, port 27312
DNS_PORT        equ 0x35000210      ; port 53
PACKET_ROOM     equ 512

SCANS           equ 24              ; addresses tried at a time
SCAN_FRAMES     equ 25
SCAN_SIZE       equ 8               ; socket or -1, u8 number, u8 frames

; PPSSPP's settings were kept in the memory stick's folder by PPSSPP itself. They are only read.
LINE_MOST       equ 80
HOST_MOST       equ 64
HELP_PAGES      equ 5
; How long the texts at the end are
HOST_SOCOM_SIZE equ 9
KEY_SERVER_SIZE equ 17
KEY_WLAN_SIZE   equ 13
KEY_BUILTIN_SIZE equ 20
CHECKER_SIZE    equ 6

StartNet:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    li      s2, Net
    li      v0, WeakShown           ; its memory is the room of a drawing, which has to be read again
    sw      zero, 0(v0)
    li      a0, Net
    li      a1, 0
    jal     ClearBytes
    li      a2, NET_WORDS
    jal     ClearNames
    nop
    li      v0, -1
    sw      v0, N_DNS(s2)
    jal     ReadKeep
    nop
    jal     ReadSettings
    nop
    jal     MakePrefixes
    nop
    jal     MakeServers
    nop
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Reads PPSSPP's settings and asks everybody again. The cursors stay, unless PPSSPP has another server now
Refresh:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    jal     CloseAll
    nop
    sw      zero, N_ASKING(s2)
    sw      zero, N_LOCAL(s2)
    sw      zero, N_DNS_TRY(s2)
    sw      zero, N_DNS_TIMER(s2)
    jal     ClearNames
    nop
    jal     ReadSettings
    nop
    li      a0, HostOwn
    li      a1, HostMine
    jal     SameText
    nop
    bnez    v0, @@again
    nop
    sw      zero, N_VIEW(s2)
    sw      zero, N_CHOSE(s2)
    sw      zero, N_TAB(s2)         ; TAB_SERVERS
    jal     MakeServers
    nop
    b       @@return
    nop
@@again:
    li      s3, Servers
    lw      s4, N_COUNT(s2)
@@server:
    jal     ResetServer
    addiu   s4, s4, -1
    bgtz    s4, @@server
    addiu   s3, s3, SV_SIZE
@@return:
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

ClearNames:
    li      a0, Names
    li      a1, 0
    j       ClearBytes
    li      a2, NAMES_MOST*NAME_SIZE

; (s3 = server): to be asked from the start. Its host, place and address stay
ResetServer:
    sw      zero, SV_TIMER(s3)
    sw      zero, SV_MS(s3)
    li      v0, -1
    sw      v0, SV_SOCKET(s3)
    sw      zero, SV_STATE(s3)      ; with SV_NOW, SV_PEERS and SV_HUNTERS
    sb      zero, SV_OPEN(s3)
    sh      zero, SV_OP(s3)
    addiu   a0, s3, SV_HALLS
    li      a1, 0
    j       ClearBytes
    li      a2, WORLD_HALLS

CloseAll:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    li      s3, Servers
    lw      s4, N_COUNT(s2)
@@server:
    jal     CloseServer
    addiu   s4, s4, -1
    bgtz    s4, @@server
    addiu   s3, s3, SV_SIZE
    jal     CloseDns
    nop
    lw      v0, N_LOCAL(s2)
    li      v1, 1
    bne     v0, v1, @@return
    nop
    sw      zero, N_LOCAL(s2)
    li      s3, ScanSlots
    li      s4, SCANS
@@scan:
    lw      a0, 0(s3)
    bltz    a0, @@next
    li      v0, -1
    jal     NetClose
    sw      v0, 0(s3)
@@next:
    addiu   s4, s4, -1
    bgtz    s4, @@scan
    addiu   s3, s3, SCAN_SIZE
@@return:
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

CloseServer:
    lw      a0, SV_SOCKET(s3)
    bltz    a0, NothingOpen
    li      v0, -1
    j       NetClose
    sw      v0, SV_SOCKET(s3)
CloseDns:
    lw      a0, N_DNS(s2)
    bltz    a0, NothingOpen
    li      v0, -1
    j       NetClose
    sw      v0, N_DNS(s2)
NothingOpen:
    jr      ra
    nop

; The file with the world and the code used last, once
ReadKeep:
    li      v1, NetKeepRead
    lw      v0, 0(v1)
    bnez    v0, NothingOpen
    li      v0, 1
    sw      v0, 0(v1)
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    li      a0, NetKeepPath
    li      a1, 1
    jal     IoOpen
    li      a2, 0
    bltz    v0, @@return
    move    s3, v0
    move    a0, s3
    addiu   a1, sp, 0x08
    jal     IoRead
    li      a2, NET_KEEP_SIZE
    sw      v0, 0x04(sp)
    jal     IoClose
    move    a0, s3
    lw      v0, 0x04(sp)
    li      v1, NET_KEEP_SIZE
    bne     v0, v1, @@return
    lw      v0, 0x08(sp)
    li      t0, NetKeep
    lw      v1, 0(t0)
    bne     v0, v1, @@return
    lbu     v0, 0x0C(sp)
    sltiu   v1, v0, WORLDS
    beqz    v1, @@return
    addiu   t1, sp, 0x0D
    li      t2, CODE_SIZE
@@letter:
    lbu     a0, 0(t1)               ; letters and digits only, or the server refuses the name
    addiu   v1, a0, -0x30
    sltiu   v1, v1, 10
    bnez    v1, @@good
    addiu   v1, a0, -0x41
    sltiu   v1, v1, 26
    beqz    v1, @@return
@@good:
    addiu   t2, t2, -1
    bnez    t2, @@letter
    addiu   t1, t1, 1
    sb      v0, 4(t0)
    addiu   t1, sp, 0x0D
    li      t2, CODE_SIZE
@@copy:
    lbu     v0, 0(t1)
    sb      v0, 5(t0)
    addiu   t1, t1, 1
    addiu   t2, t2, -1
    bnez    t2, @@copy
    addiu   t0, t0, 1
@@return:
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

WriteKeep:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s3, 0x08(sp)
    li      a0, NetKeepPath
    li      a1, 0x602               ; write, create, empty first
    jal     IoOpen
    li      a2, 0x1FF
    bltz    v0, @@return
    move    s3, v0
    move    a0, s3
    li      a1, NetKeep
    jal     IoWrite
    li      a2, NET_KEEP_SIZE
    jal     IoClose
    move    a0, s3
@@return:
    lw      s3, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; What PPSSPP is set to. The settings of this game alone count before the general ones.
ReadSettings:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s3, 0x28(sp)
    sw      s4, 0x24(sp)
    sw      s5, 0x20(sp)
    sw      s6, 0x1C(sp)
    li      v0, 1
    sw      v0, N_WLAN(s2)
    sw      zero, N_BUILTIN(s2)
    li      a0, HostMine
    li      a1, HostSocom           ; PPSSPP's own choice, as long as nothing was changed
    jal     CopyBytes
    li      a2, HOST_SOCOM_SIZE
    li      s6, SettingsPaths
@@file:
    lw      a0, 0(s6)
    beqz    a0, @@return
    li      a1, 1
    jal     IoOpen
    li      a2, 0
    bltz    v0, @@next_file
    move    s3, v0
    li      s5, 0                   ; letters of the line
@@read:
    move    a0, s3
    li      a1, Packet
    jal     IoRead
    li      a2, PACKET_ROOM
    blez    v0, @@end
    nop
    li      s4, Packet
    addu    v0, v0, s4
    sw      v0, 0x10(sp)
@@letter:
    lbu     v0, 0(s4)
    li      v1, Line
    addu    v1, v1, s5
    sltiu   t0, v0, 0x20
    bnez    t0, @@line
    sltiu   t0, s5, LINE_MOST - 1
    beqz    t0, @@next              ; what is too long for us is cut
    nop
    sb      v0, 0(v1)
    b       @@next
    addiu   s5, s5, 1
@@line:
    beqz    s5, @@next
    sb      zero, 0(v1)
    jal     ReadLine
    li      s5, 0
@@next:
    addiu   s4, s4, 1
    lw      v0, 0x10(sp)
    bne     s4, v0, @@letter
    nop
    b       @@read
    nop
@@end:
    jal     IoClose
    move    a0, s3
@@next_file:
    b       @@file
    addiu   s6, s6, 4
@@return:
    lw      s6, 0x1C(sp)
    lw      s5, 0x20(sp)
    lw      s4, 0x24(sp)
    lw      s3, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; One line of the settings, in Line
ReadLine:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, Line
    li      a1, KeyServer
    jal     CompareBytes
    li      a2, KEY_SERVER_SIZE
    bnez    v0, @@wlan
    nop
    li      a0, HostMine
    li      a1, Line + KEY_SERVER_SIZE
    lbu     v0, 0(a1)
    beqz    v0, @@return
    li      t0, HOST_MOST - 1
@@copy:
    lbu     v0, 0(a1)
    addiu   a1, a1, 1
    sb      v0, 0(a0)
    beqz    v0, @@return
    addiu   a0, a0, 1
    addiu   t0, t0, -1
    bnez    t0, @@copy
    nop
    b       @@return
    sb      zero, 0(a0)
@@wlan:
    li      a0, Line
    li      a1, KeyWlan
    jal     CompareBytes
    li      a2, KEY_WLAN_SIZE
    bnez    v0, @@builtin
    nop
    li      v1, Line + KEY_WLAN_SIZE
    lbu     v0, 0(v1)
    xori    v0, v0, 0x54            ; "True"
    sltiu   v0, v0, 1
    b       @@return
    sw      v0, N_WLAN(s2)
@@builtin:
    li      a0, Line
    li      a1, KeyBuiltin
    jal     CompareBytes
    li      a2, KEY_BUILTIN_SIZE
    bnez    v0, @@return
    nop
    li      v1, Line + KEY_BUILTIN_SIZE
    lbu     v0, 0(v1)
    xori    v0, v0, 0x54
    sltiu   v0, v0, 1
    sw      v0, N_BUILTIN(s2)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The private world's names start with Z and the code
MakePrefixes:
    li      t0, Prefixes + WORLD_PRIVATE*PREFIX_SIZE + 1
    li      t1, NetCode
    li      t2, CODE_SIZE
@@letter:
    lbu     v0, 0(t1)
    sb      v0, 0(t0)
    addiu   t0, t0, 1
    addiu   t2, t2, -1
    bnez    t2, @@letter
    addiu   t1, t1, 1
    jr      ra
    nop

; The known servers, and behind them PPSSPP's if it is none of these
MakeServers:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    li      a0, HostOwn
    li      a1, HostMine
    jal     CopyBytes
    li      a2, HOST_MOST
    li      s3, Servers
    li      s4, KnownServers
    sw      zero, N_MINE(s2)
    sw      zero, N_COUNT(s2)
@@known:
    lw      a0, 0(s4)
    beqz    a0, @@own
    lw      a1, 4(s4)
    jal     NewServer
    lw      a2, 8(s4)
    lw      a0, 0(s4)
    li      a1, HostOwn
    jal     SameText
    nop
    bnezl   v0, @@next
    sw      s3, N_MINE(s2)
@@next:
    lw      v0, N_COUNT(s2)
    addiu   v0, v0, 1
    sw      v0, N_COUNT(s2)
    addiu   s3, s3, SV_SIZE
    b       @@known
    addiu   s4, s4, KNOWN_SIZE
@@own:
    lw      v0, N_MINE(s2)
    bnez    v0, @@return
    nop
    li      a0, HostOwn
    li      a1, PlaceYours
    jal     NewServer
    li      a2, 0
    sw      s3, N_MINE(s2)
    lw      v0, N_COUNT(s2)
    addiu   v0, v0, 1
    sw      v0, N_COUNT(s2)
@@return:
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The servers to show, in Order: PPSSPP's own, those in the Wi-Fi, the others. The cursor stays on its server
MakeOrder:
    li      t0, Order
    li      t1, 0                   ; group
    li      t9, 0                   ; how many
    sw      zero, N_PLACE(s2)
@@group:
    li      t2, Servers
    li      t3, 0
@@server:
    lbu     v0, SV_SEEN(t2)
    beqz    v0, @@next
    lw      v0, N_MINE(s2)
    beq     v0, t2, @@member
    li      v1, 0
    lbu     v0, SV_LOCAL(t2)
    bnez    v0, @@member
    li      v1, 1
    li      v1, 2
@@member:
    bne     v1, t1, @@next
    nop
    sb      t3, 0(t0)
    lw      v0, N_CHOSE(s2)
    beqz    v0, @@added
    lw      v0, N_SERVER(s2)
    beql    v0, t3, @@added
    sw      t9, N_PLACE(s2)
@@added:
    addiu   t0, t0, 1
    addiu   t9, t9, 1
@@next:
    addiu   t3, t3, 1
    lw      v0, N_COUNT(s2)
    bne     t3, v0, @@server
    addiu   t2, t2, SV_SIZE
    addiu   t1, t1, 1
    sltiu   v0, t1, 3
    bnez    v0, @@group
    nop
    sw      t9, N_SHOWN(s2)
TakePlace:                          ; the server at the cursor's place
    lw      v0, N_PLACE(s2)
    li      v1, Order
    addu    v0, v0, v1
    lbu     v0, 0(v0)
    jr      ra
    sw      v0, N_SERVER(s2)

; (s3 = room, a0 = host, a1 = place, a2 = address it had)
NewServer:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, SV_HOST(s3)
    sw      a1, SV_PLACE(s3)
    sw      a2, SV_KNOWN(s3)
    sb      zero, SV_LOCAL(s3)
    sb      zero, SV_SEEN(s3)
    jal     NetAddress              ; if the host is written as an address
    nop
    li      v1, -1
    beql    v0, v1, @@name
    li      v0, 0
@@name:
    sw      v0, SV_IP(s3)
    bnez    v0, @@reset
    lw      a0, SV_HOST(s3)
    li      a1, HostSelf
    jal     SameText
    nop
    beqz    v0, @@reset
    nop
    li      v0, 0x0100007F          ; 127.0.0.1
    sw      v0, SV_IP(s3)
@@reset:
    jal     ResetServer
    nop
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0, a1): v0 = 1 if the texts are the same
SameText:
    lbu     v0, 0(a0)
    lbu     v1, 0(a1)
    bne     v0, v1, @@return
    li      t0, 0
    addiu   a0, a0, 1
    bnez    v0, SameText
    addiu   a1, a1, 1
    li      t0, 1
@@return:
    jr      ra
    move    v0, t0

; (a0 = 1 stream or 2 datagrams): v0 = a socket that never waits, or below 0
OpenSocket:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    move    a1, a0
    li      a0, 2
    jal     NetSocket
    li      a2, 0
    bltz    v0, @@return
    move    s3, v0
    li      v0, 1
    sw      v0, 0x10(sp)
    move    a0, s3
    ori     a1, zero, 0xFFFF
    li      a2, 0x1009              ; do not wait
    addiu   a3, sp, 0x10
    jal     NetSetOption
    li      t0, 4
    move    v0, s3
@@return:
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = socket, a1 = address, a2 = SERVER_PORT or DNS_PORT): v0 = 1 connected, 0 not yet, -1 refused
ConnectTo:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a0, 0x18(sp)
    sw      a2, 0x08(sp)
    sw      a1, 0x0C(sp)
    sw      zero, 0x10(sp)
    sw      zero, 0x14(sp)
    addiu   a1, sp, 0x08
    jal     NetConnect
    li      a2, 16
    bgez    v0, @@return
    li      v0, 1
    jal     NetError
    nop
    andi    v1, v0, 0xFFFF
    li      v0, 127                 ; "is connected", which PPSSPP on Windows also says while it still tries:
    bne     v0, v1, @@not_yet       ; it is true once something can be sent, even if that is nothing
    lw      a0, 0x18(sp)
    addiu   a1, sp, 0x08
    li      a2, 0
    jal     NetSend
    li      a3, 0
    nor     v0, v0, zero
    b       @@return
    srl     v0, v0, 31              ; 1 if it was not below 0
@@not_yet:
    addiu   v1, v1, -111            ; refused, no way there, host down...
    sltiu   v1, v1, 8
    subu    v0, zero, v1
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Once a frame
NetStep:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    jal     StepDns
    nop
    li      s3, Servers
    lw      s4, N_COUNT(s2)
@@server:
    jal     StepServer
    addiu   s4, s4, -1
    bgtz    s4, @@server
    addiu   s3, s3, SV_SIZE
    lw      v0, N_LOCAL(s2)         ; the Wi-Fi is searched by itself, once the own address is known
    bnez    v0, @@local
    lw      v0, N_MYIP(s2)
    beqz    v0, @@local
    nop
    jal     StartLocal
    nop
@@local:
    jal     StepLocal
    nop
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The addresses of the servers. PPSSPP's own function for it stops the game until there is an answer, so the
; question goes to a public name server directly, with the number of the server as its sign.
DNS_FRAMES      equ 40
DNS_TRIES       equ 4
StepDns:
    addiu   sp, sp, -0x30
    sw      ra, 0x2C(sp)
    sw      s3, 0x28(sp)
    sw      s4, 0x24(sp)
    lw      v0, N_DNS_TIMER(s2)
    bnez    v0, @@receive
    addiu   v0, v0, -1

    ; The next name server
    jal     CloseDns
    nop
    li      v0, DNS_FRAMES
    sw      v0, N_DNS_TIMER(s2)
    lw      v0, N_DNS_TRY(s2)
    sltiu   v1, v0, DNS_TRIES
    beqz    v1, @@give_up
    addiu   v1, v0, 1
    sw      v1, N_DNS_TRY(s2)
    andi    v0, v0, 1
    sll     v0, v0, 2
    li      v1, NameServers
    addu    v1, v1, v0
    lw      s4, 0(v1)
    jal     OpenSocket
    li      a0, 2
    bltz    v0, @@return
    sw      v0, N_DNS(s2)
    move    a0, v0
    move    a1, s4
    li      a2, DNS_PORT
    jal     ConnectTo
    nop
    blez    v0, @@return
    li      v0, 16
    sw      v0, 0x10(sp)
    lw      a0, N_DNS(s2)
    addiu   a1, sp, 0x14
    jal     NetOwnName
    addiu   a2, sp, 0x10
    bltz    v0, @@ask
    lw      v0, 0x18(sp)
    sw      v0, N_MYIP(s2)
@@ask:
    li      s3, Servers
    li      s4, 0
@@question:
    lw      v0, SV_IP(s3)
    bnez    v0, @@next
    nop
    jal     AskName
    move    a0, s4
@@next:
    addiu   s4, s4, 1
    lw      v0, N_COUNT(s2)
    bne     s4, v0, @@question
    addiu   s3, s3, SV_SIZE
    b       @@return
    nop

@@receive:
    sw      v0, N_DNS_TIMER(s2)
    lw      a0, N_DNS(s2)
    bltz    a0, @@return
    li      s4, 12                  ; answers in a frame, at most
@@answer:
    lw      a0, N_DNS(s2)
    li      a1, Packet
    li      a2, PACKET_ROOM
    jal     NetRecv
    li      a3, 0
    slti    v1, v0, 30
    bnez    v1, @@return
    nop
    jal     ReadAnswer
    move    a0, v0
    addiu   s4, s4, -1
    bgtz    s4, @@answer
    nop
    b       @@return
    nop

@@give_up:                          ; the addresses they had are better than none
    li      s3, Servers
    lw      s4, N_COUNT(s2)
@@known:
    lbu     v0, SV_STATE(s3)
    bnez    v0, @@next_known
    lw      v0, SV_IP(s3)
    bnez    v0, @@next_known
    lw      v0, SV_KNOWN(s3)
    bnez    v0, @@next_known
    sw      v0, SV_IP(s3)
    li      v0, ST_FAILED
    sb      v0, SV_STATE(s3)
@@next_known:
    addiu   s4, s4, -1
    bgtz    s4, @@known
    addiu   s3, s3, SV_SIZE
@@return:
    lw      s4, 0x24(sp)
    lw      s3, 0x28(sp)
    lw      ra, 0x2C(sp)
    jr      ra
    addiu   sp, sp, 0x30

; (s3 = server, a0 = its number)
AskName:
    li      t0, Packet
    sb      zero, 0(t0)
    sb      a0, 1(t0)
    li      v0, 1
    sb      v0, 2(t0)               ; ask others too
    sb      zero, 3(t0)
    sb      zero, 4(t0)
    sb      v0, 5(t0)               ; one question
    sh      zero, 6(t0)
    sh      zero, 8(t0)
    sh      zero, 10(t0)
    addiu   t1, t0, 12              ; the length of a part of the name, then its letters
    addiu   t2, t0, 13
    lw      t3, SV_HOST(s3)
@@letter:
    lbu     v0, 0(t3)
    addiu   t3, t3, 1
    li      v1, 0x2E
    beqz    v0, @@part
    nop
    beq     v0, v1, @@part
    nop
    sb      v0, 0(t2)
    b       @@letter
    addiu   t2, t2, 1
@@part:
    subu    v1, t2, t1
    addiu   v1, v1, -1
    sb      v1, 0(t1)
    move    t1, t2
    bnez    v0, @@letter
    addiu   t2, t2, 1
    sb      zero, 0(t1)
    sb      zero, 1(t1)
    li      v0, 1
    sb      v0, 2(t1)               ; an address
    sb      zero, 3(t1)
    sb      v0, 4(t1)
    addiu   a2, t1, 5
    subu    a2, a2, t0
    lw      a0, N_DNS(s2)
    move    a1, t0
    j       NetSend
    li      a3, 0

; (a0 = size of the answer in Packet)
ReadAnswer:
    li      t0, Packet
    addu    t9, t0, a0              ; its end
    lbu     v0, 1(t0)
    lw      v1, N_COUNT(s2)
    sltu    v1, v0, v1
    beqz    v1, @@return
    li      v1, SV_SIZE
    mult    v0, v1
    mflo    v0
    li      t8, Servers
    addu    t8, t8, v0
    lw      v0, SV_IP(t8)
    bnez    v0, @@return
    lbu     t3, 7(t0)               ; answers
    addiu   t1, t0, 12
@@question:
    sltu    v0, t1, t9
    beqz    v0, @@return
    lbu     v0, 0(t1)
    addiu   t1, t1, 1
    bnez    v0, @@question
    addu    t1, t1, v0
    addiu   t1, t1, 4
@@answer:
    beqz    t3, @@return
    addiu   t3, t3, -1
@@name:
    sltu    v0, t1, t9
    beqz    v0, @@return
    lbu     v0, 0(t1)
    sltiu   v1, v0, 0xC0
    beqz    v1, @@pointer           ; the rest of the name is somewhere before
    addiu   t1, t1, 1
    bnez    v0, @@name
    addu    t1, t1, v0
    b       @@record
    nop
@@pointer:
    addiu   t1, t1, 1
@@record:
    addiu   v0, t1, 14
    sltu    v0, t9, v0
    bnez    v0, @@return
    lbu     v0, 1(t1)
    lbu     v1, 9(t1)
    lbu     t4, 8(t1)
    sll     t4, t4, 8
    or      v1, v1, t4
    addiu   v0, v0, -1
    addiu   t4, v1, -4
    or      v0, v0, t4
    beqz    v0, @@address
    addiu   t1, t1, 10
    b       @@answer
    addu    t1, t1, v1
@@address:
    lwr     v0, 0(t1)
    lwl     v0, 3(t1)
    sw      v0, SV_IP(t8)
@@return:
    jr      ra
    nop

; (s3 = server)
StepServer:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s4, 0x18(sp)
    sw      s5, 0x14(sp)
    lbu     v0, SV_STATE(s3)
    li      v1, ST_CONNECT
    beq     v0, v1, @@connect
    sltiu   v1, v0, ST_DONE
    beqz    v1, @@return
    nop
    bnez    v0, @@receive
    nop

    lw      v0, SV_IP(s3)
    beqz    v0, @@return
    nop
    jal     OpenSocket
    li      a0, 1
    bltz    v0, @@failed
    sw      v0, SV_SOCKET(s3)
    li      v0, ST_CONNECT
    sb      v0, SV_STATE(s3)

@@connect:
    jal     TakesTooLong
    li      a0, 120
    bnez    v0, @@failed
    lw      a0, SV_SOCKET(s3)
    lw      a1, SV_IP(s3)
    li      a2, SERVER_PORT
    jal     ConnectTo
    nop
    beqz    v0, @@return
    nop
    bltz    v0, @@failed
    nop
    jal     SendLogin
    nop
    beqz    v0, @@failed
    li      v0, ST_LIST
    sb      v0, SV_STATE(s3)
    b       @@return
    sw      zero, SV_TIMER(s3)

@@receive:
    lw      a0, SV_SOCKET(s3)
    li      a1, Packet
    li      a2, PACKET_ROOM
    jal     NetRecv
    li      a3, 0
    beqz    v0, @@failed            ; it closed the connection
    nop
    bltz    v0, @@nothing
    nop
    li      s4, Packet
    addu    s5, s4, v0
@@byte:
    jal     TakeByte
    lbu     a0, 0(s4)
    lbu     v0, SV_STATE(s3)
    sltiu   v0, v0, ST_DONE
    beqz    v0, @@return
    addiu   s4, s4, 1
    bne     s4, s5, @@byte
    nop
    b       @@return
    nop
@@nothing:
    jal     TakesTooLong
    li      a0, 150
    beqz    v0, @@return
    nop
@@failed:
    jal     CloseServer
    nop
    lbu     v1, SV_STATE(s3)
    li      v0, ST_COUNT
    beql    v0, v1, @@ended         ; it did answer: only some halls stay unknown
    li      v0, ST_DONE
    sb      zero, SV_SEEN(s3)
    li      v0, ST_FAILED
@@ended:
    sb      v0, SV_STATE(s3)
@@return:
    lw      s5, 0x14(sp)
    lw      s4, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a0 = frames): v0 = 1 once so many have gone by without progress
TakesTooLong:
    lw      v0, SV_TIMER(s3)
    addiu   v0, v0, 1
    sw      v0, SV_TIMER(s3)
    jr      ra
    slt     v0, a0, v0

; Logs in, and asks for the open groups: v0 = 0 if that failed. The name tells the screens of others that
; this is no hunter. The address has to be different on every device, so it comes from the clock.
LOGIN_SIZE      equ (1 + 6 + 128 + 9 + 1)
SendLogin:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, Packet
    li      a1, 0
    jal     ClearBytes
    li      a2, LOGIN_SIZE + 3
    jal     MicroTime
    nop
    sw      v0, SV_START(s3)
    li      v1, Servers             ; the servers are asked at the same time
    subu    v1, s3, v1
    li      t0, Packet
    li      t1, 1
    sb      t1, 0(t0)
    li      t1, 2
    sb      t1, 1(t0)
    srl     v1, v1, 2
    sb      v1, 2(t0)
    sb      v0, 3(t0)
    srl     v0, v0, 8
    sb      v0, 4(t0)
    srl     v0, v0, 8
    sb      v0, 5(t0)
    lw      v1, N_MYIP(s2)
    srl     v1, v1, 24
    sb      v1, 6(t0)
    li      a0, Packet + 7
    li      a1, CheckerName
    jal     CopyBytes
    li      a2, CHECKER_SIZE
    li      a0, Packet + 7 + 128
    li      a1, GameCode
    jal     CopyBytes
    li      a2, 9
    li      v0, Packet
    li      v1, 4
    sb      v1, LOGIN_SIZE - 1(v0)
    lw      a0, SV_SOCKET(s3)
    li      a1, Packet
    li      a2, LOGIN_SIZE
    jal     NetSend
    li      a3, 0
    xori    v0, v0, LOGIN_SIZE
    lw      ra, 0x0C(sp)
    sltiu   v0, v0, 1
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = byte, s3 = server): one of the server's messages, byte by byte, as they come in any pieces
TakeByte:
    lbu     t0, SV_AT(s3)
    li      v0, MessageSizes
    bnez    t0, @@inside
    nop
    sb      a0, SV_OP(s3)
@@inside:
    sltiu   v1, t0, 16
    beqz    v1, @@kept
    addu    v1, s3, t0
    sb      a0, SV_KEEP(v1)
@@kept:
    addiu   t0, t0, 1
    lbu     t1, SV_OP(s3)
    sltiu   v1, t1, 8
    beqz    v1, @@strange
    addu    v0, v0, t1
    lbu     v0, 0(v0)
    beq     t0, v0, @@complete
    sb      t0, SV_AT(s3)
    jr      ra
    nop
@@strange:                          ; no ad hoc server
    sb      zero, SV_SEEN(s3)
    li      v0, ST_FAILED
    sb      v0, SV_STATE(s3)
    j       CloseServer
    nop
@@complete:
    sb      zero, SV_AT(s3)
    sw      zero, SV_TIMER(s3)
    li      v0, 4
    beq     t1, v0, OpenGroup
    li      v0, 5
    beq     t1, v0, ListEnds
    li      v0, 2
    beq     t1, v0, SomebodyThere
    li      v0, 6
    beq     t1, v0, HallCounted
    nop
    jr      ra
    nop

; An open group: one of our halls?
OpenGroup:
    li      t0, Prefixes
    li      t1, 0                   ; the world's first hall
@@world:
    li      t2, 0
@@letter:
    addu    v0, t0, t2
    lbu     v0, 0(v0)
    addu    v1, s3, t2
    lbu     v1, SV_KEEP + 1(v1)
    bne     v0, v1, @@next
    addiu   t2, t2, 1
    sltiu   v0, t2, PREFIX_SIZE
    bnez    v0, @@letter
    nop
    lbu     v0, SV_KEEP + 7(s3)
    li      v1, 0x30
    bne     v0, v1, @@return
    lbu     v0, SV_KEEP + 8(s3)
    addiu   v0, v0, -0x30
    sltiu   v1, v0, 10
    beqz    v1, @@return
    addu    v0, v0, t1
    addu    v0, v0, s3
    li      v1, ASK
    sb      v1, SV_HALLS(v0)
@@return:
    jr      ra
    nop
@@next:
    addiu   t1, t1, 10
    sltiu   v0, t1, WORLD_HALLS
    bnez    v0, @@world
    addiu   t0, t0, PREFIX_SIZE
    jr      ra
    nop

ListEnds:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lbu     v0, SV_STATE(s3)
    li      v1, ST_LIST
    bne     v0, v1, @@return
    nop
    jal     MicroTime
    nop
    lw      v1, SV_START(s3)
    sw      v0, SV_START(s3)
    subu    v0, v0, v1
    li      v1, 1000
    divu    v0, v1
    mflo    v0
    lw      v1, SV_MS(s3)
    bnez    v1, @@second
    sltu    t0, v0, v1
    ; The first answer comes with the login, while the screen itself is still being opened, which can take
    ; far longer than the way to the server. So it asks for the list once more, and the shorter time counts.
    addiu   v0, v0, 1               ; never 0
    sw      v0, SV_MS(s3)
    li      v0, 4
    sb      v0, 0x08(sp)
    lw      a0, SV_SOCKET(s3)
    addiu   a1, sp, 0x08
    li      a2, 1
    jal     NetSend
    li      a3, 0
    b       @@return
    nop
@@second:
    beqz    t0, @@timed
    nop
    sw      v0, SV_MS(s3)
@@timed:
    li      v0, ST_COUNT
    sb      v0, SV_STATE(s3)
    sb      v0, SV_SEEN(s3)
    jal     NextHall
    li      a0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = hall): enters the first one from there on that has to be counted, or ends
NextHall:
@@find:
    sltiu   v0, a0, WORLD_HALLS
    beqz    v0, @@done
    addu    v0, s3, a0
    lbu     v0, SV_HALLS(v0)
    li      v1, ASK
    bnel    v0, v1, @@find
    addiu   a0, a0, 1
    sb      a0, SV_NOW(s3)
    sb      zero, SV_PEERS(s3)
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      v0, 10
    divu    a0, v0
    mfhi    t1                      ; hall
    mflo    t2                      ; world
    li      v0, 2
    sb      v0, 0x08(sp)
    sll     v0, t2, 1
    addu    v0, v0, t2
    sll     v0, v0, 1               ; 6 letters each
    li      t0, Prefixes
    addu    t0, t0, v0
    addiu   t3, sp, 0x09
    li      t4, PREFIX_SIZE
@@letter:
    lbu     v0, 0(t0)
    sb      v0, 0(t3)
    addiu   t0, t0, 1
    addiu   t4, t4, -1
    bnez    t4, @@letter
    addiu   t3, t3, 1
    li      v0, 0x30
    sb      v0, 0(t3)
    addu    v0, v0, t1
    sb      v0, 1(t3)
    lw      a0, SV_SOCKET(s3)
    addiu   a1, sp, 0x08
    li      a2, 9
    jal     NetSend
    li      a3, 0
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
@@done:
    li      v0, ST_DONE
    sb      v0, SV_STATE(s3)
    j       CloseServer
    nop

; Somebody is in the hall that was entered, or has entered it now
SomebodyThere:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lbu     v0, SV_STATE(s3)
    li      v1, ST_COUNT
    bne     v0, v1, @@return
    addiu   a0, s3, SV_KEEP + 1
    li      a1, CheckerName         ; another one who only looks
    jal     CompareBytes
    li      a2, CHECKER_SIZE
    beqz    v0, @@return
    lbu     v0, SV_PEERS(s3)
    addiu   v0, v0, 1
    sb      v0, SV_PEERS(s3)
    lw      v0, N_VIEW(s2)
    bne     v0, s3, @@return
    nop
    li      t0, Names
    li      t1, NAMES_MOST
@@find:
    lbu     v0, 1(t0)
    beqz    v0, @@room
    addiu   t1, t1, -1
    bnez    t1, @@find
    addiu   t0, t0, NAME_SIZE
    b       @@return
    nop
@@room:
    lbu     v0, SV_NOW(s3)
    sb      v0, 0(t0)
    li      v0, 0x3F
    sb      v0, 1(t0)               ; "?" for somebody without a name
    li      t1, 0
@@letter:
    addu    v0, s3, t1
    lbu     v1, SV_KEEP + 1(v0)
    beqz    v1, @@return
    addiu   v0, v1, -0x20
    sltiu   v0, v0, 0x5F
    beqzl   v0, @@plain
    li      v1, 0x3F                ; what the font may not have
@@plain:
    addu    v0, t0, t1
    sb      v1, 1(v0)
    addiu   t1, t1, 1
    sltiu   v0, t1, NAME_SIZE - 2
    bnez    v0, @@letter
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The group's own address comes after everybody in it
HallCounted:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lbu     v0, SV_STATE(s3)
    li      v1, ST_COUNT
    bne     v0, v1, @@return
    lbu     t0, SV_NOW(s3)
    lbu     t1, SV_PEERS(s3)
    addu    v0, s3, t0
    sb      t1, SV_HALLS(v0)
    beqz    t1, @@leave
    lbu     v0, SV_HUNTERS(s3)
    addu    v0, v0, t1
    sb      v0, SV_HUNTERS(s3)
    lbu     v0, SV_OPEN(s3)
    addiu   v0, v0, 1
    sb      v0, SV_OPEN(s3)
@@leave:
    li      v0, 3
    sb      v0, 0x08(sp)
    lw      a0, SV_SOCKET(s3)
    addiu   a1, sp, 0x08
    li      a2, 1
    jal     NetSend
    li      a3, 0
    lbu     a0, SV_NOW(s3)
    jal     NextHall
    addiu   a0, a0, 1
    jal     ChooseHall
    nop
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The cursor goes to the hall with the most hunters that still lets somebody in, until the player moves it
ChooseHall:
    lw      v0, N_MOVED(s2)
    lw      t0, N_VIEW(s2)
    bnez    v0, @@return
    nop
    beqz    t0, @@return
    nop
    li      v1, NetWorld
    lbu     v1, 0(v1)
    sll     v0, v1, 3
    sll     v1, v1, 1
    addu    v0, v0, v1
    addu    t0, t0, v0
    li      t1, 0
    li      t2, 0
    li      t3, 0                   ; the most
@@hall:
    lbu     v0, SV_HALLS(t0)
    sltiu   v1, v0, FULL
    beqz    v1, @@next
    sltu    v1, t3, v0
    beqz    v1, @@next
    nop
    move    t3, v0
    move    t2, t1
@@next:
    addiu   t1, t1, 1
    sltiu   v0, t1, 10
    bnez    v0, @@hall
    addiu   t0, t0, 1
    sw      t2, N_ROW(s2)
@@return:
    jr      ra
    nop

; Looks for a server on the devices in the same Wi-Fi: all of its 254 addresses, some at a time. Only at
; home: 192.168.x.x, and 172.20.10.x, an iPhone's hotspot. A mobile network is not ours to search.
StartLocal:
    lw      v0, N_LOCAL(s2)
    li      v1, 1
    beq     v0, v1, @@return
    lw      v0, N_MYIP(s2)
    andi    v1, v0, 0xFFFF
    li      t0, 0xA8C0
    beq     v1, t0, @@home
    nop
    li      t0, 0x0A14AC
    li      t1, 0xFFFFFF
    and     v1, v0, t1
    beq     v1, t0, @@home
    li      v0, 3
    jr      ra
    sw      v0, N_LOCAL(s2)
@@home:
    li      v0, 1
    sw      v0, N_LOCAL(s2)
    sw      v0, N_NEXT(s2)
    li      t0, ScanSlots
    li      t1, SCANS
    li      v0, -1
@@scan:
    sw      v0, 0(t0)
    addiu   t1, t1, -1
    bnez    t1, @@scan
    addiu   t0, t0, SCAN_SIZE
@@return:
    jr      ra
    nop

StepLocal:
    lw      v0, N_LOCAL(s2)
    li      v1, 1
    bne     v0, v1, @@quick
    nop
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      s4, 0x14(sp)
    sw      s5, 0x10(sp)
    li      s3, ScanSlots
    li      s4, SCANS
    li      s5, 0                   ; still busy
@@scan:
    lw      v0, 0(s3)
    bgez    v0, @@check
    lw      v0, N_NEXT(s2)
    sltiu   v1, v0, 255
    beqz    v1, @@next
    addiu   v1, v0, 1
    sw      v1, N_NEXT(s2)
    sb      v0, 4(s3)
    sb      zero, 5(s3)
    li      s5, 1
    jal     OpenSocket
    li      a0, 1
    sw      v0, 0(s3)
    bltz    v0, @@next
    nop
@@check:
    li      s5, 1
    lw      a0, 0(s3)
    jal     ScanAddress
    lbu     a1, 4(s3)
    move    a1, v0
    li      a2, SERVER_PORT
    jal     ConnectTo
    nop
    bgtz    v0, @@found
    nop
    bltz    v0, @@close
    lbu     v0, 5(s3)
    addiu   v0, v0, 1
    sb      v0, 5(s3)
    sltiu   v0, v0, SCAN_FRAMES
    bnez    v0, @@next
    nop
    b       @@close
    nop
@@found:
    jal     ScanAddress
    lbu     a1, 4(s3)
    jal     AddLocal
    move    a0, v0
@@close:
    lw      a0, 0(s3)
    li      v0, -1
    jal     NetClose
    sw      v0, 0(s3)
@@next:
    addiu   s4, s4, -1
    bgtz    s4, @@scan
    addiu   s3, s3, SCAN_SIZE
    bnez    s5, @@return
    li      v0, 2
    sw      v0, N_LOCAL(s2)
@@return:
    lw      s5, 0x10(sp)
    lw      s4, 0x14(sp)
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20
@@quick:
    jr      ra
    nop

; (a1 = last number): v0 = that address in our network. a0 stays
ScanAddress:
    lw      v0, N_MYIP(s2)
    sll     v0, v0, 8
    srl     v0, v0, 8
    sll     v1, a1, 24
    jr      ra
    or      v0, v0, v1

; (a0 = address): a server was found there
AddLocal:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    sw      a0, 0x14(sp)
    li      s3, Servers
    lw      t0, N_COUNT(s2)
    move    t1, t0
    li      v1, 1
@@known:
    lw      v0, SV_IP(s3)
    beql    v0, a0, @@return
    sb      v1, SV_LOCAL(s3)
    addiu   t1, t1, -1
    bnez    t1, @@known
    addiu   s3, s3, SV_SIZE
    lw      v0, N_MYIP(s2)
    bne     v0, a0, @@new
    lw      t2, N_MINE(s2)
    lw      v0, SV_IP(t2)
    li      t3, 0x0100007F
    beql    v0, t3, @@return
    sb      v1, SV_LOCAL(t2)
@@new:
    sltiu   v0, t0, SERVERS_MOST
    beqz    v0, @@return
    addiu   v0, t0, 1
    sw      v0, N_COUNT(s2)
    sll     v0, t0, 4               ; the address as a text
    li      a0, LocalHosts
    addu    a0, a0, v0
    sw      a0, 0x10(sp)
    lbu     a2, 0x14(sp)
    lbu     a3, 0x15(sp)
    lbu     t0, 0x16(sp)
    lbu     t1, 0x17(sp)
    li      a1, FormatAddress
    jal     Sprintf
    nop
    lw      a0, 0x10(sp)
    li      a1, PlaceLocal
    lw      v0, 0x14(sp)
    lw      v1, N_MYIP(s2)
    bne     v0, v1, @@place
    nop
    li      a1, PlaceSelf
@@place:
    jal     NewServer
    li      a2, 0
    li      v0, 1
    sb      v0, SV_LOCAL(s3)
@@return:
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; Once a frame: v0 = NET_STAY, NET_GO or NET_BACK
NetFrame:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s2, 0x08(sp)
    li      s2, Net
    jal     NetStep
    nop
    jal     MakeOrder
    nop
    lui     v0, hi(SAVE_PTR)
    jal     GetButtons
    lw      a0, lo(SAVE_PTR)(v0)
    jal     NetInput
    move    a0, v0
    bnez    v0, @@closed
    sw      v0, 0x04(sp)
    lui     v0, hi(HUD_PTR)
    jal     DrawOnline
    lw      a0, lo(HUD_PTR)(v0)
    b       @@return
    nop
@@closed:
    jal     CloseAll
    nop
    jal     WriteKeep
    nop
@@return:
    lw      v0, 0x04(sp)
    lw      s2, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = buttons): v0 as NetFrame
NetInput:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      s3, 0x08(sp)
    sw      s4, 0x04(sp)
    move    s3, a0

    ; Without PPSSPP's networking nothing works, so the help says how to switch it on, once
    lw      v0, N_HELPED(s2)
    bnez    v0, @@helped
    lw      v0, N_WLAN(s2)
    bnez    v0, @@helped
    li      v0, 1
    sw      v0, N_HELPED(s2)
    li      v0, TAB_HELP
    sw      v0, N_TAB(s2)
    sw      zero, N_PAGE(s2)
@@helped:
    lw      v0, N_CODE(s2)
    bnez    v0, @@code
    lw      v0, N_ASKING(s2)
    bnez    v0, @@asking
    andi    v0, s3, BUTTON_CIRCLE
    bnez    v0, @@back
    andi    v0, s3, BUTTON_R
    bnez    v0, @@tab
    li      v1, 1
    andi    v0, s3, BUTTON_L
    bnez    v0, @@tab
    li      v1, NET_TABS - 1
    andi    v0, s3, BUTTON_TRIANGLE
    bnez    v0, @@refresh
    lw      v0, N_TAB(s2)
    beqz    v0, @@servers           ; TAB_SERVERS
    li      v1, TAB_HELP
    beq     v0, v1, @@pages
    andi    v0, s3, BUTTON_X
    bnez    v0, @@join
    andi    v0, s3, BUTTON_SQUARE
    bnez    v0, @@change_code
    andi    v0, s3, BUTTON_SIDES
    bnez    v0, @@world
    addiu   a0, s2, N_ROW
    jal     MoveCursor
    li      a1, 10
    beqz    v0, @@stay
    li      v0, 1
    b       @@stay
    sw      v0, N_MOVED(s2)

; Waiting for another server in PPSSPP's settings. PPSSPP writes them when its menu is closed
@@asking:
    andi    v0, s3, BUTTON_CIRCLE
    bnez    v0, @@asked
    lw      v0, N_ASKING(s2)
    addiu   v0, v0, 1
    sw      v0, N_ASKING(s2)
    andi    v1, s3, BUTTON_TRIANGLE | BUTTON_X
    bnez    v1, @@look
    sltiu   v1, v0, ASK_FRAMES
    bnez    v1, @@stay
    nop
@@look:
    li      v0, 1
    sw      v0, N_ASKING(s2)
    jal     ReadSettings
    nop
    lw      v0, N_VIEW(s2)
    lw      a0, SV_HOST(v0)
    li      a1, HostMine
    jal     SameText
    nop
    bnez    v0, @@go
    nop
    b       @@stay
    nop
@@asked:
    jal     Refresh
    nop
    jal     MenuSound
    li      a2, SOUND_BACK
    b       @@stay
    nop

@@back:
    jal     MenuSound
    li      a2, SOUND_BACK
    lw      v0, N_TAB(s2)
    beqz    v0, @@return
    li      v0, NET_BACK
    b       @@stay                  ; a step back
    sw      zero, N_TAB(s2)
@@tab:
    lw      v0, N_TAB(s2)
@@another_tab:
    addu    v0, v0, v1
    li      t0, NET_TABS
    divu    v0, t0
    mfhi    v0
    li      t0, TAB_HALLS           ; only after a server was chosen
    bne     v0, t0, @@set_tab
    lw      t0, N_VIEW(s2)
    beqz    t0, @@another_tab
    nop
@@set_tab:
    b       @@tab_sound
    sw      v0, N_TAB(s2)
@@refresh:
    jal     Refresh
    sw      zero, N_MOVED(s2)
    b       @@ok
    nop
@@servers:
    andi    v0, s3, BUTTON_SQUARE
    bnez    v0, @@local
    lw      a1, N_SHOWN(s2)
    andi    v0, s3, BUTTON_X
    bnez    v0, @@choose
    nop
    beqz    a1, @@stay
    addiu   a0, s2, N_PLACE
    jal     MoveCursor
    nop
    beqz    v0, @@stay
    li      v0, 1
    sw      v0, N_CHOSE(s2)
    jal     TakePlace
    nop
    b       @@stay
    nop
@@choose:                           ; its halls, counted again to have the names
    beqz    a1, @@refuse
    lw      v0, N_SERVER(s2)
    li      v1, SV_SIZE
    mult    v0, v1
    mflo    v0
    li      v1, Servers
    addu    s4, v0, v1
    li      v0, 1
    sw      v0, N_CHOSE(s2)
    li      v0, TAB_HALLS
    sw      v0, N_TAB(s2)
    lw      v0, N_VIEW(s2)
    beq     v0, s4, @@ok            ; still there from before
    nop
    sw      s4, N_VIEW(s2)
    sw      zero, N_ROW(s2)
    sw      zero, N_MOVED(s2)
    jal     ClearNames
    nop
    move    v0, s3
    move    s3, s4
    move    s4, v0
    jal     CloseServer
    nop
    jal     ResetServer
    nop
    b       @@ok
    move    s3, s4
@@local:
    jal     StartLocal
    nop
    lw      v0, N_LOCAL(s2)
    li      v1, 3
    beq     v0, v1, @@refuse
    nop
    b       @@ok
    nop
@@pages:
    addiu   a0, s2, N_PAGE
    jal     MoveCursor
    li      a1, HELP_PAGES
    b       @@stay
    nop

@@world:
    li      t0, NetWorld
    lbu     v0, 0(t0)
    andi    v1, s3, BUTTON_LEFT
    beqz    v1, @@forward
    addiu   v0, v0, 1
    addiu   v0, v0, WORLDS - 2
@@forward:
    li      v1, WORLDS
    divu    v0, v1
    mfhi    v0
    sb      v0, 0(t0)
    sw      zero, N_ROW(s2)
    jal     ChooseHall
    sw      zero, N_MOVED(s2)
@@tab_sound:
    jal     MenuSound
    li      a2, SOUND_TAB
    b       @@stay
    nop

@@join:
    lw      v1, N_VIEW(s2)          ; the server has to have answered; it need not be done counting
    lbu     v0, SV_STATE(v1)
    addiu   v0, v0, -ST_COUNT
    sltiu   v0, v0, 2
    beqz    v0, @@refuse
    nop
    li      v0, NetWorld
    lbu     v0, 0(v0)
    sll     t0, v0, 1
    sll     v0, v0, 3
    addu    t0, t0, v0              ; 10 halls
    lw      t1, N_ROW(s2)
    addu    t0, t0, t1
    addu    t0, t0, v1
    lbu     v0, SV_HALLS(t0)
    addiu   v0, v0, -FULL
    sltiu   v0, v0, ASK - FULL
    bnez    v0, @@refuse
    nop
    jal     ReadSettings            ; it may have changed since the last refresh
    nop
    lw      v0, N_WLAN(s2)
    beqz    v0, @@no_wlan
    lw      v0, N_VIEW(s2)
    lw      a0, SV_HOST(v0)
    li      a1, HostMine
    jal     SameText
    nop
    bnez    v0, @@go
    li      v0, 1
    b       @@ok                    ; PPSSPP is set to another server
    sw      v0, N_ASKING(s2)
@@no_wlan:
    li      v0, TAB_HELP
    sw      v0, N_TAB(s2)
    b       @@refuse
    sw      zero, N_PAGE(s2)
@@go:
    li      v0, NetWorld
    lbu     v0, 0(v0)
    sll     t1, v0, 1
    addu    t1, t1, v0
    sll     t1, t1, 1               ; 6 letters
    li      a1, Prefixes
    addu    a1, a1, t1
    li      a0, HALL_PREFIX
    jal     CopyBytes
    li      a2, PREFIX_SIZE
    li      v1, NetPicked
    lw      v0, N_ROW(s2)
    sw      v0, 0(v1)
    jal     MenuSound
    li      a2, SOUND_OK
    b       @@return
    li      v0, NET_GO

@@change_code:
    li      v0, NetWorld
    lbu     v0, 0(v0)
    li      v1, WORLD_PRIVATE
    bne     v0, v1, @@refuse
    li      v0, 1
    sw      v0, N_CODE(s2)
    b       @@ok
    sw      zero, N_LETTER(s2)

@@code:
    andi    v0, s3, BUTTON_X | BUTTON_CIRCLE | BUTTON_SQUARE
    bnez    v0, @@code_done
    andi    v0, s3, BUTTON_SIDES
    beqz    v0, @@letter
    lw      v0, N_LETTER(s2)
    andi    v1, s3, BUTTON_LEFT
    beqz    v1, @@letter_right
    addiu   v0, v0, 1
    addiu   v0, v0, CODE_SIZE - 2
@@letter_right:
    li      v1, CODE_SIZE
    divu    v0, v1
    mfhi    v0
    b       @@tab_sound
    sw      v0, N_LETTER(s2)
@@letter:
    andi    v0, s3, BUTTON_UP | BUTTON_DOWN
    beqz    v0, @@stay
    lw      v0, N_LETTER(s2)
    li      t0, NetCode
    addu    t0, t0, v0
    lbu     v0, 0(t0)
    andi    v1, s3, BUTTON_DOWN
    beqz    v1, @@letter_up
    nop
    li      v1, 0x5A                ; A to Z, 0 to 9, and around
    beql    v0, v1, @@letter_set
    li      v0, 0x30
    li      v1, 0x39
    beql    v0, v1, @@letter_set
    li      v0, 0x41
    b       @@letter_set
    addiu   v0, v0, 1
@@letter_up:
    li      v1, 0x41
    beql    v0, v1, @@letter_set
    li      v0, 0x39
    li      v1, 0x30
    beql    v0, v1, @@letter_set
    li      v0, 0x5A
    addiu   v0, v0, -1
@@letter_set:
    b       @@tab_sound
    sb      v0, 0(t0)
@@code_done:
    sw      zero, N_CODE(s2)
    jal     MakePrefixes
    nop
    jal     WriteKeep
    nop
    jal     Refresh
    sw      zero, N_MOVED(s2)
@@ok:
    jal     MenuSound
    li      a2, SOUND_OK
    b       @@stay
    nop
@@refuse:
    jal     MenuSound
    li      a2, SOUND_NO
@@stay:
    li      v0, NET_STAY
@@return:
    lw      s4, 0x04(sp)
    lw      s3, 0x08(sp)
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = address of the cursor, a1 = rows, s3 = buttons): v0 = 1 if it moved
MoveCursor:
    andi    v0, s3, BUTTON_UP | BUTTON_DOWN
    beqz    v0, @@return
    lw      v0, 0(a0)
    andi    v1, s3, BUTTON_UP
    beqz    v1, @@down
    addiu   v0, v0, 1
    addiu   v0, v0, -2
    addu    v0, v0, a1
@@down:
    divu    v0, a1
    mfhi    v0
    sw      v0, 0(a0)
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     MenuSound
    li      a2, SOUND_CURSOR
    lw      ra, 0x0C(sp)
    addiu   sp, sp, 0x10
    li      v0, 1
@@return:
    jr      ra
    nop

.include "net_draw.asm"

; Host, place, and the address it had at the end of 2026, for when no name server answers. From PPSSPP's own
; list of servers (report.ppsspp.org), without the ones for a single other game.
.align 4
KnownServers:
    .word HostSocom, PlaceFrance, 0x2A7C5B33            ; 51.91.124.42
    .word HostMgn, PlaceAlaska, 0xC4F64C2D              ; 45.76.246.196
    .word HostEa, PlaceFrance, 0xAA8DFE33               ; 51.254.141.170
    .word HostPsi, PlaceMinnesota, 0x0AA3A844           ; 68.168.163.10
    .word HostBrazil, PlaceBrazil, 0x7F078F2D           ; 45.143.7.127
    .word HostSaya, PlaceIndonesia, 0x4D557C5B          ; 91.124.85.77
    .word HostNexus, PlaceItaly, 0x0DECB49E             ; 158.180.236.13
    .word 0
NameServers:    .word 0x01010101, 0x08080808
SettingsPaths:  .word PathGeneral, PathGame, 0          ; the later one counts
Prefixes:       .ascii "MHPSP0", "MHF1X2", "MHF1X3", "MHF1X4", "ZAAAAA"
MessageSizes:   .byte 1, 1, 139, 5, 15, 1, 7, 193
CheckerName:    .asciiz "MHF1X"
GameCode:       .ascii "ULUS10084"
PathGeneral:    .asciiz "ms0:/PSP/SYSTEM/ppsspp.ini"
PathGame:       .asciiz "ms0:/PSP/SYSTEM/ULUS10084_ppsspp.ini"
KeyServer:      .asciiz "proAdhocServer = "
KeyWlan:        .asciiz "EnableWlan = "
KeyBuiltin:     .asciiz "EnableAdhocServer = "
HostSelf:       .asciiz "localhost"
HostSocom:      .asciiz "socom.cc"
HostMgn:        .asciiz "psp.mgn.pub"
HostEa:         .asciiz "eahub.eu"
HostPsi:        .asciiz "psi-hate.com"
HostBrazil:     .asciiz "jpa36a7.glddns.com"
HostSaya:       .asciiz "sayaakanlawan.my.id"
HostNexus:      .asciiz "adhoc.gamesnexus.ovh"
PlaceFrance:    .asciiz "France"
PlaceAlaska:    .asciiz "Alaska, USA"
PlaceMinnesota: .asciiz "Minnesota, USA"
PlaceBrazil:    .asciiz "Sao Paulo, Brazil"
PlaceIndonesia: .asciiz "Indonesia"
PlaceItaly:     .asciiz "Milan, Italy"
PlaceYours:     .asciiz "Set by you in PPSSPP"
PlaceLocal:     .asciiz "In your Wi-Fi"
PlaceSelf:      .asciiz "On this device"
FormatAddress:  .asciiz "%d.%d.%d.%d"
.align 4

; What it knows is kept where the monsters' drawings are read to otherwise
.definelabel NetSize, . - EVENT_AREA
.definelabel NetData, WeakPicture
.definelabel Net, NetData
.definelabel Servers, Net + NET_WORDS
.definelabel Names, Servers + SERVERS_MOST*SV_SIZE
.definelabel ScanSlots, Names + NAMES_MOST*NAME_SIZE
.definelabel LocalHosts, ScanSlots + SCANS*SCAN_SIZE
.definelabel HostMine, LocalHosts + SERVERS_MOST*16
.definelabel HostOwn, HostMine + HOST_MOST
.definelabel Order, HostOwn + HOST_MOST      ; u8 each
.definelabel Line, Order + 16
.definelabel NetText, Line + LINE_MOST
.definelabel Packet, NetText + 64
.definelabel NetDataEnd, Packet + PACKET_ROOM
.if NetDataEnd > WeakPicture + PICTURE_SIZE
    .error "the online screen is too big"
.endif
