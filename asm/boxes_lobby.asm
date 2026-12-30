; Every place in lobby_task.ovl that reads or writes the item box: it has moved. See boxes.asm.
.org 0x09925BCC :: lhu     v0, BOX_FROM_SLOT(v0)
.org 0x09925CC8 :: lh      v0, BOX_FROM_SLOT + 2(v1)
.org 0x09925CD0 :: sh      v0, BOX_FROM_SLOT + 2(v1)
.org 0x09925CE0 :: lh      v0, BOX_FROM_SLOT + 2(v1)
.org 0x09925CEC :: sh      zero, BOX_FROM_SLOT(v1)
.org 0x09925FC0 :: lhu     v1, BOX_FROM_SLOT(v1)
.org 0x09925FE4 :: lh      v1, BOX_FROM_SLOT + 2(v1)
.org 0x09926008 :: sh      zero, BOX_FROM_SLOT + 2(v0)
.org 0x0992601C :: sh      zero, BOX_FROM_SLOT(a3)
.org 0x09926160 :: lhu     v1, BOX_FROM_SLOT(v1)
.org 0x0992619C :: lh      v0, BOX_FROM_SLOT + 2(v1)
.org 0x099261A4 :: sh      v0, BOX_FROM_SLOT + 2(v1)
.org 0x099261B4 :: lh      v0, BOX_FROM_SLOT + 2(v1)
.org 0x099261C0 :: sh      zero, BOX_FROM_SLOT(v1)
.org 0x09926334 :: addiu   a1, v0, BOX_FROM_SLOT
.org 0x09926348 :: sh      zero, BOX_FROM_SLOT(v1)
.org 0x09926358 :: sh      zero, BOX_FROM_SLOT + 2(v1)
.org 0x0992867C :: addiu   a1, v0, BOX_FROM_SLOT
.org 0x099286AC :: addiu   a0, v1, BOX_FROM_SLOT
.org 0x099286B4 :: addiu   a1, v0, BOX_FROM_SLOT
.org 0x099286CC :: addiu   a0, v0, BOX_FROM_SLOT
.org 0x09928C28 :: lhu     a0, BOX_FROM_SLOT(v1)
.org 0x09928DF4 :: lhu     t1, BOX_FROM_SLOT(a2)
.org 0x09928FC8 :: lhu     a1, BOX_FROM_SLOT(a3)
.org 0x09928FE8 :: addiu   a2, a3, BOX_FROM_SLOT
.org 0x0992900C :: sh      zero, BOX_FROM_SLOT + 2(v0)
.org 0x09929014 :: lh      v0, BOX_FROM_SLOT + 2(a3)
.org 0x0992901C :: sh      v0, BOX_FROM_SLOT + 2(a3)
.org 0x09929038 :: lh      v0, BOX_FROM_SLOT + 2(v1)
.org 0x09929044 :: sh      zero, BOX_FROM_SLOT(v1)
.org 0x0992AAB0 :: addiu   s0, s4, BOX_FROM_SLOT
.org 0x0992AD58 :: addiu   s3, s1, BOX_FROM_SLOT
.org 0x0992AD94 :: addiu   v0, s1, BOX_FROM_SLOT
.org 0x0992B564 :: lhu     v1, SAVE_BOX(v0)
.org 0x0992B640 :: lhu     a1, BOX_FROM_SLOT(a2)
.org 0x0992B678 :: lh      v0, BOX_FROM_SLOT + 2(a2)
.org 0x0992B6CC :: lbu     s0, BOX_FROM_SLOT + 2(v1)
