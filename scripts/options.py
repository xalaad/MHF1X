"""The mod's settings as the patchers show them (web/public/patch/options.json), read from the tables of the built game, so that nothing
is written down twice. The patchers of the website and of MHX can write other values on the disc, in the block at "at":

    SETS MH1X, a byte per setting (room for 60, 255 = there is none), a stamp of 4 bytes

With a stamp that is not 0 the game leaves a settings file from before, which has another one, alone (LoadSettings in asm/settings.asm).
The stamp is made of the 60 bytes (FNV-1a), so the same choices have the same one.
"""
import json
import re
import struct

ROOM = 60
SIGN = b"SETSMH1X"
BUTTONS = ("O", "X", "Triangle", "Square", "L", "R")  # ~B00 and so on in the texts


def read(names, memory, offset):
    """names: the labels; memory: [(address, bytes)]; offset: of an address on the disc."""
    def at(address, size):
        for base, data in memory:
            if base <= address and address + size <= base + len(data):
                return data[address - base:][:size]
        raise ValueError("nothing at 0x%08X" % address)

    def text(address):
        data = b""
        while (byte := at(address + len(data), 1)) != b"\0":
            data += byte
        said = re.sub(r"~B0(\d)", lambda b: BUTTONS[int(b[1])], data.decode("ascii").replace("\n", " "))
        return said[:1].upper() + said[1:]

    words = lambda address, count: struct.unpack("<%dI" % count, at(address, 4 * count))
    block = names["settingssign"]
    assert at(block, 8) == SIGN and at(block + 8 + ROOM, 4) == bytes(4)
    values = at(block + 8, ROOM)
    groups = []
    for group in range(names["groups"], names["grouplast"] + 1, 12):
        name, about, place = words(group, 3)
        settings = []
        for number in at(names["settingorder"] + (place & 0xFFFF), place >> 16):
            title, hint, options, last = words(names["settings"] + 16 * number, 4)
            if last >> 16:
                continue                # it is in the hunter's save, not in the block
            settings.append({"id": number, "name": text(title), "help": text(hint),
                             "options": [text(o) for o in words(options, last & 0xFFFF)], "value": values[number]})
        groups.append({"name": text(name), "about": text(about), "settings": settings})
    return {"at": offset(block), "values": list(values), "groups": groups}


def write(path, version, options):
    path.write_text(json.dumps({"version": version, **options}, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n")
