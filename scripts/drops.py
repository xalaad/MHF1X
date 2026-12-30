"""Where the quests' files are on the disc, for the in-game drop list (asm/drops.asm)."""
import struct

from gamedata import HEADER, QUESTS
from gamefiles import SECTOR

READ = 0x3B00  # what the mod reads of a quest. asm/farm_menu.asm is right behind it in memory


def sectors(databin):
    """For each quest: u16 ID, u16 sector from the first quest's."""
    first, found = databin.starts[QUESTS[0]], {}
    for entry in QUESTS:
        data = databin.read(entry)
        ident = struct.unpack_from("<H", data, HEADER + 0x1E)[0]
        if struct.unpack_from("<I", data)[0] == HEADER and len(data) > 0x200:
            assert len(data.rstrip(b"\0")) <= READ, "quest %d is too long" % ident
            found.setdefault(ident, databin.starts[entry] - first)
    return b"".join(struct.pack("<2H", *pair) for pair in sorted(found.items()))


def path(databin):
    """All of them, and a bit more so that the last can be read like the others, as one file."""
    first = databin.iso_offset(QUESTS[0])
    size = databin.iso_offset(QUESTS[-1]) + READ - first
    return "disc0:/sce_lbn0x%X_size0x%X" % (first // SECTOR, size)
