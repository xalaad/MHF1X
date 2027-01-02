#!/usr/bin/env python3
"""Build the modded ISO, and a patch that can be shared, from your own copy of the game.

The original ISO is only read, never written.
"""
import argparse
import hashlib
import json
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import board
import chest
import drops
import events
import materials
import options
import vcdiff
import village_board
import weakness
from gamedata import LARGE, GameData
from gamefiles import BOOT, EBOOT, ISO_MD5, ROOT, SECTOR, SFO, open_iso

ASM = ROOT / "asm"
OUT = ROOT / "output"
WEB_PATCH = ROOT / "web/public/patch/mhf1x.xdelta"
WEB_VERSION = ROOT / "web/src/data/patch.json"
WEB_LATEST = ROOT / "web/public/patch/latest.json"  # what the MHX apps ask for
WEB_OPTIONS = ROOT / "web/public/patch/options.json"  # the settings, for the patchers
CHANGED = ROOT / "scripts/changed.json"  # see pieces_of
VERSION = (ROOT / "VERSION").read_text().strip()

ELF_BASE = 0x0880326C
ELF_SIZE = 1190128
ELF_HOOKS = {
    0x08872900: 0x0E21D371, 0x0889E0A0: 0x0E22C1ED, 0x0889E214: 0x0E22C1ED, 0x0889E2A8: 0x0E22C1E5, 0x0889E3C4: 0x0E22C1E5,
    0x088586D8: 0x0E22C203, 0x0888D2B8: 0x0E22C1EB,
    0x0888E468: 0x2484DB94, 0x0888E474: 0x24060180,
    0x0888E4B4: 0x24040001, 0x0888E4B8: 0x3C030987, 0x0888E4BC: 0xAC64DBA4, 0x0888E4C0: 0x24040002, 0x0888E4C4: 0x3C030987,
    0x08837F10: 0x0E2095FE, 0x0882561C: 0x0E2095FE, 0x08837C00: 0x0E20CE39, 0x0881D340: 0x0E20CE39, 0x08819A14: 0x0E20DDB7,
    0x088F1FF0: 0x00280158, 0x088F1FF4: 0x00880080, 0x088F1FFC: 0x00480160, 0x088F200C: 0x0046015E, 0x088F2014: 0x00320160,
    0x088EFDC0: 0x00280158, 0x088EFDC4: 0x00880080, 0x088EFDCC: 0x00480160, 0x088EFDDC: 0x0046015E, 0x088EFDE4: 0x00320160,
    0x088F2018: 0x00300158, 0x088EFDB8: 0x00300158,
    0x088032B4: 0x012F4980, 0x0888D30C: 0x0E22C1F7, 0x0888D39C: 0x0E22C1F7, 0x0889E454: 0x0E22C1FF, 0x0889E4D4: 0x0E22C1F9,
    0x08858624: 0x0E22C1E9,
    0x08818C04: 0x54A00003, 0x08818C08: 0x30A2FFFF,
    0x08819858: 0x0E209579, 0x088198B8: 0x0E20671D, 0x08819DF8: 0x0E20719E, 0x08826128: 0x0E209EF2, 0x0881D4A4: 0x0E211952,
    0x08821A90: 0x0E211952, 0x08821AE0: 0x0E63A4B6, 0x08837884: 0x0E210130, 0x0883796C: 0x0E210130,
    0x088384E8: 0x32020020, 0x088384EC: 0x14400004, 0x08837D70: 0x0E63A4B6, 0x08847E74: 0x90820295,
    0x0887F2C8: 0x2C610010, 0x0887F2CC: 0x1020011F, 0x08870BD0: 0x0E210CF3,
    0x088B1100: 0xB3888AD4,
    0x0888C018: 0x0E22C143, 0x0888BF54: 0x0E22C14B, 0x0888C23C: 0x0E22C151, 0x0888C194: 0x0E22C155, 0x0888BBA0: 0x0E22C14D,
    0x08861C84: 0x0E218F00, 0x08862420: 0x0E218F00,
    0x08833C60: 0x0E63A4B6, 0x08839C90: 0x0E63A4B6, 0x08839CC8: 0x0E63A4B6,
    0x08846210: 0x24420001, 0x08846230: 0x24430001, 0x0884629C: 0x304400FF, 0x0889B960: 0x0E2039C9, 0x0889C3D4: 0x0E2039C9,
    0x0889CDE8: 0x0E2039C9, 0x0889D028: 0x0E2039C9, 0x08845230: 0x0E203AD0, 0x08848E74: 0x03E00008,
    0x0887BF4C: 0x3C0100EB, 0x0887BF50: 0x34213488, 0x0887BF54: 0x02212021, 0x0887CD3C: 0x3C0100EB,
    0x0887CD40: 0x34213488, 0x0887CD44: 0x0E2063D0, 0x0887CD48: 0x02012021, 0x0883B5A0: 0x24420780,
    0x0883C810: 0x94430780, 0x08847CEC: 0x26230780, 0x08847CF0: 0x26290780, 0x08847D6C: 0x26230780,
    0x0884D338: 0x94E30780, 0x0884D340: 0x24E60780, 0x0884D344: 0x84E40782, 0x0884D354: 0x24E50782,
    0x0884D36C: 0xA4E00782, 0x0884D804: 0x94420780, 0x0884D84C: 0x84420782, 0x0884D8E0: 0x94A30780,
    0x0884D8F4: 0x84A30782, 0x0884D9A8: 0x94830780, 0x0884D9B4: 0x84830782,
    0x0882CF08: 0x0E20B3B3, 0x0885A864: 0x0E211952, 0x08816218: 0x24030003, 0x0881621C: 0xA2030014,
    0x08816038: 0x3C023F5F, 0x0881603C: 0x344249F5, 0x088161D4: 0x3C023F5F, 0x088161D8: 0x344249F5,
    0x088162E8: 0x3C023F5F, 0x088162EC: 0x344249F5, 0x0886AD48: 0x3C023F5F, 0x0886AD4C: 0x3C023F75,
    0x0886AD50: 0x3442BE0B, 0x0886AD5C: 0x344266F3, 0x0886D2D8: 0x3C023F5F, 0x0886D2DC: 0x3C023F75,
    0x0886D2E0: 0x3442BE0B, 0x0886D2EC: 0x344266F3, 0x0881D618: 0x0E207BCD, 0x0881F4B8: 0x0E2064F3, 0x0881FE88: 0x0E2064F3, 0x088285C0: 0x0E21C6D4,
    0x08828968: 0x0E21C6D4, 0x08824760: 0x0E21C6D4, 0x08848DD4: 0x03E00008, 0x0883AE50: 0x8FBF000C, 0x088589F8: 0x0E22C0AD,
    0x08849350: 0x0E21252B, 0x08849464: 0x0E22C0C1, 0x08849374: 0x0E21265E, 0x088499BC: 0,
    0x088493A0: 0x27BDFFF0, 0x088493A4: 0xAFBF000C,
    0x08819B74: 0x0E206C87, 0x0883A884: 0x0E20CE39, 0x0883A8DC: 0x0E210713, 0x0883A960: 0x0E210713, 0x0888D538: 0x0E22C159, 0x08889B68: 0x0E2225DF, 0x0888CDCC: 0x0E20D27C, 0x0888D8B8: 0x0E22C14F,
    0x088F0154: 0x01580010, 0x08839CDC: 0x0E206690, 0x088422D4: 0x0E210901, 0x08863298: 0x0E21151A, 0x088632DC: 0x0E209643, 0x0882B61C: 0x0E20AFD0, 0x0882B790: 0x0E20AE99, 0x0882B830: 0x0E20CE39, 0x0882B88C: 0x0E20D012, 0x088369C4: 0x27BDFFB0, 0x088369C8: 0xAFBF003C, 0x0885D578: 0x0E20D2C8, 0x0885CCC8: 0x0E20D2C8, 0x08844958: 0x0A22654A,
    0x0886B6C8: 0x0E698FF8,
    0x0886B110: 0x926302CB, 0x0886B114: 0x24020003, 0x0886AE14: 0x0E2064E9, 0x0886AE24: 0x2403FB82, 0x0886AE28: 0x2403047E,
    0x088AC150: 0x0E229FCA, 0x08819E9C: 0x0E2075A2, 0x08819598: 0x0E2064F1, 0x088195AC: 0x0E2064F1,
    0x088195B8: 0x0E2064F1, 0x088195C8: 0x0E20B44A, 0x0881D83C: 0x0E211955, 0x0881D88C: 0x0E211955,
}  # address: original instruction
MOD = (0x088C1510, 0x117A0)  # as in game.asm
EVENT_AREA = (0x088B2E80, 0x4070)  # an event quest while the game runs, then code
EXTRA_ROOM = 0x300000  # on the disc, as EXTRA_SIZE in config.asm
REST = (EVENT_AREA[0] + drops.READ, EVENT_AREA[1] - drops.READ)
GIVES = ("townmenugate", "questmenugate")  # functions that give the game something in a register it would otherwise keep: --debug does not watch them
GAPS = [(0x088B6FB4 + 512 * n, 320) for n in range(83)]  # unused codes in the table of letters, as in game.asm
WAY_GAPS = GAPS[33:59]  # empty here: the materials screens write there (WAYS_GAP and MATS_GAP in config.asm)
OVL_ENTRY = 56  # game_sub.ovl in DATA.BIN
OVL_BASE = 0x09A5AB80
OVL_SIZE = 551040
OVL_HOOKS = {0x09A70700: 0x0E69C1C8, 0x09A70874: 0x0E6993A0, 0x09A70890: 0x0E699290, 0x09A71D28: 0x0E69C7B6, 0x09A5C2D8: 0x0E20D012, 0x09A5F220: 0x0E211952, 0x09A5F330: 0x0E211952}
LOBBY_ENTRY = 51  # lobby_task.ovl
LOBBY_BASE = 0x098D4F80
LOBBY_SIZE = 417664
LOBBY_HOOKS = {
    0x09904A04: 0x0E642FEC, 0x0990A1A0: 0x0E212969, 0x0990C098: 0x0E22A0B8,
    0x0992E720: 0x0E21C6D4, 0x09939A58: 0x0048007C,
    0x098D9B34: 0x0E20CAD3, 0x09930B4C: 0x0E20CAD3,
    0x098E8908: 0x0E63CE68, 0x098F46F8: 0x0E21F810,
    0x098E3A3C: 0x3C020892, 0x098E3A40: 0x8C423A8C, 0x098E3A44: 0x804202D3,
    0x098ED838: 0x0E63BCAA, 0x098EE0DC: 0x0E63C766, 0x098EE7E8: 0x0E63BA14, 0x098EE810: 0x0E63BA14, 0x098F24DC: 0x82630069, 0x098F24E0: 0x8FBF002C,
    0x098EDFB0: 0x0E227718, 0x098EDFB4: 0x8C442738, 0x098EE000: 0x0E63BC48, 0x098EE024: 0x2A620003,
    0x098EF190: 0x27BDFFF0, 0x098EF194: 0xAFBF000C, 0x099331E8: 0x00280100, 0x099331EC: 0x00000000,
    0x099331F0: 0x00000024, 0x099331F4: 0x00200110, 0x099331F8: 0x002000C8, 0x099331FC: 0x00000024,
    0x09933200: 0x00210118, 0x09933204: 0x00000000, 0x09933208: 0x00000024, 0x0993320C: 0x00310118,
    0x09933210: 0x00000000, 0x09933214: 0x00000024, 0x09933218: 0x00310194, 0x0993321C: 0x00000000,
    0x09933220: 0x00000024, 0x09933224: 0x00DC0118,
    0x098EB5A0: 0x0E211C6C, 0x098EB1C0: 0x0E220219, 0x099010DC: 0x0E63ABE8,
    0x099049BC: 0x0E642A50, 0x0993A814: 0x09909BC8, 0x0993A818: 0x09909CA4, 0x0993A060: 0x098E8E58,
    0x098E3940: 0x3C020898, 0x098E3944: 0x0E638FBE, 0x098E3A64: 0x3C020898, 0x098E3A68: 0x8C43A6C0, 0x098E3BC0: 0x0E639DB6,
    0x098E2B30: 0x0E21F680,
    0x09925190: 0x0E209643, 0x099252BC: 0x10000015, 0x099252C0: 0x3202FFFF, 0x0992929C: 0x10000013,
    0x099292A0: 0x00000000, 0x099353A0: 0x00000151,
    0x09908E80: 0x0E6384DA, 0x0992AD34: 0x0E203AD0, 0x09925BCC: 0x94420780, 0x09925CC8: 0x84620782,
    0x09925CD0: 0xA4620782, 0x09925CE0: 0x84620782, 0x09925CEC: 0xA4600780, 0x09925FC0: 0x94630780,
    0x09925FE4: 0x84630782, 0x09926008: 0xA4400782, 0x0992601C: 0xA4E00780, 0x09926160: 0x94630780,
    0x0992619C: 0x84620782, 0x099261A4: 0xA4620782, 0x099261B4: 0x84620782, 0x099261C0: 0xA4600780,
    0x09926334: 0x24450780, 0x09926348: 0xA4600780, 0x09926358: 0xA4600782, 0x0992867C: 0x24450780,
    0x099286AC: 0x24640780, 0x099286B4: 0x24450780, 0x099286CC: 0x24440780, 0x09928C28: 0x94640780,
    0x09928DF4: 0x94C90780, 0x09928FC8: 0x94E50780, 0x09928FE8: 0x24E60780, 0x0992900C: 0xA4400782,
    0x09929014: 0x84E20782, 0x0992901C: 0xA4E20782, 0x09929038: 0x84620782, 0x09929044: 0xA4600780,
    0x0992AAB0: 0x26900780, 0x0992AD58: 0x26330780, 0x0992AD94: 0x26220780, 0x0992B564: 0x94430A08,
    0x098FF9BC: 0x0E6401DC, 0x0990169C: 0x0E640928, 0x09901774: 0x0E640CFA,
    0x0992B640: 0x94C50780, 0x0992B678: 0x84C20782, 0x0992B6CC: 0x90700782,
}

TITLE_ENTRY = 47  # option_task.ovl: the Options of the title menu
TITLE_BASE = 0x098D4F80
TITLE_SIZE = 2944
TITLE_HOOKS = {0x098D50FC: 0x3C020898, 0x098D5100: 0x8C43A6B8, 0x098D54AC: 0x0E6355DE}
TASK_ENTRY = 52  # game_task.ovl
TASK_BASE = 0x098D4F80
TASK_SIZE = 1563008
TASK_HOOKS = {
    0x098DC19C: 0x50600014, 0x098DC1A0: 0xAC801108, 0x099D70C0: 0x8442471C, 0x099D70C4: 0x14400009,
    0x099D70C8: 0x00000000, 0x098FA2BC: 0x0E63C542,
    0x098F39BC: 0x0E636E8E, 0x098F50F8: 0x0E6369C0, 0x098F8B90: 0x0E22A46B,
    0x0990BC30: 0x0E643324, 0x09911000: 0x0E2231BD, 0x0990D5E0: 0x0E6356A8,
    0x098D9B30: 0x0E6375A4,
}


def fail(message):
    sys.exit("BUILD FAILED: " + message)


def find_armips(given):
    local = [ROOT / "tools/armips" / name for name in ("armips.exe", "armips")]
    found = given or next((str(p) for p in local if p.is_file()), None) or shutil.which("armips")
    if not found or not shutil.which(found):
        fail("armips not found. Put it in tools/armips/, on the PATH, or pass --armips (see docs/CONTRIBUTING.md)")
    return str(Path(shutil.which(found)).resolve())


def check_source():
    """'li' of an address or of more than 16 bits, and 'li.s', are two instructions: never in a delay slot."""
    text = {path.name: path.read_text("utf-8") for path in sorted(ASM.glob("*.asm"))}
    wide = {name for part in text.values() for name, value in
            re.findall(r"^(\w+)\s+equ\s+0x([0-9A-Fa-f]+)\b", part, re.M) if 0xFFFF < int(value, 16) < 0xFFFF8000}
    for name, part in text.items():
        for slot in re.finditer(r"^\s+(?:j|jal|jr|b\w*)\s.*\n\s+(li(?:\.s)?)\s+\w+, ([^\s;]+).*", part, re.M):
            value = slot[2]
            if (slot[1] == "li.s" or re.match(r"[A-Z]+[a-z]", value) or value in wide
                    or re.match(r"0x[0-9A-Fa-f]{5,}$", value) and 0xFFFF < int(value, 16) < 0xFFFF8000):
                fail("%s: two-instruction li in a delay slot:\n%s" % (name, slot[0]))


def check_original(data, base, size, hooks):
    if len(data) != size:
        fail("unexpected size of a game file")
    for address, word in hooks.items():
        if struct.unpack_from("<I", data, address - base)[0] != word:
            fail("unexpected instruction at 0x%08X" % address)


def check_gaps(elf):
    if any(any(elf[start - ELF_BASE:][:size]) for start, size in GAPS):
        fail("the gaps between the letters are not empty")


def check_changes(original, new, base, hooks, *areas):
    """Only the hooks and the mod's own areas may differ."""
    if len(new) != len(original):
        fail("a patched file changed size")
    for i, (a, b) in enumerate(zip(original, new)):
        address = i + base
        if a != b and address & ~3 not in hooks and not any(start <= address < start + size for start, size in areas):
            fail("unexpected change at 0x%08X" % address)


def watch_hooks(labels, elf, *overlays):
    """For builds with --debug: every call from the game to a function of ours goes through HookEnter (asm/bugs_gate.asm), which sees
    if that changes a register it has to keep. Each call gets a stub in a gap between the letters that is still free."""
    names = {line.split()[1].split(",")[0]: int(line.split()[0], 16) for line in Path(labels).read_text("utf-8").splitlines() if len(line.split()) == 2}
    enter = names["hookenter"]
    modules = [[bytearray(data), base, hooks] for data, base, hooks in
               zip((elf, *overlays), (ELF_BASE, OVL_BASE, LOBBY_BASE, TASK_BASE, TITLE_BASE), (ELF_HOOKS, OVL_HOOKS, LOBBY_HOOKS, TASK_HOOKS, TITLE_HOOKS))]
    new_elf, stubs, gives = modules[0][0], {}, {names[n] for n in GIVES}
    free = [start + at for start, size in GAPS if (start, size) not in WAY_GAPS and not any(elf[start - ELF_BASE:][:size]) for at in range(0, size - 11, 12)]
    for data, base, hooks in modules:
        for address in hooks:
            word, = struct.unpack_from("<I", data, address - base)
            target = word << 2 & 0x0FFFFFFF
            if word >> 26 != 3 or hooks[address] == word or target in gives:
                continue
            if target not in stubs:
                stubs[target] = stub = free.pop(0)
                struct.pack_into("<3I", new_elf, stub - ELF_BASE, 0x3C010000 | target >> 16, 0x08000000 | enter >> 2, 0x34210000 | target & 0xFFFF)
            struct.pack_into("<I", data, address - base, 0x0C000000 | stubs[target] >> 2)
    print("Debug: %d functions of the mod are watched at their calls from the game" % len(stubs))
    return [bytes(data) for data, _, _ in modules]


def assemble(armips, elf, ovl, lobby, task, title, art=b"", art_equs=chest.equs(0, 0), sectors=b"", quests_path="",
             weakness_path="", skills=b"\0\0\0", screens_paths=("", "", "", ""), test_memory=False, debug=False, sos_here=False, quests=b"", village=b"", labels=None):
    """Return patched copies of BOOT.BIN, game_sub.ovl, lobby_task.ovl, game_task.ovl and option_task.ovl, and the code of the materials and online screens
    and of the extra memory."""
    check_source()
    check_original(elf, ELF_BASE, ELF_SIZE, ELF_HOOKS)
    check_original(ovl, OVL_BASE, OVL_SIZE, OVL_HOOKS)
    check_original(lobby, LOBBY_BASE, LOBBY_SIZE, LOBBY_HOOKS)
    check_original(task, TASK_BASE, TASK_SIZE, TASK_HOOKS)
    check_original(title, TITLE_BASE, TITLE_SIZE, TITLE_HOOKS)
    for start, size in (MOD, EVENT_AREA):
        if any(elf[start - ELF_BASE:start - ELF_BASE + size]):
            fail("the area at 0x%08X is not empty" % start)
    with tempfile.TemporaryDirectory() as folder:
        paths = [Path(folder).resolve() / name
                 for name in ("BOOT.BIN", "game_sub.ovl", "lobby_task.ovl", "game_task.ovl", "option_task.ovl")]
        for path, data in zip(paths, (elf, ovl, lobby, task, title)):
            path.write_bytes(data)
        art_path = Path(folder).resolve() / "chest.bin"
        art_path.write_bytes(art)
        sectors_path = Path(folder).resolve() / "sectors.bin"
        sectors_path.write_bytes(sectors)
        skills_path, screens_path, net_path, extra_path = [Path(folder).resolve() / name for name in
                                                           ("skills.bin", "screens.bin", "net.bin", "extra.bin")]
        skills_path.write_bytes(skills)
        board_path = Path(folder).resolve() / "board.bin"
        board_path.write_bytes(quests)
        village_path = Path(folder).resolve() / "village.bin"
        village_path.write_bytes(village)
        numbers = [part for name, value in art_equs.items() for part in ("-equ", name, str(value))]
        r = subprocess.run([armips, "main.asm", "-strequ", "ART_PATH", str(art_path), *numbers,
                            "-strequ", "SECTORS_PATH", str(sectors_path), "-strequ", "QUESTS_PATH", quests_path,
                            "-strequ", "WEAKNESS_PATH", weakness_path,
                            "-strequ", "SKILLS_PATH", str(skills_path), "-equ", "SKILLS_MOST", str(len(skills) // 3),
                            "-strequ", "SCREENS_FILE", str(screens_path), "-strequ", "SCREENS_PATH", screens_paths[0],
                            "-strequ", "MATERIALS_PATH", screens_paths[1],
                            "-strequ", "NET_FILE", str(net_path), "-strequ", "NET_PATH", screens_paths[2],
                            "-strequ", "EXTRA_FILE", str(extra_path), "-strequ", "EXTRA_PATH", screens_paths[3],
                            "-equ", "TEST_MEMORY", str(int(test_memory)), "-equ", "DEBUG_BUILD", str(int(debug)), "-strequ", "BOARD_PATH", str(board_path), "-equ", "BOARD_READ", str(int(bool(quests))), "-strequ", "VILLAGE_PATH", str(village_path), "-equ", "VILLAGE_READ", str(int(bool(village))), "-equ", "TEST_SOS", str(int(sos_here)),
                            "-strequ", "ELF_PATH", str(paths[0]), "-strequ", "OVL_PATH", str(paths[1]),
                            "-strequ", "LOBBY_PATH", str(paths[2]), "-strequ", "TASK_PATH", str(paths[3]), "-strequ", "TITLE_PATH", str(paths[4]),
                            "-strequ", "MOD_VERSION", VERSION,
                            "-strequ", "EVENT_PATH", events.path(), "-equ", "EVENTS", str(len(events.TEXTS)),
                            "-equ", "EVENT_FIRST_ID", str(events.FIRST_ID), "-equ", "EVENT_SIZE", str(events.SIZE),
                            "-equ", "QUEST_READ", str(drops.READ), *(["-sym", str(labels)] if labels else [])],
                           cwd=ASM, capture_output=True, text=True)
        if r.returncode or r.stdout.strip():
            fail("armips: " + (r.stdout + r.stderr).strip())
        new_elf, new_ovl, new_lobby, new_task, new_title = [path.read_bytes() for path in paths]
        screens, net, extra = [path.read_bytes() for path in (screens_path, net_path, extra_path)]
        if debug and labels:
            new_elf, new_ovl, new_lobby, new_task, new_title = watch_hooks(labels, new_elf, new_ovl, new_lobby, new_task, new_title)
    check_changes(elf, new_elf, ELF_BASE, ELF_HOOKS, MOD, REST, *GAPS)
    check_changes(ovl, new_ovl, OVL_BASE, OVL_HOOKS)
    check_changes(lobby, new_lobby, LOBBY_BASE, LOBBY_HOOKS)
    check_changes(task, new_task, TASK_BASE, TASK_HOOKS)
    check_changes(title, new_title, TITLE_BASE, TITLE_HOOKS)
    for name, (start, size) in (("mod", MOD), ("behind the quest", REST)):
        used = len(new_elf[start - ELF_BASE:][:size].rstrip(b"\0"))
        print("Assembled, %s: %d of %d bytes used, %d free" % (name, used, size, size - used))
    if any(any(new_elf[start - ELF_BASE:][:size]) for start, size in WAY_GAPS):
        fail("the gaps for the materials screens are not empty")
    gaps = sum(any(new_elf[start - ELF_BASE:][:size]) for start, size in GAPS)
    print("Assembled, gaps between the letters: %d of %d used, %d bytes each" % (gaps, len(GAPS), GAPS[0][1]))
    print("Assembled, materials screens: %d bytes, read when they are opened" % len(screens))
    print("Assembled, online screen: %d bytes, read when it is opened" % len(net))
    print("Assembled, extra memory: %d bytes, read at the start" % len(extra))
    return new_elf, new_ovl, new_lobby, new_task, new_title, screens, net, extra


def blank(base, size, hooks):
    data = bytearray(size)
    for address, word in hooks.items():
        struct.pack_into("<I", data, address - base, word)
    return bytes(data)


def pieces_of(original, new, offset, changed=frozenset()):
    """Describe new as copies of the unchanged words of original, found at offset in the ISO, and added bytes. Words that any version of
    the mod has changed (their places in the ISO, CHANGED) are never copied: so the patch also fits a game that has the mod already."""
    same_at = lambda i: new[i:i + 4] == original[i:i + 4] and offset + i not in changed
    pieces, i = [], 0
    while i < len(new):
        same, j = same_at(i), i
        while j < len(new) and same_at(j) == same:
            j += 4
        j = min(j, len(new))
        pieces.append(vcdiff.Copy(offset + i, j - i) if same else vcdiff.Add(new[i:j]))
        i = j
    return pieces


def versioned(sfo, version):
    """Return PARAM.SFO with version as its DISC_VERSION. PPSSPP names savestates after it, and a savestate holds the
    program of the version it was made in: with one name for all, it offers them to a game they crash."""
    keys, data, count = struct.unpack_from("<3I", sfo, 8)
    for i in range(count):
        key, _, _, room, at = struct.unpack_from("<HHIII", sfo, 20 + 16 * i)
        if sfo[keys + key:].startswith(b"DISC_VERSION\0"):
            text = version.encode() + b"\0"
            if len(text) > room:
                fail("the version %s is too long for PARAM.SFO" % version)
            new = bytearray(sfo)
            struct.pack_into("<I", new, 20 + 16 * i + 4, len(text))
            new[data + at:data + at + room] = text.ljust(room, b"\0")
            return bytes(new)
    fail("PARAM.SFO has no DISC_VERSION")


def write_checked(iso, offset, data):
    iso.seek(offset)
    iso.write(data)
    iso.seek(offset)
    if iso.read(len(data)) != data:
        fail("write verification failed")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("iso", nargs="?", help="your ULUS-10084 ISO (default: the only .iso in the project folder)")
    ap.add_argument("--out", default="MHF1X_v" + VERSION, help="name of the files made in output/ (default: %(default)s)")
    ap.add_argument("--armips", help="path of the armips assembler")
    ap.add_argument("--check", action="store_true", help="only check that the source assembles; needs no ISO")
    ap.add_argument("--unmodified", action="store_true", help="boot test: the decrypted executable without the mod")
    ap.add_argument("--test-memory", action="store_true", help="a test build that looks after the extra memory; not for the website")
    ap.add_argument("--debug", action="store_true", help="a test build with the table and log of movements (asm/debug.asm); not for the website")
    ap.add_argument("--sos-here", action="store_true", help="a test build that talks to a copy of the SOS service on this computer (port 27480), as if on socom.cc; not for the website")
    a = ap.parse_args()
    if (a.test_memory or a.debug or a.sos_here) and a.out == "MHF1X_v" + VERSION:
        a.out = "MHF1X_debug" if a.debug else "MHF1X_memory_test" if a.test_memory else "MHF1X_sos_test"
    if a.check:
        assemble(find_armips(a.armips), blank(ELF_BASE, ELF_SIZE, ELF_HOOKS), blank(OVL_BASE, OVL_SIZE, OVL_HOOKS),
                 blank(LOBBY_BASE, LOBBY_SIZE, LOBBY_HOOKS), blank(TASK_BASE, TASK_SIZE, TASK_HOOKS), blank(TITLE_BASE, TITLE_SIZE, TITLE_HOOKS), test_memory=a.test_memory, debug=a.debug, sos_here=a.sos_here)
        if events.FOLDER.is_dir():  # not in the repository
            events.block()
        print("OK: the source assembles")
        return

    OUT.mkdir(exist_ok=True)
    source = open_iso(a.iso)
    target, patch = OUT / (a.out + ".iso"), OUT / (a.out + ".xdelta")
    if target.resolve() == source.path.resolve():
        fail("refusing to overwrite the original ISO")
    if source.md5() != ISO_MD5:
        fail("%s is not a clean image of ULUS-10084 v1.01 (MD5 %s)" % (source.path.name, ISO_MD5))
    databin = source.databin()
    elf = source.read(BOOT)
    check_gaps(elf)
    ovl, lobby, task, title = [databin.read(entry) for entry in (OVL_ENTRY, LOBBY_ENTRY, TASK_ENTRY, TITLE_ENTRY)]
    labels = OUT / (a.out + ".sym")
    weak = b"" if a.unmodified else weakness.build(databin, LARGE)
    # Behind the weakness data: room for the screens' code, then where every item comes from
    screens_at = weakness.OFFSET + len(weak) + -len(weak) % SECTOR
    game = None if a.unmodified else GameData(source)
    sources = b"" if a.unmodified else materials.build(game)
    sources_at = screens_at + drops.READ + -drops.READ % SECTOR
    net_at = sources_at + len(sources) + -len(sources) % SECTOR
    extra_at = net_at + drops.READ + -drops.READ % SECTOR
    new_elf, new_ovl, new_lobby, new_task, new_title, screens, net, extra = ((elf, ovl, lobby, task, title, b"", b"", b"") if a.unmodified else
                                             assemble(find_armips(a.armips), elf, ovl, lobby, task, title, *chest.read(databin),
                                                      drops.sectors(databin), drops.path(databin),
                                                      weakness.path(weak), materials.skills(game),
                                                      (materials.path(screens_at, drops.READ),
                                                       materials.path(sources_at, len(sources)),
                                                       materials.path(net_at, drops.READ),
                                                       materials.path(extra_at, EXTRA_ROOM)), a.test_memory, a.debug, a.sos_here, board.build(game), village_board.read(databin),
                                                      labels))
    if not a.unmodified:
        base = int(re.search(r"^EXTRA_START\s+equ\s+(\w+)", (ASM / "config.asm").read_text("utf-8") + (ASM / "game.asm").read_text("utf-8"), re.M)[1], 16)
        names = {line.split()[1].split(",")[0]: int(line.split()[0], 16) for line in labels.read_text("utf-8").splitlines() if len(line.split()) == 2}
        settings = options.read(names, [(ELF_BASE, new_elf), (base, extra)], lambda address: source.find(EBOOT)[0] + address - ELF_BASE)
        if not a.debug:
            labels.unlink()
    if not a.unmodified:
        weak += bytes(screens_at - weakness.OFFSET - len(weak)) + screens
        weak += bytes(sources_at - weakness.OFFSET - len(weak)) + sources
        weak += bytes(net_at - weakness.OFFSET - len(weak)) + net
        weak += bytes(extra_at - weakness.OFFSET - len(weak)) + extra
        if len(extra) > EXTRA_ROOM:
            fail("what is read at the start does not fit its place on the disc")

    # The patched BOOT.BIN takes EBOOT.BIN's place. Zero padding keeps the file size,
    # so no ISO directory entry changes.
    boot_offset, _ = source.find(BOOT)
    eboot_offset, eboot_size = source.find(EBOOT)
    ovl_offset = databin.iso_offset(OVL_ENTRY)
    lobby_offset = databin.iso_offset(LOBBY_ENTRY)
    task_offset = databin.iso_offset(TASK_ENTRY)
    title_offset = databin.iso_offset(TITLE_ENTRY)
    quests = b"" if a.unmodified else events.block()
    assert a.unmodified or events.OFFSET + len(quests) == weakness.OFFSET
    source.f.seek(events.OFFSET)
    if any(source.f.read(len(quests) + len(weak))):
        fail("the place for the event quests and the monsters' drawings is not empty")
    padding = eboot_size - len(new_elf)
    if padding < 0:
        fail("the ELF does not fit in EBOOT.BIN")

    sfo_offset, _ = source.find(SFO)
    sfo = source.read(SFO)
    test = a.test_memory or a.debug or a.sos_here
    new_sfo = sfo if a.unmodified else versioned(sfo, VERSION + "t" * test)

    shutil.copyfile(source.path, target)
    with open(target, "r+b") as iso:
        write_checked(iso, eboot_offset, new_elf + bytes(padding))
        write_checked(iso, events.OFFSET, quests + weak)
        write_checked(iso, lobby_offset, new_lobby)
        write_checked(iso, task_offset, new_task)
        write_checked(iso, title_offset, new_title)
        write_checked(iso, ovl_offset, new_ovl)
        write_checked(iso, sfo_offset, new_sfo)
    print("OK: %s" % target)
    if a.unmodified:
        return

    changed = set(json.loads(CHANGED.read_text()))
    for old, new, offset in ((lobby, new_lobby, lobby_offset), (task, new_task, task_offset), (title, new_title, title_offset), (ovl, new_ovl, ovl_offset), (sfo, new_sfo, sfo_offset)):
        changed |= {offset + i for i in range(0, len(old), 4) if old[i:i + 4] != new[i:i + 4]}
    changes = [(eboot_offset, eboot_size, pieces_of(elf, new_elf, boot_offset) + [vcdiff.Zeros(padding)]),
               (events.OFFSET, len(quests + weak), [vcdiff.Add(quests + weak)]),
               (lobby_offset, len(lobby), pieces_of(lobby, new_lobby, lobby_offset, changed)),
               (task_offset, len(task), pieces_of(task, new_task, task_offset, changed)),
               (title_offset, len(title), pieces_of(title, new_title, title_offset, changed)),
               (ovl_offset, len(ovl), pieces_of(ovl, new_ovl, ovl_offset, changed)),
               (sfo_offset, len(sfo), pieces_of(sfo, new_sfo, sfo_offset, changed))]
    pieces, at = [], 0
    for offset, size, change in sorted(changes, key=lambda change: change[0]):
        assert at <= offset
        pieces += [vcdiff.Copy(at, offset - at)] + change
        at = offset + size
    pieces.append(vcdiff.Copy(at, source.path.stat().st_size - at))
    vcdiff.write(patch, source.f, pieces)
    print("OK: %s (%d bytes)" % (patch, patch.stat().st_size))
    if test:
        return
    WEB_PATCH.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(patch, WEB_PATCH)
    WEB_VERSION.write_text(json.dumps({"version": VERSION, "size": patch.stat().st_size}) + "\n", newline="\n")
    WEB_LATEST.write_text(json.dumps({"version": VERSION, "size": patch.stat().st_size, "sha256": hashlib.sha256(patch.read_bytes()).hexdigest()}) + "\n", newline="\n")
    options.write(WEB_OPTIONS, VERSION, settings)
    CHANGED.write_text(json.dumps(sorted(changed)) + "\n", newline="\n")
    print("OK: %s" % WEB_PATCH)


if __name__ == "__main__":
    main()
