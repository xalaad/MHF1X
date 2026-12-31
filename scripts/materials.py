"""Where every item comes from, and the list of skills, for the materials screens (asm/screens.asm).

On the disc: u16 per item and one more, where its rows start, in units of 4 bytes; then per item a u8 number
of rows, and each row as a u8 chance in percent (0 = none to show) and a text with a zero at its end.
"""
import re
import struct
from collections import defaultdict

from export_data import Export
from gamedata import ITEM_COUNT, SKILL_TEXT, SKILLS, NOTHING
from gamefiles import SECTOR

WIDTH = 80          # letters in a row at most. Those that don't fit on the screen scroll there
ROWS = 44           # per item, the best ones
SIZE = 2048         # room in memory for the rows of an item
LEVELS = {"low": "Low", "middle": "Mid", "high": "High", "training": "Training", "special": "Special",
          "tutorial": "Tutorial"}
SHORT = {"Yian Kut-Ku": "Kut-Ku", "Lao-Shan Lung": "Lao-Shan", "Blue Yian Kut-Ku": "Blue Kut-Ku",
         "Azure Lao-Shan Lung": "Azure Lao-Shan", "Forest and Hills": "Hills"}
KINDS = {"gathering": "Gather", "mining": "Mine", "bug catching": "Bugs"}
FISH, FISH_SIZE, FISH_KINDS = 0x09ADC820, 20, 31
NO_ROWS = "A gift, the shop or the farm"


def short(name):
    return SHORT.get(name, name)


def levels(found):
    """"Low, High", from the sources' levels. Training and the like only if there is nothing else."""
    order = [LEVELS[k] for k in LEVELS if k in found]
    ranks = [k for k in order if k in ("Low", "Mid", "High")]
    return "any" if len(ranks) == 3 else "/".join(ranks or order)


def deed(condition):
    """What a quest's reward asks for besides finishing it, if any monster will do; or None."""
    for form, text in ((r"Any part broken", "any break"), (r"(\d+) or more slain", "%s+ slain"), (r"(\d+) slain", "%s slain"),
                       (r"(\d+) or more delivered", "%s+ delivered"), (r"(\d+) to \d+ delivered", "%s delivered"),
                       (r"(\d+) points or more", "%s points"), (r"Its health fell to (\d+) .*", "HP %s")):
        found = re.fullmatch(form, condition)
        if found:
            return text % found.groups()
    return None


class Sources:
    def __init__(self, game):
        self.game, export = game, Export(game)
        export.monsters()
        self.sources = export.sources
        self.quests = {q["id"]: q for q in export.quests}
        export.gathering()                  # adds the gathering points to the sources
        self.places = defaultdict(set)      # drop table: (kind, map, area, level)
        for quest in export.quests:
            for area in quest["gathering"]:
                for point in area["points"]:
                    self.places[point["table"]].add(
                        (point["kind"], quest["location"], area["area"], quest["drop_level"]))
        self.combinations = defaultdict(list)
        for mix in export.combinations():
            if mix["result"] not in mix["items"]:
                self.combinations[mix["result"]].append(" + ".join(mix["items"]))
        self.fish = {game.at(FISH + FISH_SIZE * i, "H")[0] for i in range(FISH_KINDS)}

    def rows(self, item):
        """[(chance, text)]"""
        carves, breaks, quests, gathers = defaultdict(set), defaultdict(set), {}, defaultdict(set)
        added = defaultdict(float)          # an item can be in one table more than once: its chances add up
        for s in self.sources[item]:
            if s["from"] == "carve":
                added["carve", s["monster"], s["part"], s["drop_level"], s["count"]] += s["chance"]
            elif s["from"] == "gathering":
                added["gather", s["table"]] += s["chance"]
            else:
                added["quest", s["quest_id"], s["condition"], s["count"]] += s["chance"]
        for (kind, *what), chance in added.items():
            if kind == "carve":
                carves[what[0], what[1], chance].add(what[2])
            elif kind == "gather":
                for place in self.places[what[0]]:
                    gathers[place[:3] + (chance,)].add(place[3])
            elif what[1] == "Quest completed":
                quests[what[0], chance, ""] = 0
            elif deed(what[1]):
                quests[what[0], chance, deed(what[1])] = 0
            else:
                breaks[what[1], chance].add(self.quests[what[0]]["drop_level"])
        out = []
        for (monster, part, chance), found in carves.items():
            where = {"Body": "", "Tail": " tail", "Fallen shell": " shell"}.get(part, "")
            out.append((0, chance, "Carve %s%s (%s)" % (short(monster), where, levels(found))))
        for (condition, chance), found in breaks.items():
            text = condition
            for long, brief in SHORT.items():
                text = text.replace(long, brief)
            text = text.replace(": left shoulder", ": L. shoulder").replace(": right shoulder", ": R. shoulder")
            out.append((0, chance, "%s (%s)" % (text, levels(found))))
        for (kind, place, area, chance), found in gathers.items():
            spot = "camp" if area == 0 else "area %d" % area
            out.append((1, chance, "%s: %s, %s (%s)" % (KINDS[kind], short(place), spot, levels(found))))
        for quest, chance, asked in quests:
            q = self.quests[quest]
            end = ": " + asked if asked else ""
            out.append((2, chance, "%s* %s%s" % (q["stars"], q["title"], end)))
        # An ordinary place first when two are as good
        out.sort(key=lambda r: (-round(r[1]), r[0], r[2]))
        found, seen = [], set()
        for _, chance, text in out:
            if "(Training)" in text or "(Tutorial)" in text or "(Special)" in text:
                if len(out) > 1:
                    continue
            if text not in seen:
                seen.add(text)
                found.append((min(max(round(chance), 1), 100), text))
        extra = [(0, "Combine " + mix) for mix in self.combinations[self.game.item(item)]]
        extra += [(0, "Fishing")] if item in self.fish else []
        found = (extra + found)[:ROWS] or [(0, NO_ROWS)]
        assert all(len(text) <= WIDTH for _, text in found)
        return found


def build(game):
    sources, index, data = Sources(game), [], b""
    base = 2 * (ITEM_COUNT + 1)
    base += -base % 4
    for item in range(ITEM_COUNT):
        index.append((base + len(data)) // 4)
        rows = sources.rows(item) if item and game.item(item) else []
        one = bytes([len(rows)]) + b"".join(bytes([c]) + t.encode("ascii", "replace") + b"\0" for c, t in rows)
        one += bytes(-len(one) % 4)
        assert len(one) <= SIZE, "item %d has too many rows" % item
        data += one
    index.append((base + len(data)) // 4)
    assert index[-1] < 0x10000
    out = struct.pack("<%dH" % len(index), *index)
    return out + bytes(base - len(out)) + data


def skills(game):
    """The skills to choose from, by name: u8 tree, points, skill."""
    found, o = [], SKILLS
    while game.at(o, "H")[0] != NOTHING:
        tree, last = game.at(o, "H")[0], 0
        for k in range(3, 6):
            points, skill = game.at(o + 2 + 2 * k, "bB")
            if skill and skill != last:
                found.append((game.text(0, SKILL_TEXT + skill), points, tree, skill))
            last = skill
        o += 16
    return b"".join(bytes([tree, points, skill]) for _, points, tree, skill in sorted(found))


def path(offset, size):
    return "disc0:/sce_lbn0x%X_size0x%X" % (offset // SECTOR, size)
