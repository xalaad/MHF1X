"""Quests, rewards, monster drops, items, weapons, armor and skills, read from the game's own tables.

Used by export_data.py (the JSON files) and drops.py (the in-game drop list). docs/SPEC.md, section 4,
says which code each table was found in.
"""
import struct

from gamefiles import BOOT

BOOT_BASE = 0x0880326C          # RAM address of BOOT.BIN's first byte
SUB_ENTRY, SUB_BASE = 56, 0x09A5AB80
TEXT_ENTRY = 3
QUESTS = range(4674, 4928)
HEADER = 0x3C
ROOMS = 90

ITEMS = 0x0890B454              # 20 bytes each
RECIPES, RECIPE_INDEX, ITEM_COUNT = 0x0890E898, 0x0890EC78, 670
MELEE, RANGED = 0x088FE19C, 0x089003E8  # 20 bytes each
CLASS_OF_MODEL = 0x0890A074
SHARPNESS = 0x0890A6D0
SHARP_LEAST, SHARP_STEP, SHARP_MOST = 150, 50, 400  # overlay 52, 0xA7B8: least + step * level; Sharpness +1 is a step more
UPGRADES = 0x088FB874           # per melee weapon: 3 x (item, count), 5 weapons it can become
CREATE_WEAPON, CREATE_ARMOR = 0x088FA44C, 0x088F2604
ARMOR = {"head": (0x08900B68, 7, 1), "chest": (0x08902BE4, 9, 2), "arms": (0x08904ABC, 11, 3),
         "waist": (0x089068EC, 13, 4), "legs": (0x089084B4, 15, 0)}  # table, text section, kind
SKILLS = 0x0891DAC0             # 16 bytes: tree, then pairs of points and skill
TREE_TEXT, SKILL_TEXT = 951, 752
SLOTS = 0x089129F8              # pointers: chance in 32 of each further reward
DROPS, CARVES = 0x09ACD5B0, 0x09ACF0F8
DROP_TABLES, MONSTERS = 672, 51
MAP_ROOMS = 0x09ACF970          # per place: how many areas, pointer to their rooms; the first is the camp
NOTHING = 0xFFFF
TOWN_ENTRY = 51                 # the overlay of the town
STOCKS = 0x60E88, 0x61A0C  # in it: what the shops sell at each time, u32 items, 0xFFFF after each stock

LEVELS = ("low", "middle", "high", "training", "tutorial", "special")
PLACES = {1: "Fortress", 2: "Forest and Hills", 3: "Desert", 4: "Swamp", 5: "Volcano", 6: "Jungle",
          7: "Castle Schrade", 8: "Battleground", 9: "Great Arena", 10: "Arena"}
CLASSES = ("Great Sword", "Heavy Bowgun", "Hammer", "Lance", "Sword and Shield", "Light Bowgun", "Dual Blades")
GATHER_KINDS = {0: "gathering", 3: "mining", 4: "bug catching"}
COLOURS = ("red", "orange", "yellow", "green", "blue", "white")

NAMES = {
    1: "Rathian", 2: "Fatalis", 3: "Kelbi", 4: "Mosswine", 5: "Bullfango", 6: "Yian Kut-Ku", 7: "Lao-Shan Lung",
    8: "Cephadrome", 9: "Felyne", 10: "Veggie Elder", 11: "Rathalos", 12: "Aptonoth", 13: "Genprey",
    14: "Diablos", 15: "Khezu", 16: "Velociprey", 17: "Gravios", 18: "Felyne", 19: "Vespoid", 20: "Gypceros",
    21: "Plesioth", 22: "Basarios", 23: "Melynx", 24: "Hornetaur", 25: "Apceros", 26: "Monoblos",
    27: "Velocidrome", 28: "Gendrome", 29: "Rock", 30: "Ioprey", 31: "Iodrome", 33: "Kirin", 34: "Cephalos",
    35: "White Velociprey", 36: "Crimson Fatalis", 37: "Pink Rathian", 38: "Blue Yian Kut-Ku", 39: "Purple Gypceros",
    40: "Yian Garuga", 41: "Silver Rathalos", 42: "Gold Rathian", 43: "Black Diablos", 44: "White Monoblos",
    45: "Red Khezu", 46: "Green Plesioth", 47: "Black Gravios", 48: "Item thief", 49: "Azure Rathalos",
    50: "Azure Lao-Shan Lung"}
LARGE = {1, 2, 6, 7, 8, 11, 14, 15, 17, 20, 21, 22, 26, 27, 28, 31, 33, *range(36, 48), 49, 50}

# Lao-Shan Lung and Fatalis are carved at places of their own, with the tables in the game's code.
PLACED_CARVES = {
    7: ("Body, 3 places", 3, (447, 487, 559, 525)), 50: ("Body, 3 places", 3, (447, 559, 609, 525)),
    2: ("Body, 3 places", 3, (442, 482, 554, 520)), 36: ("Body, 3 places", 3, (442, 482, 587, 520))}
FALLEN_SHELL = {7: (610, 611, 612, 614), 50: (610, 612, 613, 614)}

# Reward tables that need a broken part: the bit in the quest, set by the monster
BREAKS = {
    0x02: "Rathian: head broken", 0x03: "Rathian: wings broken", 0x04: "Rathalos: head broken",
    0x05: "Rathalos: wings broken", 0x06: "Gravios: chest broken", 0x07: "Basarios: chest broken",
    0x24: "Fatalis: head broken 3 times", 0x25: "Fatalis: head broken twice", 0x26: "Fatalis: head broken",
    0x27: "Fatalis: wing broken", 0x28: "Fatalis: chest broken",
    0x10: "Lao-Shan Lung: head broken", 0x11: "Lao-Shan Lung: head broken twice", 0x12: "Lao-Shan Lung: back broken",
    0x13: "Lao-Shan Lung: left shoulder broken", 0x14: "Lao-Shan Lung: right shoulder broken",
    0x29: "Yian Garuga: left wing broken", 0x2A: "Yian Garuga: right wing broken",
    0x2B: "Yian Garuga: head broken", 0x2C: "Yian Garuga: head broken twice", 0x2D: "Yian Garuga: back broken"}


class GameData:
    def __init__(self, iso):
        self.bin = iso.databin()
        self.boot = iso.read(BOOT)
        self.sub = self.bin.read(SUB_ENTRY)
        self.texts = self.bin.read(TEXT_ENTRY)

    def at(self, address, form):
        data, base = (self.sub, SUB_BASE) if address >= SUB_BASE else (self.boot, BOOT_BASE)
        return struct.unpack_from("<" + form, data, address - base)

    def text(self, section, n):
        start = struct.unpack_from("<I", self.texts, 4 * (section + 2))[0]
        o = struct.unpack_from("<I", self.texts, start + 4 * n)[0]
        return "" if o == 0xFFFFFFFF else string(self.texts, start + o)

    def sold(self):
        """The items that a shop sells at any time."""
        start, end = STOCKS
        words = struct.unpack_from("<%dI" % ((end - start) // 4), self.bin.read(TOWN_ENTRY), start)
        return {n for n in words if n and n != NOTHING}

    def item(self, n):
        return None if n in (0, NOTHING) else self.text(1, n).strip()

    # Drops

    def drop_table(self, n):
        """[(chance in %, item)], as the game rolls it: one item per carve."""
        rows, o = [], self.at(DROPS + 4 * n, "I")[0]
        while self.at(o, "H")[0] != 0xFFFF:
            rows.append(self.at(o, "2H"))
            o += 4
        return rows

    def rooms(self, place):
        """The rooms of a map: the camp, area 1, area 2..."""
        count, rooms = self.at(MAP_ROOMS + 8 * place, "2I")
        return self.at(rooms, "%dB" % count)

    def carves(self, monster, level):
        """[(part, carves, drop table)] of a monster at a quest's drop level."""
        if monster in PLACED_CARVES:
            if level > 3:
                return []
            part, count, tables = PLACED_CARVES[monster]
            out = [(part, count, tables[level])]
            if monster in FALLEN_SHELL:
                out.append(("Fallen shell", None, FALLEN_SHELL[monster][level]))
            return out
        starts = self.at(CARVES, "6I")
        row = starts[level] + 4 * monster
        end = min([s for s in starts if s > starts[level]], default=CARVES)
        if row >= end:
            return []
        p = self.at(row, "I")[0]
        if not p:
            return []
        out = [("Body",) + self.at(p, "2H")[::-1]]
        rows = [self.at(o, "I")[0] for o in range(starts[level], end, 4)]
        if monster in LARGE and min([r for r in rows if r > p], default=starts[level]) - p >= 24:
            out.append(("Tail",) + self.at(p + 12, "2H")[::-1])
        return out

    # Quests

    def quests(self):
        for entry in QUESTS:
            data = self.bin.read(entry)
            if len(data) > 0x200 and struct.unpack_from("<I", data)[0] == HEADER:
                quest = parse_quest(data)
                if quest:
                    quest["entry"] = entry
                    yield quest

    # Equipment

    def materials(self, address, count):
        rows = [self.at(address + 4 * i, "2H") for i in range(count)]
        return [(item, n) for item, n in rows if item]

    def recipes(self, table):
        """{(kind, id): materials}"""
        out = {}
        while self.at(table, "B")[0] != 0xFF:
            kind, ident = self.at(table, "BxH")
            out[kind, ident] = self.materials(table + 4, 4)
            table += 24
        return out


def string(data, o):
    return data[o:data.index(b"\0", o)].decode("cp932", "replace")


def parse_quest(d):
    word = lambda o: struct.unpack_from("<I", d, o)[0]
    half = lambda o: struct.unpack_from("<H", d, o)[0]
    kind, stars, fee, place = half(HEADER), half(HEADER + 2), word(HEADER + 4), word(HEADER + 20)
    reward, reduction, time = (word(HEADER + 8 + 4 * i) for i in range(3))
    table = word(word(HEADER + 0x18)) if word(HEADER + 0x18) < len(d) else len(d)
    if table + 16 > len(d) or place not in PLACES:
        return None
    title, goal, failure, details = (string(d, word(table + 4 * i)) for i in range(4))
    supplies, o = [], word(8)
    while half(o) and half(o) != 0xFFFF:
        supplies.append((half(o), half(o + 2)))
        o += 4
    rewards, o = [], word(12)
    while half(o) != 0xFFFF:
        rows, p = [], word(o + 4)
        while half(p) != 0xFFFF:
            rows.append(struct.unpack_from("<3H", d, p))
            p += 6
        rewards.append((half(o), rows))
        o += 8
    large = spawns(d, word(word(0x18) + 12))
    small, o = [], word(word(0x14))
    while o + 16 <= len(d) and HEADER < word(o + 12) < len(d) and word(o + 4) == 0:
        small.append((word(o), spawns(d, word(o + 12))))
        o += 16
    gather = {}     # by room, for every map of the game and not only the quest's
    for room in range(ROOMS):
        p, points = word(word(0x20) + 4 * room), []
        while p and struct.unpack_from("<f", d, p)[0] != -1.0:
            points.append((half(p + 16) & 0x7FFF, half(p + 18), half(p + 20)))
            p += 24
        if points:
            gather[room] = points
    return dict(id=half(HEADER + 0x1E), kind=kind, stars=stars, fee=fee, reward=reward, reduction=reduction,
                time=time, place=place, level=d[0x36], title=title, goal=goal, failure=failure, details=details,
                supplies=supplies, rewards=rewards, large=large, small=small, gather=gather)


def spawns(d, o):
    """[(monster, how many, area)]"""
    out = []
    while o + 60 <= len(d) and struct.unpack_from("<I", d, o)[0] not in (0xFFFF, 0xFFFFFFFF):
        monster, count = struct.unpack_from("<2H", d, o)
        area = d[o + 7]
        if not 0 < monster < 64:
            break
        out.append((monster, struct.unpack_from("<H", d, o + 4)[0] & 0xFF, area))
        o += 60
    return out


def reward_condition(flag, monsters=()):
    """When the game gives a reward table, from its check at 0x0885D9C0."""
    if flag == 0x8000:
        return "Quest completed"
    if flag == 1:
        return "Any part broken"
    if flag in BREAKS:
        return BREAKS[flag]
    if 0x0B <= flag <= 0x0F:
        return "Its health fell to %d or less in this quest" % {0x0B: 16000, 0x0C: 12000, 0x0D: 8000}.get(flag, 4000)
    if 0x15 <= flag <= 0x19:
        low, high = ((0, 14), (15, 24), (25, 39), (40, 49), (50, 99))[flag - 0x15]
        return "%d to %d delivered" % (low, high)
    if 0x1A <= flag <= 0x23:
        n = flag - 0x19
        return "%d slain" % n if n < 10 else "10 or more slain"
    if 0x2F <= flag < 0x93:
        return "%d or more slain" % (flag - 0x2F)
    if 0x93 <= flag < 0xF7:
        return "%d or more delivered" % (flag - 0x93)
    if 0xF7 <= flag < 0x10C:
        return "%d or more slain" % (flag - 0xF7)
    if 0x10C <= flag <= 0x119:
        points = (2000, 5000, 10000, 13000, 15000, 20000, 23000, 25000, 30000, 33000, 35000, 37000, 40000, 45000)
        return "%d points or more" % points[flag - 0x10C]
    return "Unknown condition %d" % flag
