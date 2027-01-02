; Drawing the online screen, part of net.asm. In all of these: s0 = hud, s1 = font, s2 = Net.

NET_LEFT        equ (DROPS_X + 14)
NET_COUNT_X     equ (DROPS_X + 148)
NET_RIGHT       equ (DROPS_ITEMS_X + 14)
NET_LINE        equ 14
HOST_SHOWN      equ 20              ; letters of a server's name in the list
SERVER_ROWS_Y   equ (DROPS_Y + 30)
SERVER_STEP     equ 15
WORLDS_H        equ 26              ; the strip of worlds over the halls
WORLD_X         equ 24
WORLD_W         equ 89
HALLS_Y         equ (DROPS_Y + WORLDS_H + 2)
HALLS_H         equ (DROPS_H - WORLDS_H - 2)
HALL_ROWS_Y     equ (HALLS_Y + 11)
HALL_STEP       equ 14
PIPS_X          equ (NET_LEFT + 42)

; Colours of Bar
BAR_BACK        equ 0
BAR_GREEN       equ 1
BAR_CHOSEN      equ 2
BAR_ORANGE      equ 3
BAR_LINE        equ 4
BAR_YELLOW      equ 5

; (a0 = hud)
DrawOnline:
    addiu   sp, sp, -0x80
    sw      ra, 0x7C(sp)
    sw      s0, 0x78(sp)
    sw      s1, 0x74(sp)
    sw      s3, 0x6C(sp)
    sw      s4, 0x68(sp)
    sw      s5, 0x64(sp)
    sw      s6, 0x60(sp)
    sw      s7, 0x5C(sp)
    move    s0, a0
    lui     v0, hi(FONT_PTR)
    lw      s1, lo(FONT_PTR)(v0)
    lw      v0, FONT_STYLE(s1)
    sw      v0, 0x58(sp)
    lbu     v0, FONT_LINE(s1)
    sw      v0, 0x54(sp)
    lbu     v0, HUD_LAYER(s0)
    sw      v0, 0x50(sp)
    li      v0, LAYER_HUD + DROPS_LAYER
    sb      v0, HUD_LAYER(s0)
    li      v0, DROPS_LAYER
    sb      v0, FONT_LAYER(s1)
    jal     LoadColours
    nop
    jal     DrawSteps
    nop

    lw      v0, N_ASKING(s2)
    beqz    v0, @@tab
    lw      v0, N_TAB(s2)
    li      v0, NET_TABS            ; the card has its own function behind the tabs'
@@tab:
    sll     v0, v0, 2
    li      v1, NetPages
    addu    v1, v1, v0
    lw      v1, 0(v1)
    jalr    v1                      ; s4 = the keys to show
    nop

    li      a1, DROPS_X
    li      a2, DROPS_KEYS_Y
    li      a3, DROPS_TABS_W
    jal     Frame
    li      t0, 26
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      a1, NET_LEFT
    li      a2, DROPS_KEYS_Y + 6
    move    a3, s4
    jal     DrawColoured
    li      t4, C_WHITE

    lw      v0, 0x50(sp)
    sb      v0, HUD_LAYER(s0)
    lw      v0, 0x54(sp)
    sb      v0, FONT_LINE(s1)
    lw      v0, 0x58(sp)
    sw      v0, FONT_STYLE(s1)
    lw      s7, 0x5C(sp)
    lw      s6, 0x60(sp)
    lw      s5, 0x64(sp)
    lw      s4, 0x68(sp)
    lw      s3, 0x6C(sp)
    lw      s1, 0x74(sp)
    lw      s0, 0x78(sp)
    lw      ra, 0x7C(sp)
    jr      ra
    addiu   sp, sp, 0x80

; The steps at the top. The halls come with a server
DrawSteps:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      a1, DROPS_X
    li      a2, DROPS_TABS_Y
    li      a3, DROPS_TABS_W
    jal     Frame
    li      t0, DROPS_TABS_H
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    li      a1, DROPS_X + 12
    li      a2, DROPS_TABS_Y + 7
    li      a3, TextL
    jal     DrawColoured
    li      t4, C_WHITE
    li      a1, DROPS_X + DROPS_TABS_W - 26
    li      a2, DROPS_TABS_Y + 7
    li      a3, TextR
    jal     DrawColoured
    li      t4, C_WHITE
    li      s3, 0
    li      s4, NetTabs
@@tab:
    lw      v0, N_TAB(s2)
    bne     v0, s3, @@other
    lhu     a1, 4(s4)
    addiu   a1, a1, -10
    lhu     a3, 6(s4)
    li      a2, DROPS_TABS_Y + 5
    li      t0, 18
    jal     Bar
    li      t4, BAR_CHOSEN
    b       @@name
    li      t4, C_WHITE
@@other:
    li      t4, C_LIGHT
    li      v0, TAB_HALLS
    bne     v0, s3, @@name
    lw      v0, N_VIEW(s2)
    beqz    v0, @@next              ; not before a server is chosen
    nop
@@name:
    lhu     a1, 4(s4)
    li      a2, DROPS_TABS_Y + 7
    jal     DrawColoured
    lw      a3, 0(s4)
@@next:
    addiu   s3, s3, 1
    sltiu   v0, s3, NET_TABS
    bnez    v0, @@tab
    addiu   s4, s4, 8
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a1 = x, a2 = y, a3 = w, t0 = h, t4 = one of BAR_...)
Bar:
    sll     t4, t4, 2
    li      v0, BarColours
    addu    v0, v0, t4
    lbu     t1, 0(v0)
    lbu     t2, 1(v0)
    lbu     t3, 2(v0)
    j       FillRect
    move    a0, s0

; (a1 = x, a2 = y, a3 = w, t0 = h): a window
Frame:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a1, 0x18(sp)
    sw      a2, 0x14(sp)
    sw      a3, 0x10(sp)
    sw      t0, 0x0C(sp)
    addiu   a1, a1, 4
    addiu   a2, a2, 4
    addiu   a3, a3, -8
    addiu   t0, t0, -8
    li      t1, DROPS_BACK_R
    li      t2, DROPS_BACK_G
    li      t3, DROPS_BACK_B
    jal     FillRect
    move    a0, s0
    lw      a1, 0x18(sp)
    lw      a2, 0x14(sp)
    lw      a3, 0x10(sp)
    lw      t0, 0x0C(sp)
    li      t1, 0xFF
    jal     DrawCardBox
    move    a0, s0
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (a1 = y, a2 = height): the two windows below, with small text
TwoFrames:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      a1, 0x18(sp)
    sw      a2, 0x14(sp)
    move    t0, a2
    move    a2, a1
    li      a1, DROPS_X
    jal     Frame
    li      a3, DROPS_LIST_W
    lw      a2, 0x18(sp)
    lw      t0, 0x14(sp)
    li      a1, DROPS_ITEMS_X
    jal     Frame
    li      a3, DROPS_ITEMS_W
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (s5 = y): the bar behind the row at the cursor
RowBar:
    li      a1, DROPS_X + 8
    addiu   a2, s5, -1
    li      a3, DROPS_LIST_W - 16
    li      t0, 14
    j       Bar
    li      t4, BAR_CHOSEN

; (a1 = x, a2 = y, a3 = format, t0 to t2 = values, t4 = colour)
NetFormat:
    sb      t4, FONT_STYLE+2(s1)
    j       DrawText
    move    a0, s1

; (a3 = format, t0 to t2 = values, t4 = colour): the next line on the right, s5 = its y
RightLine:
    li      a1, NET_RIGHT
    move    a2, s5
    addiu   s5, s5, NET_LINE
    j       NetFormat
    nop

; (a3 = format, t0 to t2 = values): a title on the right at s5, with a line below it
RightTitle:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, 14
    sb      v0, FONT_STYLE(s1)
    jal     RightLine
    li      t4, C_YELLOW
    li      v0, 12
    sb      v0, FONT_STYLE(s1)
    li      a1, NET_RIGHT
    addiu   a2, s5, 2
    li      a3, DROPS_ITEMS_W - 28
    li      t0, 1
    jal     Bar
    li      t4, BAR_LINE
    addiu   s5, s5, 6
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (v0 = name, t1 = the most letters): NetText = as much of it as fits. Keeps a0 and t4
ShortHost:
    li      t0, NetText
@@letter:
    lbu     v1, 0(v0)
    sb      v1, 0(t0)
    beqz    v1, @@return
    addiu   v0, v0, 1
    addiu   t1, t1, -1
    bnez    t1, @@letter
    addiu   t0, t0, 1
    sb      zero, 0(t0)
@@return:
    jr      ra
    nop

; (a0 = number): v0 = that server
FindServer:
    li      v1, SV_SIZE
    mult    a0, v1
    mflo    v1
    li      v0, Servers
    jr      ra
    addu    v0, v0, v1

; (a0 = server, a1 = world): v0 = the hunters counted in its ten halls
WorldSum:
    sll     v0, a1, 3
    sll     v1, a1, 1
    addu    v0, v0, v1
    addu    t0, v0, a0
    li      t1, 10
    li      v0, 0
@@hall:
    lbu     v1, SV_HALLS(t0)
    sltiu   t2, v1, ASK
    beqz    t2, @@next
    addiu   t0, t0, 1
    addu    v0, v0, v1
@@next:
    addiu   t1, t1, -1
    bnez    t1, @@hall
    nop
    jr      ra
    nop

; Step 1: the servers that answer. s6 = the one at the cursor
ServersPage:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      a1, DROPS_Y
    jal     TwoFrames
    li      a2, DROPS_H
    li      a1, NET_LEFT
    li      a2, DROPS_Y + 11
    li      a3, TextChoose
    jal     NetFormat
    li      t4, C_YELLOW
    li      s3, 0
    li      s5, SERVER_ROWS_Y
@@row:
    lw      v0, N_SHOWN(s2)
    slt     v0, s3, v0
    beqz    v0, @@rows_done
    lw      v0, N_PLACE(s2)
    bne     v0, s3, @@server
    nop
    jal     RowBar
    nop
@@server:
    jal     ServerRow
    nop
    addiu   s3, s3, 1
    b       @@row
    addiu   s5, s5, SERVER_STEP

@@rows_done:
    li      s5, DROPS_Y + 11
    bnez    s3, @@chosen
    nop
    jal     NobodyAnswers
    nop
    b       @@return
    nop
@@chosen:
    jal     FindServer
    lw      a0, N_SERVER(s2)
    move    s6, v0
    lw      v0, SV_HOST(s6)
    jal     ShortHost
    li      t1, 34
    li      a3, FormatText
    li      t0, NetText
    jal     RightTitle
    nop
    jal     SignalLine
    nop
    addiu   s5, s5, 4

    ; The five worlds, with a bar for the hunters in each
    li      s3, 0
@@world:
    move    a0, s6
    jal     WorldSum
    move    a1, s3
    move    s7, v0
    li      a1, NET_RIGHT + 78
    addiu   a2, s5, 4
    li      a3, 130
    li      t0, 6
    jal     Bar
    li      t4, BAR_BACK
    beqz    s7, @@world_text
    sll     a3, s7, 2
    addu    a3, a3, s7              ; 5 pixels each
    sltiu   v0, a3, 131
    beqzl   v0, @@world_bar
    li      a3, 130
@@world_bar:
    li      a1, NET_RIGHT + 78
    addiu   a2, s5, 4
    li      t0, 6
    jal     Bar
    li      t4, BAR_GREEN
@@world_text:
    li      t4, C_GREY
    beqz    s7, @@number
    nop
    li      t4, C_GREEN
@@number:
    li      a1, NET_RIGHT + 218
    move    a2, s5
    li      a3, FormatCount
    jal     NetFormat
    move    t0, s7
    li      t4, C_LIGHT
    beqz    s7, @@name
    nop
    li      t4, C_WHITE
@@name:
    sll     v0, s3, 2
    li      v1, WorldNames
    addu    v1, v1, v0
    lw      t0, 0(v1)
    li      a3, FormatText
    jal     RightLine
    nop
    addiu   s3, s3, 1
    sltiu   v0, s3, WORLDS
    bnez    v0, @@world
    nop
    addiu   s5, s5, 4

    lw      v0, N_MINE(s2)
    bne     v0, s6, @@another
    nop
    li      a3, TextReady
    jal     RightLine
    li      t4, C_GREEN
    b       @@news
    nop
@@another:
    li      a3, TextLookOnly
    jal     RightLine
    li      t4, C_SKY
@@news:
    jal     NewsLine
    nop
@@return:
    li      s4, KeysServers
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (s3 = place in the list, s5 = y)
ServerRow:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, Order
    addu    v0, v0, s3
    jal     FindServer
    lbu     a0, 0(v0)
    move    s4, v0
    lw      v0, N_MINE(s2)
    bne     v0, s4, @@host          ; a mark for the one PPSSPP uses
    li      a1, NET_LEFT - 5
    addiu   a2, s5, 3
    li      a3, 3
    li      t0, 8
    jal     Bar
    li      t4, BAR_YELLOW
@@host:
    lw      v0, SV_HOST(s4)
    jal     ShortHost
    li      t1, HOST_SHOWN
    lbu     v0, SV_LOCAL(s4)
    li      t4, C_SKY               ; in the Wi-Fi
    bnez    v0, @@name
    nop
    li      t4, C_WHITE
@@name:
    li      a1, NET_LEFT + 2
    move    a2, s5
    li      a3, FormatText
    li      t0, NetText
    jal     NetFormat
    nop
    lbu     v0, SV_STATE(s4)
    li      t4, C_GREY
    sltiu   v0, v0, ST_DONE
    li      a3, TextDots
    bnez    v0, @@draw
    nop
    lbu     t0, SV_HUNTERS(s4)
    li      a3, FormatCount
    beqz    t0, @@draw
    nop
    li      t4, C_GREEN
@@draw:
    li      a1, NET_COUNT_X
    jal     NetFormat
    move    a2, s5
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (s6 = server, s5 = y): its place, how good the connection is, and how many play there
SignalLine:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    sw      s3, 0x18(sp)
    lw      v0, SV_MS(s6)
    li      s7, 3
    sltiu   v1, v0, 130
    bnez    v1, @@quality
    sltiu   v1, v0, 260
    bnez    v1, @@quality
    li      s7, 2
    li      s7, 1
@@quality:
    li      s3, 0
@@bar:
    sll     v0, s3, 2
    addiu   a1, v0, NET_RIGHT       ; 3 wide, 4 to 12 high
    addiu   t0, v0, 4
    addiu   a2, s5, 12
    subu    a2, a2, t0
    sltu    v0, s3, s7
    li      t4, BAR_BACK
    beqz    v0, @@draw
    li      a3, 3
    li      t4, BAR_GREEN
@@draw:
    jal     Bar
    nop
    addiu   s3, s3, 1
    sltiu   v0, s3, 3
    bnez    v0, @@bar
    nop
    li      a1, NET_RIGHT + 18
    move    a2, s5
    li      a3, FormatPlace
    lw      t0, SV_MS(s6)
    lw      t1, SV_PLACE(s6)
    jal     NetFormat
    li      t4, C_LIGHT
    addiu   s5, s5, NET_LINE
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The last line of step 1: the search in the Wi-Fi, or that PPSSPP's own server is not there
NewsLine:
    li      s5, DROPS_Y + 164
    lw      v0, N_LOCAL(s2)
    li      v1, 1
    li      a3, FormatLocal
    lw      t0, N_NEXT(s2)
    beq     v0, v1, RightLine
    li      t4, C_SKY
    lw      v1, N_MINE(s2)
    lbu     v0, SV_STATE(v1)
    li      v1, ST_FAILED
    bne     v0, v1, @@local
    move    t9, ra
    li      v0, HostOwn
    jal     ShortHost
    li      t1, 18
    move    ra, t9
    li      a3, FormatSetTo
    li      t0, NetText
    j       RightLine
    li      t4, C_ORANGE
@@local:
    lw      v0, N_LOCAL(s2)
    sltiu   v1, v0, 2
    bnez    v1, @@return
    li      v1, 3
    beq     v0, v1, @@return        ; a mobile network
    nop
    li      t0, Servers             ; how many were found
    lw      t1, N_COUNT(s2)
    li      t2, 0
@@server:
    lbu     v0, SV_LOCAL(t0)
    lbu     v1, SV_SEEN(t0)
    and     v0, v0, v1
    sltu    v0, zero, v0
    addu    t2, t2, v0
    addiu   t1, t1, -1
    bnez    t1, @@server
    addiu   t0, t0, SV_SIZE
    li      a3, TextLocalFound
    li      t4, C_SKY
    bnez    t2, RightLine
    nop
    addiu   sp, sp, -0x10           ; none: this device could be one
    sw      ra, 0x0C(sp)
    jal     MyAddress
    addiu   s5, s5, -NET_LINE
    li      a3, FormatLocalNone
    jal     RightLine
    li      t4, C_LIGHT
    li      a3, TextLocalNone
    li      t4, C_LIGHT
    lw      ra, 0x0C(sp)
    j       RightLine
    addiu   sp, sp, 0x10
@@return:
    jr      ra
    nop

; This device's address in NetText, also in t0
MyAddress:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      a0, NetText
    li      a1, FormatAddress
    lbu     a2, N_MYIP(s2)
    lbu     a3, N_MYIP + 1(s2)
    lbu     t0, N_MYIP + 2(s2)
    jal     Sprintf
    lbu     t1, N_MYIP + 3(s2)
    li      t0, NetText
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Step 1 without any server: still asking, or what to do now
NobodyAnswers:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      t1, N_COUNT(s2)
    li      t0, Servers
    li      s4, AskingTexts
@@server:
    lbu     v0, SV_STATE(t0)
    li      v1, ST_FAILED
    bne     v0, v1, @@waiting
    addiu   t1, t1, -1
    bnez    t1, @@server
    addiu   t0, t0, SV_SIZE
@@nobody:
    li      s4, NobodyTexts
    b       @@title
    nop
@@waiting:
    lw      v0, N_DNS_TRY(s2)       ; without internet the names are looked up in vain
    sltiu   v0, v0, DNS_TRIES + 1
    beqz    v0, @@nobody
    nop
@@title:
    lw      t0, 0(s4)
    li      a3, FormatText
    jal     RightTitle
    nop
    jal     TextLines
    addiu   s4, s4, 4
    jal     NewsLine
    nop
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Step 2: the worlds and halls of the server chosen. s6 = server, s7 = the world's first hall
HallsPage:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    lw      s6, N_VIEW(s2)
    li      a1, DROPS_X
    li      a2, DROPS_Y
    li      a3, DROPS_TABS_W
    jal     Frame
    li      t0, WORLDS_H
    li      a1, HALLS_Y
    jal     TwoFrames
    li      a2, HALLS_H
    li      v0, NetWorld
    lbu     v0, 0(v0)
    sll     s7, v0, 3
    sll     v0, v0, 1
    addu    s7, s7, v0

    li      s3, 0
@@world:
    li      t0, WORLD_W
    mult    s3, t0
    mflo    s5
    addiu   s5, s5, WORLD_X
    li      v0, NetWorld
    lbu     v0, 0(v0)
    li      s4, C_LIGHT
    bne     v0, s3, @@name
    addiu   a1, s5, -6
    li      a2, DROPS_Y + 5
    li      a3, WORLD_W - 3
    li      t0, 16
    jal     Bar
    li      t4, BAR_CHOSEN
    li      s4, C_WHITE
@@name:
    sll     v0, s3, 2
    li      v1, WorldNames
    addu    v1, v1, v0
    lw      t0, 0(v1)
    move    a1, s5
    li      a2, DROPS_Y + 6
    li      a3, FormatText
    jal     NetFormat
    move    t4, s4
    move    a0, s6
    jal     WorldSum
    move    a1, s3
    move    t0, v0
    li      t4, C_GREY
    beqz    t0, @@sum
    nop
    li      t4, C_GREEN
@@sum:
    addiu   a1, s5, 64
    li      a2, DROPS_Y + 6
    li      a3, FormatCount
    jal     NetFormat
    nop
    addiu   s3, s3, 1
    sltiu   v0, s3, WORLDS
    bnez    v0, @@world
    nop

    li      s3, 0
    li      s5, HALL_ROWS_Y
@@hall:
    lw      v0, N_ROW(s2)
    bne     v0, s3, @@row
    nop
    jal     RowBar
    nop
@@row:
    jal     HallRow
    nop
    addiu   s3, s3, 1
    sltiu   v0, s3, 10
    bnez    v0, @@hall
    addiu   s5, s5, HALL_STEP

    li      s5, HALLS_Y + 10
    lw      v0, N_CODE(s2)
    bnez    v0, @@code
    nop
    jal     ChosenHall
    nop
    li      s4, KeysHalls
    li      v0, NetWorld
    lbu     v0, 0(v0)
    li      v1, WORLD_PRIVATE
    bne     v0, v1, @@return
    nop
    li      s4, KeysPrivate
    b       @@return
    nop
@@code:
    jal     DrawCode
    nop
    li      s4, KeysCode
@@return:
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (s3 = hall, s5 = y): its letter, and ten places, one lit for each hunter
HallRow:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    addu    v0, s7, s3
    addu    v0, v0, s6
    lbu     s4, SV_HALLS(v0)
    lbu     v0, SV_STATE(s6)
    sltiu   v0, v0, ST_COUNT
    beqz    v0, @@known
    nop
    li      s4, ASK
@@known:
    li      t4, C_WHITE
    bnez    s4, @@name
    nop
    li      t4, C_LIGHT
@@name:
    li      a1, NET_LEFT
    move    a2, s5
    li      a3, FormatHall
    jal     NetFormat
    addiu   t0, s3, 0x41
    li      v0, 0
@@place:
    sw      v0, 0x10(sp)
    sll     a1, v0, 3
    addiu   a1, a1, PIPS_X
    addiu   a2, s5, 3
    li      a3, 6
    li      t0, 8
    li      t4, BAR_BACK
    li      v1, ASK
    beq     s4, v1, @@pip
    sltu    v1, v0, s4
    beqz    v1, @@pip
    sltiu   v1, s4, FULL
    li      t4, BAR_ORANGE
    beqz    v1, @@pip
    nop
    li      t4, BAR_GREEN
@@pip:
    jal     Bar
    nop
    lw      v0, 0x10(sp)
    addiu   v0, v0, 1
    sltiu   v1, v0, FULL
    bnez    v1, @@place
    nop
    li      v0, ASK
    li      t4, C_GREY
    li      a3, TextDots
    beq     s4, v0, @@number
    nop
    li      a3, FormatCount
    move    t0, s4
    beqz    s4, @@number
    sltiu   v0, s4, FULL
    li      t4, C_ORANGE
    beqz    v0, @@number
    nop
    li      t4, C_GREEN
@@number:
    li      a1, NET_COUNT_X
    jal     NetFormat
    move    a2, s5
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The right side of step 2: who the world is for, who is in the hall, and what X does
ChosenHall:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    lw      v0, N_ROW(s2)
    addiu   t0, v0, 0x41
    addu    v0, v0, s7
    addu    v0, v0, s6
    lbu     s4, SV_HALLS(v0)
    li      a3, FormatHallTitle
    li      v0, ASK
    beq     s4, v0, @@title
    move    t1, s4
    li      a3, FormatHallCount
@@title:
    jal     RightTitle
    nop
    li      v0, NetWorld
    lbu     v0, 0(v0)
    sll     v0, v0, 2
    li      v1, WorldAbout
    addu    v1, v1, v0
    lw      a3, 0(v1)
    li      t0, NetCode
    jal     RightLine
    li      t4, C_SKY
    addiu   s5, s5, 5

    ; The names, in two columns
    lw      v0, N_ROW(s2)
    addu    s7, s7, v0
    li      s3, 0
    li      s4, Names
@@name:
    lbu     v0, 1(s4)
    beqz    v0, @@names_done
    lbu     v0, 0(s4)
    bne     v0, s7, @@next
    sltiu   v0, s3, FULL
    beqz    v0, @@names_done
    andi    v0, s3, 1
    li      a1, NET_RIGHT
    bnezl   v0, @@column
    li      a1, NET_RIGHT + 130
@@column:
    srl     v0, s3, 1
    sll     v1, v0, 4
    subu    v1, v1, v0
    addu    a2, s5, v1
    sw      a1, 0x10(sp)
    sw      a2, 0x14(sp)
    addiu   a2, a2, 4
    li      a3, 5
    li      t0, 6
    jal     Bar
    li      t4, BAR_GREEN
    lw      a1, 0x10(sp)
    lw      a2, 0x14(sp)
    addiu   a1, a1, 11
    li      a3, FormatText
    addiu   t0, s4, 1
    jal     NetFormat
    li      t4, C_WHITE
    addiu   s3, s3, 1
@@next:
    addiu   s4, s4, NAME_SIZE
    li      v0, Names + NAMES_MOST*NAME_SIZE
    bne     s4, v0, @@name
    nop
@@names_done:
    bnez    s3, @@server
    lbu     v0, SV_STATE(s6)
    li      a3, TextNobody
    li      t4, C_LIGHT
    li      v1, ST_DONE
    beq     v0, v1, @@empty
    li      v1, ST_FAILED
    li      a3, TextLooking
    bne     v0, v1, @@empty
    nop
    li      a3, TextGone
    li      t4, C_ORANGE
@@empty:
    jal     RightLine
    nop
@@server:
    li      s5, HALLS_Y + 134
    li      a3, TextJoin
    li      t4, C_GREEN
    lw      v0, N_MINE(s2)
    beq     v0, s6, @@action
    nop
    li      a3, TextSwitch
    li      t4, C_YELLOW
@@action:
    sw      a3, 0x10(sp)
    sw      t4, 0x14(sp)
    lw      v0, SV_HOST(s6)
    jal     ShortHost
    li      t1, 34
    li      a3, FormatOn
    li      t0, NetText
    li      s5, HALLS_Y + 124
    jal     RightLine
    li      t4, C_LIGHT
    li      a1, NET_RIGHT
    move    a2, s5
    lw      a3, 0x10(sp)
    jal     DrawColoured
    lw      t4, 0x14(sp)
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; The private code while it is changed
DrawCode:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      a3, FormatText
    li      t0, TextCodeTitle
    jal     RightTitle
    nop
    li      s4, CodeHelp
    jal     TextLines
    nop
    li      a0, 24
    jal     SetTextSize
    li      a1, 24
    li      s3, 0
@@letter:
    sll     v0, s3, 1
    addu    v0, v0, s3
    sll     v0, v0, 4               ; 48 apart
    addiu   a1, v0, NET_RIGHT + 14
    sw      a1, 0x10(sp)
    li      a2, HALLS_Y + 84
    li      a3, 36
    li      t0, 40
    li      t4, BAR_BACK
    lw      v0, N_LETTER(s2)
    bne     v0, s3, @@box
    nop
    li      t4, BAR_CHOSEN
@@box:
    jal     Bar
    nop
    li      v0, NetCode
    addu    v0, v0, s3
    lbu     t0, 0(v0)
    lw      a1, 0x10(sp)
    addiu   a1, a1, 12
    li      a2, HALLS_Y + 92
    li      a3, FormatLetter
    jal     NetFormat
    li      t4, C_WHITE
    addiu   s3, s3, 1
    sltiu   v0, s3, CODE_SIZE
    bnez    v0, @@letter
    nop
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; PPSSPP is set to another server: what to enter there. The screen goes on by itself then
SwitchCard:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      a1, DROPS_X
    li      a2, DROPS_Y
    li      a3, DROPS_TABS_W
    jal     Frame
    li      t0, DROPS_H
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      a1, NET_LEFT
    li      a2, DROPS_Y + 12
    li      a3, TextCardTitle
    jal     NetFormat
    li      t4, C_YELLOW
    li      a1, NET_LEFT
    li      a2, DROPS_Y + 30
    li      a3, DROPS_TABS_W - 28
    li      t0, 1
    jal     Bar
    li      t4, BAR_LINE
    li      s4, CardTexts
    li      s5, DROPS_Y + 40
@@line:
    lw      a3, 0(s4)
    beqz    a3, @@host
    li      a1, NET_LEFT
    move    a2, s5
    jal     NetFormat
    li      t4, C_WHITE
    addiu   s5, s5, 18
    b       @@line
    addiu   s4, s4, 4
@@host:
    li      a1, NET_LEFT + 20
    li      a2, DROPS_Y + 96
    li      a3, DROPS_TABS_W - 68
    li      t0, 30
    jal     Bar
    li      t4, BAR_CHOSEN
    lw      v0, N_VIEW(s2)
    lw      v0, SV_HOST(v0)
    jal     ShortHost
    li      t1, 38
    li      a0, 20
    jal     SetTextSize
    li      a1, 20
    li      a1, NET_LEFT + 32
    li      a2, DROPS_Y + 101
    li      a3, FormatText
    li      t0, NetText
    jal     NetFormat
    li      t4, C_WHITE
    li      a0, 14
    jal     SetTextSize
    li      a1, 14
    li      a1, NET_LEFT
    li      a2, DROPS_Y + 134
    li      a3, FormatComeBack
    lw      t0, N_ROW(s2)
    addiu   t0, t0, 0x41
    jal     NetFormat
    li      t4, C_WHITE
    li      v0, HostMine
    jal     ShortHost
    li      t1, 34
    li      a0, 12
    jal     SetTextSize
    li      a1, 14
    li      a1, NET_LEFT
    li      a2, DROPS_Y + 162
    li      a3, FormatNowSet
    li      t0, NetText
    jal     NetFormat
    li      t4, C_SKY
    li      s4, KeysCard
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

; (s4 = texts, ended by 0, t0 = the value for one of them)
TextLines:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      t0, 0x08(sp)
@@line:
    lw      a3, 0(s4)
    beqz    a3, @@return
    lw      t0, 0x08(sp)
    jal     RightLine
    li      t4, C_WHITE
    b       @@line
    addiu   s4, s4, 4
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; The help: its pages on the left. The first one checks this device
HelpPage:
    addiu   sp, sp, -0x20
    sw      ra, 0x1C(sp)
    li      a1, DROPS_Y
    jal     TwoFrames
    li      a2, DROPS_H
    li      a1, NET_LEFT
    li      a2, DROPS_Y + 11
    li      a3, TextWhat
    jal     NetFormat
    li      t4, C_YELLOW
    li      s3, 0
    li      s5, SERVER_ROWS_Y
@@row:
    lw      v0, N_PAGE(s2)
    bne     v0, s3, @@name
    nop
    jal     RowBar
    nop
@@name:
    sll     v0, s3, 2
    li      v1, HelpNames
    addu    v1, v1, v0
    lw      t0, 0(v1)
    li      a1, NET_LEFT
    move    a2, s5
    li      a3, FormatText
    jal     NetFormat
    li      t4, C_WHITE
    addiu   s3, s3, 1
    sltiu   v0, s3, HELP_PAGES
    bnez    v0, @@row
    addiu   s5, s5, 18

    li      s5, DROPS_Y + 11
    lw      v0, N_PAGE(s2)
    sll     v0, v0, 2
    li      v1, HelpNames
    addu    v1, v1, v0
    lw      t0, 0(v1)
    li      a3, FormatText
    jal     RightTitle
    nop
    lw      v0, N_PAGE(s2)
    beqz    v0, @@check
    sll     v0, v0, 2
    li      v1, HelpTexts
    addu    v1, v1, v0
    lw      s4, 0(v1)
    jal     TextLines
    nop
    b       @@return
    nop

@@check:
    li      t4, C_GREEN
    li      a3, TextWlanOn
    lw      v0, N_WLAN(s2)
    bnez    v0, @@wlan
    nop
    li      t4, C_ORANGE
    li      a3, TextWlanOff
@@wlan:
    jal     RightLine
    nop
    lw      s6, N_MINE(s2)
    li      v0, HostOwn
    jal     ShortHost
    li      t1, 26
    li      t0, NetText
    lbu     v0, SV_STATE(s6)
    li      a3, FormatNoAnswer
    li      t4, C_ORANGE
    li      v1, ST_FAILED
    beq     v0, v1, @@server
    sltiu   v0, v0, ST_COUNT
    li      a3, FormatAsking
    li      t4, C_LIGHT
    bnez    v0, @@server
    nop
    lw      t1, SV_MS(s6)
    li      a3, FormatAnswers
    li      t4, C_GREEN
@@server:
    jal     RightLine
    nop
    li      a3, TextNoAddress
    li      t4, C_ORANGE
    lw      v0, N_MYIP(s2)
    beqz    v0, @@address
    nop
    jal     MyAddress
    nop
    li      a3, FormatMyAddress
    li      t4, C_GREEN
@@address:
    jal     RightLine
    nop
    addiu   s5, s5, 8

    li      s4, AdviceWlan
    lw      v0, N_WLAN(s2)
    beqz    v0, @@advice
    lbu     v0, SV_STATE(s6)
    li      s4, AskingTexts
    sltiu   v1, v0, ST_COUNT
    bnez    v1, @@advice
    li      v1, ST_FAILED
    li      s4, AdviceGood
    bne     v0, v1, @@advice
    nop
    li      s4, AdviceServer        ; others answer: it is the server's fault, else there is no internet
    lw      v0, N_SHOWN(s2)
    bnez    v0, @@advice
    nop
    li      s4, AdviceOffline
@@advice:
    jal     TextLines
    nop
@@return:
    li      s4, KeysHelp
    lw      ra, 0x1C(sp)
    jr      ra
    addiu   sp, sp, 0x20

.align 4
NetPages:       .word ServersPage, HallsPage, HelpPage, SwitchCard
NetTabs:                            ; name, x, width of the bar
    .word TabServers
    .halfword 96, 68
    .word TabHalls
    .halfword 218, 54
    .word TabHelp
    .halfword 336, 44
BarColours:                         ; as BAR_...
    .byte 20, 52, 47, 0,  70, 200, 90, 0,  0, 112, 58, 0,  240, 140, 40, 0,  84, 120, 104, 0,  235, 200, 60, 0
WorldNames:     .word WorldPublic, WorldLow, WorldHigh, WorldEvents, WorldPrivate
WorldAbout:     .word AboutPublic, AboutLow, AboutHigh, AboutEvents, AboutPrivate
HelpNames:      .word HelpCheck, HelpOnline, HelpWifi, HelpOffline, HelpFriends
HelpTexts:      .word 0, OnlineTexts, WifiTexts, OfflineTexts, FriendTexts
OnlineTexts:    .word OnlineTexts_1, OnlineTexts_2, OnlineTexts_3, OnlineTexts_4, OnlineTexts_5, OnlineTexts_6, OnlineTexts_7, 0
WifiTexts:      .word WifiTexts_1, WifiTexts_2, WifiTexts_3, WifiTexts_4, WifiTexts_5, WifiTexts_6, WifiTexts_7, WifiTexts_8, WifiTexts_9, 0
OfflineTexts:   .word OfflineTexts_1, OfflineTexts_2, OfflineTexts_3, OfflineTexts_4, OfflineTexts_5, OfflineTexts_6, 0
FriendTexts:    .word FriendTexts_1, FriendTexts_2, FriendTexts_3, FriendTexts_4, FriendTexts_5, FriendTexts_6, FriendTexts_7, 0
CodeHelp:       .word CodeHelp_1, CodeHelp_2, 0
AskingTexts:    .word AskingTexts_1, 0
NobodyTexts:    .word NobodyTexts_1, NobodyTexts_2, NobodyTexts_3, NobodyTexts_4, NobodyTexts_5, NobodyTexts_6, 0
AdviceWlan:     .word AdviceWlan_1, AdviceWlan_2, AdviceWlan_3, 0
AdviceGood:     .word AdviceGood_1, 0
AdviceServer:   .word AdviceServer_1, AdviceServer_2, 0
AdviceOffline:  .word AdviceOffline_1, AdviceOffline_2, 0
CardTexts:      .word CardTexts_1, CardTexts_2, CardTexts_3, 0

WifiTexts_1:    .asciiz "One device is the server. In its PPSSPP:"
WifiTexts_2:    .asciiz "1. Settings, Networking: built-in server on"
WifiTexts_3:    .asciiz "2. Ad hoc server address: its own, shown"
WifiTexts_4:    .asciiz "   in this Help under Is it working?"
WifiTexts_5:    .asciiz "3. Start this game again"
WifiTexts_6:    .asciiz "   (else its server does not run)"
WifiTexts_7:    .asciiz "On the others, in Servers:"
WifiTexts_8:    .asciiz "4. Wait until it appears in blue"
WifiTexts_9:    .asciiz "5. Choose it, then a hall"
CodeHelp_1:     .asciiz "Agree on five letters with your friends."
CodeHelp_2:     .asciiz "The same code opens the same ten halls."
AdviceWlan_1:   .asciiz "Open PPSSPP's menu, Settings,"
AdviceWlan_2:   .asciiz "Networking: Enable networking/WLAN."
AdviceWlan_3:   .asciiz "Then come back and press triangle."
AdviceGood_1:   .asciiz "All good. Choose a hall in Halls."
AdviceServer_1: .asciiz "The server set in PPSSPP is not there now,"
AdviceServer_2: .asciiz "but others are. Choose one in Servers."
AdviceOffline_1:.asciiz "No server answers. Is there internet?"
AdviceOffline_2:.asciiz "See Same Wi-Fi and No internet, left."
CardTexts_1:    .asciiz "1. Open PPSSPP's menu, Settings, Networking"
CardTexts_2:    .asciiz "2. Ad hoc server address"
CardTexts_3:    .asciiz "3. Enter this:"
OnlineTexts_1:  .asciiz "1. Choose a server in Servers"
OnlineTexts_2:  .asciiz "2. Choose a world and a hall in Halls"
OnlineTexts_3:  .asciiz "3. Join a hall"
OnlineTexts_4:  .asciiz " "
OnlineTexts_5:  .asciiz "Friends need the same server, world and"
OnlineTexts_6:  .asciiz "hall. Most players are on socom.cc, which"
OnlineTexts_7:  .asciiz "PPSSPP uses from the start."
FriendTexts_1:  .asciiz "1. All choose the same server"
FriendTexts_2:  .asciiz "2. In Halls, go left to Private"
FriendTexts_3:  .asciiz "3. Square: enter the same five letters"
FriendTexts_4:  .asciiz "4. All join the same hall"
FriendTexts_5:  .asciiz " "
FriendTexts_6:  .asciiz "Every device needs its own MAC address in"
FriendTexts_7:  .asciiz "PPSSPP. Do not copy its settings folder."
OfflineTexts_1: .asciiz "1. Turn on the hotspot of one phone"
OfflineTexts_2: .asciiz "2. Connect the other devices to it"
OfflineTexts_3: .asciiz "3. Go on as in Same Wi-Fi"
OfflineTexts_4: .asciiz " "
OfflineTexts_5: .asciiz "Alone? The offline Gathering Hall needs"
OfflineTexts_6: .asciiz "no connection at all."
AskingTexts_1:  .asciiz "One moment..."
NobodyTexts_1:  .asciiz "No server answers"
NobodyTexts_2:  .asciiz "Is this device connected to the internet?"
NobodyTexts_3:  .asciiz " "
NobodyTexts_4:  .asciiz "Without internet you can still play"
NobodyTexts_5:  .asciiz "together in one Wi-Fi or hotspot."
NobodyTexts_6:  .asciiz "R: Help has the steps."
TabServers:     .asciiz "Servers"
TabHalls:       .asciiz "Halls"
TabHelp:        .asciiz "Help"
WorldPublic:    .asciiz "Public"
WorldLow:       .asciiz "Low Rank"
WorldHigh:      .asciiz "High Rank"
WorldEvents:    .asciiz "Events"
WorldPrivate:   .asciiz "Private"
AboutPublic:    .asciiz "For everybody, also without MHF1X."
AboutLow:       .asciiz "MHF1X players: quests of 1 to 3 stars."
AboutHigh:      .asciiz "MHF1X players: quests of 4 stars and up."
AboutEvents:    .asciiz "MHF1X players: event quests."
AboutPrivate:   .asciiz "Only friends with your code: %s"
FormatHall:     .asciiz "Hall %c"
FormatHallTitle:.asciiz "Gathering Hall %c"
FormatHallCount:.asciiz "Gathering Hall %c:  %d of 10 hunters"
FormatCount:    .asciiz "%d"
FormatLetter:   .asciiz "%c"
FormatPlace:    .asciiz "%d ms, %s"
TextDots:       .asciiz "..."
TextChoose:     .asciiz "Choose a server"
TextReady:      .asciiz "Set in PPSSPP. Choose it for its halls."
TextLookOnly:   .asciiz "Choose it for its halls and who is there."
FormatSetTo:    .asciiz "PPSSPP is set to %s: no answer"
FormatLocal:    .asciiz "Searching this Wi-Fi: %d of 254"
TextLocalFound: .asciiz "Blue: found in this Wi-Fi."
FormatLocalNone: .asciiz "This device, %s: server off"
TextLocalNone:  .asciiz "To host here: Help, Same Wi-Fi"
TextNobody:     .asciiz "Nobody is here yet. Be the first!"
TextLooking:    .asciiz "Looking who is there..."
TextGone:       .asciiz "No answer. Triangle asks again."
FormatOn:       .asciiz "On %s"
TextJoin:       .asciiz "~B01 Join this hall"
TextSwitch:     .asciiz "~B01 Play here: one setting is needed"
TextCodeTitle:  .asciiz "Your private code"
TextCardTitle:  .asciiz "PPSSPP has to use this server first"
FormatComeBack: .asciiz "4. Come back: Hall %c opens by itself."
FormatNowSet:   .asciiz "PPSSPP is set to: %s"
TextWhat:       .asciiz "What do you need?"
HelpCheck:      .asciiz "Is it working?"
HelpOnline:     .asciiz "Play online"
HelpWifi:       .asciiz "Same Wi-Fi"
HelpOffline:    .asciiz "No internet"
HelpFriends:    .asciiz "Only with friends"
TextWlanOn:     .asciiz "Networking in PPSSPP: on"
TextWlanOff:    .asciiz "Networking in PPSSPP: off"
FormatAsking:   .asciiz "Asking %s..."
FormatAnswers:  .asciiz "%s answers in %d ms"
FormatNoAnswer: .asciiz "No answer from %s"
FormatMyAddress:.asciiz "Address of this device: %s"
TextNoAddress:  .asciiz "This device has no network"
KeysServers:    .asciiz "~B01 Choose  ~B03 Search Wi-Fi  ~B02 Refresh  ~B00 Leave"
KeysHalls:      .asciiz "~B01 Join  < > World  ~B02 Refresh  ~B00 Servers"
KeysPrivate:    .asciiz "~B01 Join  ~B03 Code  < > World  ~B02 Refresh  ~B00 Servers"
KeysHelp:       .asciiz "~B02 Check again  ~B04~B05 Step  ~B00 Servers"
KeysCode:       .asciiz "Up, down: Letter  Left, right: Place  ~B01 Done"
KeysCard:       .asciiz "~B01 Check now  ~B00 Back"
