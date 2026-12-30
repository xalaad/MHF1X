"""Write the game's quests, rewards, drops, items, weapons, armor and skills as JSON files.

    python scripts/export_data.py [ISO] [--out FOLDER]      (default: dataset/)

The files hold the game's data, so they stay out of the repository.
"""
import argparse
import json
import re
import struct
from collections import defaultdict
from pathlib import Path

import events
from gamedata import *
from gamefiles import ROOT, open_iso
import weakness

UNLIMITED = 255


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("iso", nargs="?")
    parser.add_argument("--out", type=Path, default=ROOT / "dataset")
    args = parser.parse_args()
    game = GameData(open_iso(args.iso))
    export = Export(game)
    files = {"quests": export.quests, "monsters": export.monsters(), "gathering": export.gathering(),
             "items": export.items(), "weapons": export.weapons(), "weapon_paths": export.paths,
             "armor": export.armor(), "skills": export.skills(), "combinations": export.combinations()}
    export.check(files)
    args.out.mkdir(exist_ok=True)
    for name, data in files.items():
        (args.out / (name + ".json")).write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n", "utf-8")
        print("%-18s %5d entries" % (name + ".json", len(data)))
    (args.out / "README.md").write_text(README, "utf-8")


def percent(weight, total):
    value = round(100 * weight / total, 2)
    return int(value) if value == int(value) else value


def cut(colours, points):
    """How long each colour is in a blade with this many points"""
    left, out = points, {}
    for colour, length in colours.items():
        out[colour] = min(length, left)
        left -= out[colour]
    return out


class Export:
    def __init__(self, game):
        self.game = game
        self.weak = weakness.Monsters(game.bin)
        self.sources = defaultdict(list)    # item: where it comes from
        self.quests = self.read_quests()

    def rolls(self, rows, source=None):
        total = sum(r[0] for r in rows)
        out = []
        for weight, item, *count in rows:
            entry = {"item_id": item if item != NOTHING else None, "item": self.game.item(item) or "Nothing",
                     "count": count[0] if count else 1, "chance": percent(weight, total)}
            out.append(entry)
            if source and entry["item"] != "Nothing":
                self.sources[item].append(dict(source, count=entry["count"], chance=entry["chance"]))
        return out

    def read_quests(self):
        found = [(q, False) for q in self.game.quests()]
        block = events.block()
        for o in range(0, len(block), events.SIZE):
            found.append((parse_quest(block[o:o + events.SIZE]), True))
        out, seen = [], set()
        for q, event in found:
            key = json.dumps({k: v for k, v in q.items() if k != "entry"})
            if key in seen:
                continue
            seen.add(key)
            rewards = []
            for flag, rows in q["rewards"]:
                condition = reward_condition(flag)
                rewards.append({"condition": condition, "flag": flag, "rolls": "4 to 10" if flag == 0x8000 else 1,
                                "items": self.rolls(rows, {"from": "quest reward", "quest_id": q["id"],
                                                           "quest": q["title"], "condition": condition})})
            areas = lambda rows: [{"area": a, "monsters": self.groups(s)} for a, s in rows]
            out.append({
                "id": q["id"], "title": q["title"], "event": event, "stars": q["stars"],
                "drop_level": LEVELS[q["level"]], "location": PLACES[q["place"]], "goal": q["goal"].replace("\n", " "),
                "failure": q["failure"], "details": q["details"], "time_minutes": round(q["time"] / 1800, 2),
                "contract_fee": q["fee"], "reward_money": q["reward"], "lost_per_faint": q["reduction"],
                "large_monsters": [{"monster_id": m, "monster": NAMES.get(m, "Unknown %d" % m), "count": n, "area": a}
                                   for m, n, a in q["large"]],
                "small_monsters": areas(q["small"]),
                "supplies": [{"item_id": i, "item": self.game.item(i), "count": n} for i, n in q["supplies"] if i],
                "rewards": rewards,
                "gathering": [{"area": area, "points": [
                    {"kind": GATHER_KINDS[k], "table": t, "uses": None if n == UNLIMITED else n}
                    for t, n, k in q["gather"][room]]}
                    for area, room in enumerate(self.game.rooms(q["place"])) if room in q["gather"]],
                "raw_type": q["kind"]})
        return out

    @staticmethod
    def groups(rows):
        return sorted({NAMES.get(m, "Unknown %d" % m) for m, _, _ in rows})

    def monsters(self):
        met = defaultdict(lambda: defaultdict(set))
        for q in self.quests:
            for m in q["large_monsters"]:
                met[m["monster"]][q["drop_level"]].add(q["id"])
            for area in q["small_monsters"]:
                for m in area["monsters"]:
                    met[m][q["drop_level"]].add(q["id"])
        out = []
        for m in range(1, MONSTERS):
            if m not in NAMES:
                continue
            drops = {}
            for level, label in enumerate(LEVELS):
                parts = []
                for part, count, table in self.game.carves(m, level):
                    source = {"from": "carve", "monster": NAMES[m], "part": part, "drop_level": label}
                    parts.append({"part": part, "carves": count, "table": table,
                                  "items": self.rolls(self.game.drop_table(table), source)})
                if parts:
                    drops[label] = parts
            if drops or met[NAMES[m]]:
                out.append({"id": m, "name": NAMES[m], "large": m in LARGE, "drops": drops,
                            "damage_taken": self.damage_taken(m),
                            "status": self.weak.statuses(m) if m in LARGE else None,
                            "quests": {k: sorted(v) for k, v in met[NAMES[m]].items()}})
        return out

    def damage_taken(self, m):
        """[{state, parts: {part: percent of each kind of damage}}], for the large monsters."""
        if m not in LARGE:
            return None
        states = ("normal", weakness.SECOND.get(m))
        names = self.weak.row_names(m)
        return [{"state": state, "parts": {name: dict(zip(weakness.COLUMNS, row)) for name, row in zip(names, table) if name},
                 "best_element": [weakness.COLUMNS[3 + i] for i in weakness.best_elements(table, names)]}
                for state, table in zip(states, self.weak.hitzones(m))]

    def gathering(self):
        used = defaultdict(set)
        for q in self.quests:
            for area in q["gathering"]:
                for p in area["points"]:
                    used[p["table"]].add((q["location"], q["drop_level"], area["area"]))
        out = []
        for t in range(DROP_TABLES):
            if t not in used:
                continue
            places = [dict(zip(("location", "drop_level", "area"), p)) for p in sorted(used[t])]
            items = self.rolls(self.game.drop_table(t), {"from": "gathering", "table": t})
            out.append({"table": t, "items": items, "places": places})
        return out

    def items(self):
        out = []
        for i in range(1, ITEM_COUNT):
            name = self.game.item(i)
            if not name or name in ("None", "－－－－－－"):
                continue
            rarity, most = self.game.at(ITEMS + 20 * i + 2, "2B")
            buy, sell = self.game.at(ITEMS + 20 * i + 12, "2I")
            out.append({"id": i, "name": name, "description": re.sub(r" ?~C\d\d", " ", self.game.text(2, i).replace("\n", " ")),  # ~C05: the colour
                        "rarity": rarity + 1, "carry": most, "buy": buy, "sell": sell, "sources": self.sources[i]})
        return out

    def costs(self, materials):
        return [{"item_id": i, "item": self.game.item(i), "count": n} for i, n in materials]

    def weapons(self):
        game, out = self.game, []
        create = game.recipes(CREATE_WEAPON)
        names = {i: game.text(3, i).strip() for i in range(440)}
        rows = {i: struct.unpack("<4BIh10B", bytes(game.at(MELEE + 20 * i, "20B"))) for i in range(1, 439)}
        children = {i: [w for w in game.at(UPGRADES + 24 * i + 12, "5H") if w] for i in rows}
        parents = defaultdict(list)
        for i, after in children.items():
            for w in after:
                parents[w].append(i)
        ref = lambda i: {"id": i, "name": names[i]}
        for i, r in rows.items():
            if not names[i]:
                continue
            model, rarity, sharp, level, price, attack, defense, *elements = r
            limits, last = {}, 0
            klass = game.at(CLASS_OF_MODEL + model, "B")[0]
            for colour, end in zip(COLOURS, game.at(game.at(SHARPNESS + 4 * klass, "I")[0] + 12 * sharp, "6h")):
                limits[colour], last = max(end - last, 0), max(end, last)
            longest = SHARP_LEAST + SHARP_STEP * level
            special = dict(zip(("fire", "water", "thunder", "dragon", "poison", "paralysis", "sleep"), elements))
            craft = create.get((5, i))
            upgrade = game.materials(UPGRADES + 24 * i, 3)
            out.append({
                "id": i, "name": names[i], "class": CLASSES[klass], "ranged": False, "rarity": rarity + 1,
                "attack": attack, "defense": defense, "special": {k: v for k, v in special.items() if v},
                "sharpness": cut(limits, longest), "sharpness_plus_1": cut(limits, min(SHARP_MOST, longest + SHARP_STEP)), "price": price, "smithy_price": price // 2,
                "description": game.text(4, i).replace("\n", " "),
                "create": self.costs(craft) if craft is not None else None,
                "upgraded_from": [ref(w) for w in parents[i]],
                "upgrade_materials": self.costs(upgrade) if parents[i] else None,
                "upgrades_to": [ref(w) for w in children[i]]})
        for i in range(1, 96):
            name = game.text(5, i).strip()
            if not name:
                continue
            model, rarity, recoil, reload, price, attack, defense = game.at(RANGED + 20 * i, "4BIhB")
            craft = create.get((6, i))
            out.append({
                "id": i, "name": name, "class": CLASSES[game.at(CLASS_OF_MODEL + model, "B")[0]], "ranged": True,
                "rarity": rarity + 1, "attack": attack, "defense": defense, "recoil_raw": recoil,
                "reload_raw": reload, "ammo_bits": game.at(RANGED + 20 * i + 16, "I")[0], "price": price,
                "smithy_price": price // 2, "description": game.text(6, i).replace("\n", " "),
                "create": self.costs(craft) if craft is not None else None,
                "power_up": [price // 10 * n for n in (2, 3, 8, 15)]})
        self.paths = self.trees(names, children, parents, create)
        return out

    def trees(self, names, children, parents, create):
        """Every way from a weapon that is only bought or created to one with no upgrade."""
        out = []

        def walk(path):
            after = [w for w in children[path[-1]] if w not in path]
            if not after:
                if len(path) > 1:
                    out.append({"class": self.klass(path[0]), "ids": path, "path": [names[i] for i in path]})
            for w in after:
                walk(path + [w])

        for i in children:
            if names[i] and not parents[i]:
                walk([i])
        return out

    def klass(self, i):
        return CLASSES[self.game.at(CLASS_OF_MODEL + self.game.at(MELEE + 20 * i, "B")[0], "B")[0]]

    def armor(self):
        game, out = self.game, []
        create = game.recipes(CREATE_ARMOR)
        for part, (table, section, kind) in ARMOR.items():
            count = min(struct.unpack_from("<I", game.texts, struct.unpack_from("<I", game.texts, 4 * (section + 2))[0])[0]
                        // 4, 298)
            for i in range(1, count):
                name = game.text(section, i).strip()
                if not name or name == "None":
                    continue
                _, _, use, rarity, price, defense = game.at(table + 28 * i, "4BIB")
                res = game.at(table + 28 * i + 9, "4b")
                points = [game.at(table + 28 * i + 16 + 2 * k, "Bb") for k in range(5)]
                craft = create.get((kind, i))
                out.append({
                    "id": i, "part": part, "name": name, "rarity": rarity + 1, "defense": defense,
                    "resistance": dict(zip(("fire", "water", "thunder", "dragon"), res)),
                    "blademaster": bool(use & 4), "gunner": bool(use & 8), "price": price, "smithy_price": price // 2,
                    "skills": [{"tree": game.text(0, TREE_TEXT + t), "points": p} for t, p in points if t],
                    "create": self.costs(craft) if craft is not None else None,
                    "description": game.text(section + 1, i).replace("\n", " ")})
        return out

    def skills(self):
        out, o = [], SKILLS
        while self.game.at(o, "H")[0] != 0xFFFF:
            tree = self.game.at(o, "H")[0]
            pairs = [self.game.at(o + 2 + 2 * k, "bB") for k in range(6)]
            out.append({"tree": self.game.text(0, TREE_TEXT + tree),
                        "skills": [{"points": p, "skill": self.game.text(0, SKILL_TEXT + s)}
                                   for p, s in pairs if s]})
            o += 16
        return out

    def combinations(self):
        out = []
        for low in range(1, ITEM_COUNT):
            count, first = self.game.at(RECIPE_INDEX + 2 * low, "2B")
            for k in range(count):
                other, result = self.game.at(RECIPES + 8 * (first + k), "2h")
                out.append({"items": [self.game.item(low), self.game.item(other)], "result": self.game.item(result),
                            "raw": list(self.game.at(RECIPES + 8 * (first + k) + 4, "4B"))})
        return out

    def check(self, files):
        """The tables have to make sense, or an address is wrong."""
        for q in files["quests"]:
            for r in q["rewards"]:
                assert "Unknown" not in r["condition"], (q["id"], r["flag"])
                assert abs(sum(i["chance"] for i in r["items"]) - 100) < 0.1, q["id"]
        for m in files["monsters"]:
            for parts in m["drops"].values():
                for p in parts:
                    assert abs(sum(i["chance"] for i in p["items"]) - 100) < 0.1, m["name"]
        for w in files["weapons"] + files["armor"]:
            for material in (w["create"] or []) + (w.get("upgrade_materials") or []):
                assert material["item"] and material["count"] > 0, w["name"]


README = """# Monster Hunter Freedom (USA) data

Written by scripts/export_data.py from the game's own tables. All chances are percentages. An item can
appear more than once in a list, as in the game: its chances add up.

- quests.json: every quest, with its rewards, monsters, supplies and gathering points (area 0 is the camp;
  "uses" is null if there is no limit; "area" of monsters is a raw number). "Quest completed"
  gives the list's first item, then 3 more, then up to 6 more with a chance of 22 in 32 each, until one
  fails (Good Luck 26, Great Luck 29, Bad Luck 16, Calamity 8, by the skill's number). Every other
  condition gives one item. Of the "slain" and "delivered" steps only the best one counts;
  every "points" step reached pays.
- monsters.json: what carving gives, by the quest's drop_level. The tail is one carve of its own.
  "damage_taken": of 100 damage, how much each part of a large monster takes, by kind. Gravios has a second
  table once its chest is broken, Crimson Fatalis while it is hardened (at 1/2 to 1/5 of its health).
  "status": null if it is immune; else the build-up it takes, how much more each time (4 times at most),
  how long it lasts, and the damage of one poisoning.
- gathering.json: the tables of the gathering points in quests.json.
- items.json: prices, and under "sources" everything that gives the item.
- weapons.json: stats, "create" (materials to make it, or null) and "upgrade_materials" (to get it from
  one of "upgraded_from"). "sharpness": how long each colour is, "sharpness_plus_1" with that skill. Bowguns have no tree: "power_up" is the price of each level.
- weapon_paths.json: every path through the tree, from the first weapon to the last.
- armor.json, skills.json: skill points per piece, and the points a skill needs.
- combinations.json: item recipes.

Not known yet, so left raw: raw_type, recoil_raw, reload_raw, ammo_bits and "raw" in combinations.
"""

if __name__ == "__main__":
    main()
