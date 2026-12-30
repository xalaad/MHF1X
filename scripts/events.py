"""The 19 event quests of the Japanese version, with English texts, as one block for the ISO.

quests/<ID>.bin is a quest as it was downloaded. The English text goes behind its data and the
quest's text pointers are moved to it; nothing else in it changes.
"""
import struct
import sys
from pathlib import Path

FOLDER = Path(__file__).resolve().parent.parent / "quests"
FIRST_ID = 60001
SIZE = 0x3800  # room per quest, whole sectors
OFFSET = 0x1760000  # in the ISO: a gap of zeros between two files
MAX_WIDTH, MAX_LINES = 28, 7  # what the game's own quests keep to

FAIL = "Reward Zero\nTime Over"
FORT = "If the fort is destroyed:\nReward Zero, Time Over"

# Title, goal, how it fails, details
TEXTS = [
    ("Chase the Phantom Beast!", "Slay the Kirin", FAIL,
     "Requestor: Town Guard\nNobody believes me, but I\nsaw it! A phantom beast,\nwrapped in pale light!\nHunt it and a great treasure\nis yours! I need someone\nskilled to look into it!"),
    ("Hold Back the Giant Dragon!", "Slay Lao-Shan Lung", FORT,
     "Requestor: Fort Commander\nLao-Shan Lung is marching on\nour fort! If we don't stop\nit, the damage will be\nterrible. Use all the fort's\nweapons and bring it down!"),
    ("The Mountain of Rock", "Slay Lao-Shan Lung", FORT,
     "Requestor: Fort Commander\nA giant dragon of a color I\nhave never seen is marching\non our fort! We must stop\nit here! Use all the fort's\nweapons and bring it down!"),
    ("Legend of the Black Dragon", "Slay the Fatalis", FAIL,
     "Requestor: Castle Commander\nThe legendary black dragon\nFatalis is here! There won't\nbe a second chance. If you\ncan't slay it now, the\ncastle falls. Give it your\nall!"),
    ("The Coming of Calamity", "Slay the Fatalis", FAIL,
     "Requestor: Guild Master\nHow dreadful... The black\ndragon Fatalis hides near\nthe crater of the volcano,\ngroaning as it gathers its\nstrength. Stop this omen\nof evil!"),
    ("The Wrath of Calamity", "Slay the Fatalis", FAIL,
     "Requestor: Guild Master\nA calamity far beyond the\nlegends... The black\ndragon's rage is more than\nwe ever imagined! Quell it\nbefore the tragedy spreads!"),
    ("The Phantom Kut-Ku", "Slay the Yian Kut-Ku", FAIL,
     "Requestor: Hunter's Guild\nA Kut-Ku like no other was\nseen in the jungle! All\nhunters, please hurry there\nand find out the truth!"),
    ("The Raging Yian Garuga", "Slay the Yian Garuga", FAIL,
     "Requestor: Cross-Scarred Man\nA wyvern with the same scar\nas mine is around here. I\ncan't fight any more. Will\nyou hunt it for me? I'll\npay you, of course. I'm\ncounting on you!"),
    ("Hot Wind and Lightning", "Slay 2 Kirin", FAIL,
     "Requestor: Volcano Miners\nWe're no liars! Something's\nwrong near the crater! That\nmuch lightning isn't normal!\nIsn't it the work of what\nyou hunters call a phantom\nbeast?"),
    ("Two-Colored Horns: Arena", "Slay 2 Diablos", FAIL,
     "Requestor: Arena Owner\nThe arena is where hunters\nshow their skill! Black\nhorns and sand-colored\nhorns: if you can face both\nwithout fear, show us\neverything you've got!"),
    ("Rulers of Heaven and Earth", "Slay the\nRathalos and Rathian", FAIL,
     "Requestor: Guild Executive\nA quest to celebrate the\nmobile game Monster Hunter\ni! A pair of wyverns came\nto the hills close by. For\nthe honor of the Guild, take\nthis hunt!"),
    ("A Day in the Sand", "How many Cephalos can you\nslay before time runs out?", "Slay fewer than five:\nReward Zero, Time Over",
     "Requestor: Hunter's Guild\nPlease slay as many of a\nhuge pack of Cephalos as you\ncan. The reward depends on\nhow many you slay."),
    ("BBQ Party: The Rematch!", "How many steaks can you make\nbefore time runs out?", "Reward Zero",
     "Requestor: Guild Boss & Girl\nThe BBQ party is back! Roast\nall the Well-Done Steaks you\ncan in time. The more you\nbring, the bigger the\nreward!"),
    ("Treasure Hunting Time!", "Deliver the Paw Pass Ticket", FAIL,
     "Requestor: Treasure Hunter\nThey say a treasure sleeps\nin the rocks here, but a\nRathalos keeps us from\nsearching. Hunters, get rid\nof that hateful Rathalos\nfirst!"),
    ("Famitsu: Kut-Ku Marathon!", "Survive until Time Over or\nDeliver the Paw Pass Ticket", "Slay fewer than two:\nReward Zero, Time Over",
     "Requestor: Famitsu MHP Team\nWanted: hunters tough enough\nto slay Kut-Ku after Kut-Ku.\nIf it gets too hard, you may\nstop there. Slay plenty and\nwe'll give you a fine\nticket!"),
    ("Dengeki Festival Returns!", "Survive until Time Over or\nDeliver the Paw Pass Ticket", "Slay fewer than two:\nReward Zero, Time Over",
     "Requestor: Polytan, Dengeki\nA new challenge from\nPolytan!? Only those who do\nnot fear wyvern after wyvern\nmay own that hammer, now\nmore powerful than ever!"),
    ("Famitsu: Twin Azure Wyverns", "Slay 2 Rathalos", FAIL,
     "Requestor: Famitsu MHP Team\nIf you can hold your own\nagainst two azure Rathalos,\nwhy not try this fight? You\nmay also come just for the\nthrill. Have an exciting\ntime!"),
    ("The Kut-Ku Festival!", "How many Kut-Ku can you\nslay before time runs out?", "Slay fewer than two:\nReward Zero, Time Over",
     "Requestor: Famitsu MHP Team\nA most unusual festival\nbegins! Test your strength\non one small Kut-Ku after\nanother. A strange and\nwonderful time awaits you!"),
    ("Heaven and Earth Gone Mad", "Slay the\nRathalos and Rathian", FAIL,
     "Requestor: Guild Manager\nAll hunters who long to meet\nstronger foes! Show your\npride before the power of\nnoble gold and silver! Who\nfinishes this quest is a\ntrue hunter!"),
]


def translate(data, quest_id, texts):
    word = lambda o: struct.unpack_from("<I", data, o)[0]
    header = word(0)
    if struct.unpack_from("<H", data, header + 0x1E)[0] != quest_id:
        sys.exit("quests/%d.bin has another quest's ID" % quest_id)
    for text, lines in zip(texts, (1, 2, 2, MAX_LINES)):
        rows = text.split("\n")
        if len(rows) > lines or max(map(len, rows)) > MAX_WIDTH:
            sys.exit("quest %d: this text is too long for its box:\n%s" % (quest_id, text))
    out = bytearray(data)
    out += bytes(-len(out) % 4)
    offsets = []
    for text in texts:
        offsets.append(len(out))
        out += text.encode("ascii") + b"\0"
    out += bytes(-len(out) % 4)
    table, languages = len(out), word(header + 0x18)
    out += struct.pack("<4I", *offsets)
    old = word(languages)
    n = 0
    while word(languages + 4 * n) == old:  # every language shares one set of texts
        struct.pack_into("<I", out, languages + 4 * n, table)
        n += 1
    if len(out) > SIZE:
        sys.exit("quest %d is too large" % quest_id)
    return bytes(out) + bytes(SIZE - len(out))


def block():
    quests = []
    for i, texts in enumerate(TEXTS):
        quests.append(translate((FOLDER / ("%d.bin" % (FIRST_ID + i))).read_bytes(), FIRST_ID + i, texts))
    return b"".join(quests)


def path():
    """The block as a file name the PSP can open."""
    return "disc0:/sce_lbn0x%X_size0x%X" % (OFFSET // 2048, len(TEXTS) * SIZE)
