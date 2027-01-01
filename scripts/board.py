"""The quests that can be played with others, for the quest board of all halls (asm/board.asm), from the player's own disc."""
import struct
from textwrap import wrap

import events
from gamedata import NAMES, PLACES, parse_quest

GOAL, PREY = 30, 32     # letters in a line of the screen
SMALL = {3, 4, 5, 9, 10, 12, 13, 16, 18, 19, 23, 24, 25, 29, 30, 34, 35, 48}


def rank(ident, stars):
    if ident >= events.FIRST_ID:
        return 3
    return 4 if ident // 1000 == 4 else 0 if stars < 4 else 1 if stars < 6 else 2


def build(game):
    """u32 count; per quest u16 ID, u8 stars, u8 rank, u32 where its name, goal, place and monsters are; then these texts."""
    found = {q["id"]: q for q in game.quests() if q["id"] < 10000}
    block = events.block()
    for n in range(len(events.TEXTS)):
        quest = parse_quest(block[n * events.SIZE:][:events.SIZE])
        found[quest["id"]] = quest
    at, texts, rows = {}, bytearray(), []
    start = 4 + 20 * len(found)

    def put(text):
        if text not in at:
            at[text] = start + len(texts)
            texts.extend(text.encode("cp932") + b"\0")
        return at[text]
    for ident, q in sorted(found.items()):
        prey = [NAMES[m[0]] for m in q["large"] if m[0] not in SMALL and m[1]]
        prey = ", ".join(dict.fromkeys(prey))
        rows.append(struct.pack("<H2B4I", ident, q["stars"], rank(ident, q["stars"]), put(" ".join(q["title"].split())),
                                put("\n".join(wrap(" ".join(q["goal"].split()), GOAL))), put(PLACES[q["place"]]),
                                put("\n".join(wrap(prey, PREY)[:3]))))
    return struct.pack("<I", len(rows)) + b"".join(rows) + texts
