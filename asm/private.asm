; The private world's code and the passwords of quests. The code is set at the cat or on the online screen, the
; password is typed on the game's own keyboard, from the quest board. With its code
; the service tells the quests of that world (report.asm); a quest's password goes to its poster, by the game's way before it starts
; and by late.asm once it runs.

; The file with the world and the code used last, once
ReadKeep:
    li      v1, NetKeepRead
    lw      v0, 0(v1)
    bnez    v0, @@known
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
    sltiu   v1, v0, 5
    beqz    v1, @@return
    addiu   t1, sp, 0x0D
    li      t2, 5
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
    addiu   a0, t0, 5
    addiu   a1, sp, 0x0D
    jal     CopyBytes
    li      a2, 5
@@return:
    lw      s3, 0x18(sp)
    lw      ra, 0x1C(sp)
    addiu   sp, sp, 0x20
@@known:
    jr      ra
    nop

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

; The name of the private world into SecretWorld, empty while there is no code: AAAAA counts only once it was typed or entered
SecretName:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     ReadKeep
    nop
    li      t0, SecretWorld
    li      v0, 0x5A                ; Z
    sb      v0, 0(t0)
    addiu   a0, t0, 1
    li      a1, NetCode
    jal     CopyBytes
    li      a2, 5
    li      v1, PingGate
    lw      v0, PG_NETWORK(v1)
    beqz    v0, @@typed
    lui     v0, hi(HALL_GROUP)
    lbu     v0, lo(HALL_GROUP)(v0)
    li      v1, 0x5A
    bne     v0, v1, @@typed
    nop
    li      v1, SecretTyped
    li      v0, 1
    sw      v0, 0(v1)
@@typed:
    li      v0, SecretTyped
    lw      v0, 0(v0)
    bnez    v0, @@return
    nop
    li      a0, SecretWorld
    li      a1, SecretNone
    jal     CompareBytes
    li      a2, 6
    bnez    v0, @@return
    nop
    li      t0, SecretWorld
    sb      zero, 0(t0)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; s0 = Report, twice a second: with another code than the service was asked for, it is asked anew. On the online screen the code is
; changed letter by letter, so it has to stay the same for a while first.
SECRET_RESTS    equ 4
SecretChanged:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SecretName
    nop
    li      a0, SecretWorld
    lbu     v0, 0(a0)
    li      a1, SecretAsked
    lbu     v1, 0(a1)
    bne     v0, v1, @@anew
    nop
    beqz    v0, @@return
    nop
    jal     CompareBytes
    li      a2, 6
    beqz    v0, @@return
    nop
@@anew:
    li      a0, SecretWorld
    li      a1, SecretSeen
    jal     CompareBytes
    li      a2, 6
    li      t0, SecretRests
    beqz    v0, @@rests
    lw      v1, 0(t0)
    li      v1, SECRET_RESTS
    sw      v1, 0(t0)
    li      a0, SecretSeen
    li      a1, SecretWorld
    jal     CopyBytes
    li      a2, 8
    b       @@return
    nop
@@rests:
    addiu   v1, v1, -1
    bgtz    v1, @@return
    sw      v1, 0(t0)
    lw      v0, RP_STEP(s0)
    beqz    v0, @@forget
    lw      v0, RP_JOB(s0)
    xori    v0, v0, 2
    bnez    v0, @@return            ; something else is on the way: the next question has the new code anyway
    nop
    jal     RpClose
    nop
    sw      zero, RP_STEP(s0)
@@forget:
    li      a0, SecretAsked
    li      a1, SecretWorld
    jal     CopyBytes
    li      a2, 8
    sw      zero, RP_FOR(s0)        ; nothing is known yet
    sw      zero, RP_POLLED(s0)
    li      v0, 1
    sw      v0, RP_ASK(s0)
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; v0 = 1: we are in the private world of our code. Keeps nothing
SecretHere:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    jal     SecretName
    nop
    li      a0, HALL_GROUP
    li      a1, SecretWorld
    jal     CompareBytes
    li      a2, 6
    lw      ra, 0x0C(sp)
    sltiu   v0, v0, 1
    jr      ra
    addiu   sp, sp, 0x10

; (a0, a1 = two passwords): v0 = 1 if they are the same
SecretSame:
    li      t0, 9
@@letter:
    lhu     v0, 0(a0)
    lhu     v1, 0(a1)
    bne     v0, v1, @@no
    addiu   a0, a0, 2
    beqz    v0, @@yes
    addiu   t0, t0, -1
    bnez    t0, @@letter
    addiu   a1, a1, 2
@@yes:
    jr      ra
    li      v0, 1
@@no:
    jr      ra
    li      v0, 0

; ---- The keyboard, over our board. s2 = Board

; (a0 = KEYS_)
KeysOpen:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    sw      a0, B_KEYS(s2)
    li      a0, KeysText
    li      a1, 0
    jal     ClearBytes
    li      a2, 0x40
    lui     v0, hi(KEYBOARD_PTR)
    lw      a0, lo(KEYBOARD_PTR)(v0)
    li      a1, 2
    li      a2, 0
    li      a3, 0
    li      t0, KeysText
    lw      v0, B_KEYS(s2)
    li      t1, 9
    li      v1, KEYS_CODE
    beql    v0, v1, @@open
    li      t1, 6
@@open:
    jal     OpenKeyboard
    li      t2, 1
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; Once a frame while B_KEYS is set: v0 = 1 if all is there to go
KeysFrame:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    lw      v0, B_KEYS(s2)
    li      v1, KEYS_CHECK
    beq     v0, v1, @@check
    nop
    lui     v0, hi(KEYBOARD_PTR)
    lw      v1, lo(KEYBOARD_PTR)(v0)
    lbu     v0, KB_OPEN(v1)
    bnez    v0, @@no
    lw      t0, B_KEYS(s2)
    sw      zero, B_KEYS(s2)
    lw      v0, KB_RESULT(v1)
    li      v1, 1
    beq     v0, v1, @@no
    nop
    li      v0, KeysText
    lhu     v0, 0(v0)
    beqz    v0, @@no
    nop
    li      v1, KEYS_CODE
    beq     t0, v1, @@code
    nop
    li      a0, BoardSecret
    li      a1, KeysText
    jal     CopyBytes
    li      a2, 18
    b       @@return
    li      v0, 1

    ; Five letters or digits, small ones are made large
@@code:
    li      t0, KeysText
    li      t1, KeysLetters
    li      t2, 5
@@letter:
    lhu     v0, 0(t0)
    addiu   v1, v0, -0x61
    sltiu   v1, v1, 26
    bnezl   v1, @@large
    addiu   v0, v0, -0x20
@@large:
    addiu   v1, v0, -0x30
    sltiu   v1, v1, 10
    bnez    v1, @@good
    addiu   v1, v0, -0x41
    sltiu   v1, v1, 26
    beqz    v1, @@form
@@good:
    sb      v0, 0(t1)
    addiu   t0, t0, 2
    addiu   t2, t2, -1
    bnez    t2, @@letter
    addiu   t1, t1, 1
    lhu     v0, 0(t0)
    bnez    v0, @@form
    nop
    li      a0, KeysOwnCode         ; it comes back if that one is wrong
    li      a1, NetCode
    jal     CopyBytes
    li      a2, 5
    li      v0, SecretTyped
    lw      v0, 0(v0)
    li      v1, KeysOwnTyped
    sw      v0, 0(v1)
    li      a0, KeysLetters
    jal     KeysSet
    li      a1, 1
    jal     SystemTimeLow
    nop
    li      v1, KeysSince
    sw      v0, 0(v1)
    li      v0, -1
    sw      v0, 4(v1)
    li      v0, KEYS_CHECK
    sw      v0, B_KEYS(s2)
    li      v0, TextChecks
    b       @@no
    sw      v0, B_NOTE(s2)

    ; The service answers with the quests of that world, if there are any
@@check:
    li      a0, SecretAsked
    li      a1, SecretWorld
    jal     CompareBytes
    li      a2, 6
    bnez    v0, @@waits             ; it is not asked yet
    nop
    li      t0, KeysSince
    lw      v0, B_SEEN(s2)
    lw      v1, 4(t0)
    bltzl   v1, @@waits
    sw      v0, 4(t0)
    beq     v0, v1, @@waits
    nop
    jal     BoardRead
    nop
    sw      zero, B_KEYS(s2)
    lw      t0, B_ASKED(s2)         ; WORLD_CLOSED and the hall, the key
    li      v0, (WORLD_CLOSED ^ WORLD_SECRET) << 16
    xor     t1, t0, v0
    li      t2, BoardList
    li      t3, 0
    li      a3, TextQuestOver
@@quest:
    lw      v0, B_COUNT(s2)
    sltu    v0, t3, v0
    beqz    v0, @@refused
    lhu     v0, BR_KEY(t2)
    lhu     v1, BR_WORLD(t2)
    sll     v1, v1, 16
    or      v0, v0, v1
    beq     v0, t1, @@found
    nop
    bne     v0, t0, @@next
    nop
    li      a3, TextWrongCode
@@next:
    addiu   t3, t3, 1
    b       @@quest
    addiu   t2, t2, BR_SIZE
@@found:
    sw      t3, B_ROW(s2)
    sw      t1, B_ASKED(s2)
    lbu     v0, BR_LOCKED(t2)
    sw      v0, 0x08(sp)
    sw      zero, B_NOTE(s2)
    jal     WriteKeep
    nop
    lw      v0, 0x08(sp)
    beqz    v0, @@return
    li      v0, 1
    jal     KeysOpen
    li      a0, KEYS_PASSWORD
    b       @@no
    nop
@@waits:
    jal     SystemTimeLow
    nop
    li      v1, KeysSince
    lw      v1, 0(v1)
    subu    v0, v0, v1
    li      v1, KEYS_LONGEST
    sltu    v0, v0, v1
    bnez    v0, @@no
    nop
    li      a3, TextNoList
@@refused:
    sw      a3, B_NOTE(s2)
    sw      zero, B_KEYS(s2)
    li      v0, KeysOwnTyped
    lw      a1, 0(v0)
    li      a0, KeysOwnCode
    jal     KeysSet
    nop
    b       @@wrong
    nop
@@form:
    li      v0, TextCodeForm
    sw      v0, B_NOTE(s2)
@@wrong:
    jal     MenuSound
    li      a2, SOUND_NO
@@no:
    li      v0, 0
@@return:
    lw      ra, 0x0C(sp)
    jr      ra
    addiu   sp, sp, 0x10

; (a0 = a code, a1 = SecretTyped): the service is asked with it at once
KeysSet:
    addiu   sp, sp, -0x10
    sw      ra, 0x0C(sp)
    li      v0, SecretTyped
    sw      a1, 0(v0)
    move    a1, a0
    li      a0, NetCode
    jal     CopyBytes
    li      a2, 5
    jal     SecretName
    nop
    li      a0, SecretSeen
    li      a1, SecretWorld
    jal     CopyBytes
    li      a2, 8
    li      v0, SecretRests
    lw      ra, 0x0C(sp)
    sw      zero, 0(v0)
    jr      ra
    addiu   sp, sp, 0x10



.align 4
KeysSince:      .word 0, 0              ; when the service was asked, and B_SEEN then
KeysOwnTyped:   .word 0
SecretRests:    .word 0
SecretTyped:    .word 0                 ; 1: the code is the hunter's own, even if it is AAAAA
SecretWorld:    .fill 8
SecretAsked:    .fill 8                 ; the service was asked with
SecretSeen:     .fill 8                 ; the code half a second ago
SecretNone:     .asciiz "ZAAAAA"
.align 4
KeysText:       .fill 0x40
KeysLetters:    .fill 8
KeysOwnCode:    .fill 8
BoardSecret:    .fill SECRET_SIZE       ; of the quest we go to, empty if it has none
RpSecret:       .fill SECRET_SIZE       ; of the quest we are in
TextTakesSecret:     .asciiz "Password"
TextTakesCode:  .asciiz "Code"
TextTakesBoth:  .asciiz "Code + Password"
TextChecks:     .asciiz "Checking the code..."
TextWrongCode:  .ascii "That is not the code of", 10, "this private world.", 0
TextCodeForm:   .ascii "A code is five letters", 10, "or digits: A-Z and 0-9.", 0
KeysBoardCode:  .asciiz "~B01 Code  ~B02 Drops  ~B00 Back"
KeysBoardLock:  .asciiz "~B01 Password ~B02 Drops ~B00 Back"
.align 4
