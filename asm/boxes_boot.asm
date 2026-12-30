; Every place in BOOT.BIN that reads or writes the item box: it has moved. See boxes.asm.
.org 0x0883B5A0 :: addiu   v0, v0, BOX_FROM_SLOT
.org 0x0883C810 :: lhu     v1, BOX_FROM_SLOT(v0)
.org 0x08847CEC :: addiu   v1, s1, BOX_FROM_SLOT
.org 0x08847CF0 :: addiu   t1, s1, BOX_FROM_SLOT
.org 0x08847D6C :: addiu   v1, s1, BOX_FROM_SLOT
.org 0x0884D338 :: lhu     v1, BOX_FROM_SLOT(a3)
.org 0x0884D340 :: addiu   a2, a3, BOX_FROM_SLOT
.org 0x0884D344 :: lh      a0, BOX_FROM_SLOT + 2(a3)
.org 0x0884D354 :: addiu   a1, a3, BOX_FROM_SLOT + 2
.org 0x0884D36C :: sh      zero, BOX_FROM_SLOT + 2(a3)
.org 0x0884D804 :: lhu     v0, BOX_FROM_SLOT(v0)
.org 0x0884D84C :: lh      v0, BOX_FROM_SLOT + 2(v0)
.org 0x0884D8E0 :: lhu     v1, BOX_FROM_SLOT(a1)
.org 0x0884D8F4 :: lh      v1, BOX_FROM_SLOT + 2(a1)
.org 0x0884D9A8 :: lhu     v1, BOX_FROM_SLOT(a0)
.org 0x0884D9B4 :: lh      v1, BOX_FROM_SLOT + 2(a0)
