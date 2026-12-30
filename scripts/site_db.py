"""The website's database: one SQLite file with the game's data, every part linked to the others by ID.

scripts/export_web.py calls write(). Nothing is left behind if a link is broken or a table does not add up.
"""
import json
import os
import re
import sqlite3
from collections import Counter, defaultdict

import models
from gamedata import ARMOR, CLASS_OF_MODEL, ITEMS, MELEE, RANGED as RANGED_TABLE
from gamefiles import ROOT

FILE = ROOT / "web/data/mhf1.db"
ATTACK_FACTORS = 0x088F1D1C  # u32 percent, for each class of weapon: what the game shows of its attack
NOT_SHOWN = {"Rock", "Item thief"}
SUPPLY = "(Supply Item)"   # so the game marks what stays in the quest
NO_ITEM = {0, 493, None}    # nothing, and the game's "Dummy item"
GIFTS = re.compile(r"^    \.halfword (\d+), (\d+), (\d+), (\d+), 0xFFFF", re.M)
RANGED = 1000               # added to a bowgun's number: they count from 1 again
PARTS = ("head", "chest", "arms", "waist", "legs")
ELEMENTS = ("fire", "water", "thunder", "dragon")
AILMENTS = ("poison", "paralysis", "sleep")

# Words that say which part a piece is. What is left of its name is the set.
# The words for the parts in the names of armor. What is left of a name is its set.
PIECE = re.compile(
    r"\b(Helm|Cap|Horn|Hood|Headpiece|Crown|Mask|Feather|Face|Hat|Glasses|Cowl|Crest|Mail|Vest|Armor|Torso|Chest|Suit|"
    r"Breastplate|Body|Jacket|Cape|Cover|Vambraces?|Braces?|Guards?|Gauntlets?|Gloves?|Sleeves?|Kote|Longarms|Tasset|Coat|"
    r"(?<!Black )Belt|Kilt|Skirt|Frills|Coil|Hoop|Shorts|Apron|Hip|Leg Guards|Feet|Greaves?|Leggings?|Boots|Pants|Tights|Stockings?|"
    r"(?<=Dragon )(?:Head|Hide|Claw|Wings?|Feet|Skin|Fist|Tail|Legs)|(?<=Fatalis )(?:Head|Hide|Claw|Wings?|Feet|Skin|Fist|Tail|Legs))\b")
DRAGON = re.compile(r"\bDragon(?=(head|face|hide|skin|claw|fist|wings?|tail|feet|legs)\b)")
SPELLINGS = {"Knght": "Knight", "Diablos": "Diablo"}


def set_name(piece):
    """A piece's name without the word for its part: "RathianHeartLegging+" is of "Rathian Heart+"."""
    name = DRAGON.sub("Dragon ", piece)
    name = " ".join(SPELLINGS.get(word, word) for word in re.sub(r"(?<=[a-z])(?=[A-Z(])", " ", name).split())
    name = re.sub(r"(?<=Dragon )[a-z]", lambda letter: letter[0].upper(), name)
    return " ".join(PIECE.sub(" ", name).split()).replace(" +", "+").replace("( ", "(")


KITCHEN = {"groups": (0x09AC8CD8, 5, "15B"), "effects": (0x09AC8D28, 140, "BbBbH"), "tastes": (0x09AC8700, 24, "7b"),
           "sets": (0x09AC8840, 32, "6B"), "weights": (0x09AC8810, 15, "3B"), "points": (0x09AC9190, 1, "7H"),
           "levels": (0x09AC919E, 1, "10H"), "experience": (0x09AC8C20, 1, "9h")}
KITCHEN_TEXTS, FIRST_FOOD, FOODS, COMMENTS = 4673, b"Meat Scraps", 15, 92   # in DATA.BIN: the foods for 1 to 5 cats, then what the cats say
QUEST_LISTS = 0x089186F0   # u16: the quests of 1 to 8 stars, each list closed by zeros up to the next four bytes
MADE_PERMANENT = 7         # event quests of the Japanese version that the USA version has in the Gathering Hall
SKILL_TEXTS, FELYNE_SKILLS = 0x0891689C, range(171, 199)

SCHEMA = """
CREATE TABLE items (id INTEGER PRIMARY KEY, slug TEXT NOT NULL UNIQUE, name TEXT NOT NULL, text TEXT NOT NULL,
  rarity INTEGER NOT NULL, carry INTEGER NOT NULL, buy INTEGER NOT NULL, sell INTEGER NOT NULL,
  kind INTEGER NOT NULL, icon INTEGER NOT NULL, tint INTEGER NOT NULL);
CREATE TABLE mixes (result INTEGER NOT NULL REFERENCES items, first INTEGER NOT NULL REFERENCES items,
  second INTEGER NOT NULL REFERENCES items);
CREATE TABLE monsters (id INTEGER PRIMARY KEY, slug TEXT NOT NULL UNIQUE, name TEXT NOT NULL, large INTEGER NOT NULL,
  capture INTEGER, long REAL NOT NULL, high REAL NOT NULL);
CREATE TABLE states (monster INTEGER NOT NULL REFERENCES monsters, state TEXT NOT NULL, best TEXT NOT NULL,
  PRIMARY KEY (monster, state)) WITHOUT ROWID;
CREATE TABLE hitzones (monster INTEGER NOT NULL, state TEXT NOT NULL, row INTEGER NOT NULL, part TEXT NOT NULL,
  cut INTEGER, impact INTEGER, shot INTEGER, fire INTEGER, water INTEGER, thunder INTEGER, dragon INTEGER,
  PRIMARY KEY (monster, state, row), FOREIGN KEY (monster, state) REFERENCES states) WITHOUT ROWID;
CREATE TABLE ailments (monster INTEGER NOT NULL REFERENCES monsters, name TEXT NOT NULL, needs INTEGER NOT NULL,
  rise INTEGER NOT NULL, most INTEGER NOT NULL, seconds INTEGER NOT NULL, damage INTEGER, PRIMARY KEY (monster, name));
CREATE TABLE tables (id INTEGER PRIMARY KEY, game_table INTEGER);
CREATE TABLE drops (table_id INTEGER NOT NULL REFERENCES tables, item INTEGER REFERENCES items, count INTEGER NOT NULL,
  chance REAL NOT NULL CHECK (chance > 0 AND chance <= 100));
CREATE TABLE carves (monster INTEGER NOT NULL REFERENCES monsters, level TEXT NOT NULL, part TEXT NOT NULL,
  carves INTEGER, table_id INTEGER NOT NULL REFERENCES tables, PRIMARY KEY (monster, level, part));
CREATE TABLE quests (id INTEGER PRIMARY KEY, slug TEXT NOT NULL UNIQUE, title TEXT NOT NULL, name TEXT NOT NULL,
  place_in_list INTEGER NOT NULL, counter TEXT NOT NULL, stars INTEGER NOT NULL, level TEXT NOT NULL, place TEXT NOT NULL,
  goal TEXT NOT NULL, failure TEXT NOT NULL, client TEXT NOT NULL, text TEXT NOT NULL, minutes REAL NOT NULL,
  fee INTEGER NOT NULL, reward INTEGER NOT NULL, faint INTEGER NOT NULL, twin INTEGER REFERENCES quests);
CREATE TABLE quest_monsters (quest INTEGER NOT NULL REFERENCES quests, monster INTEGER NOT NULL REFERENCES monsters,
  count INTEGER, PRIMARY KEY (quest, monster));
CREATE TABLE rewards (id INTEGER PRIMARY KEY, quest INTEGER NOT NULL REFERENCES quests, monster INTEGER REFERENCES monsters,
  condition TEXT NOT NULL, table_id INTEGER NOT NULL REFERENCES tables, always_item INTEGER REFERENCES items,
  always_count INTEGER);
CREATE TABLE spots (quest INTEGER NOT NULL REFERENCES quests, area INTEGER NOT NULL, kind TEXT NOT NULL,
  table_id INTEGER NOT NULL REFERENCES tables, uses TEXT NOT NULL);
CREATE TABLE supplies (quest INTEGER NOT NULL REFERENCES quests, item INTEGER NOT NULL REFERENCES items,
  count INTEGER NOT NULL, PRIMARY KEY (quest, item));
CREATE TABLE gifts (quest INTEGER PRIMARY KEY REFERENCES quests, item INTEGER NOT NULL REFERENCES items,
  count INTEGER NOT NULL);
CREATE TABLE weapons (id INTEGER PRIMARY KEY, slug TEXT NOT NULL UNIQUE, name TEXT NOT NULL, class TEXT NOT NULL,
  model INTEGER NOT NULL, rarity INTEGER NOT NULL, attack INTEGER NOT NULL, shown_attack INTEGER NOT NULL,
  defense INTEGER NOT NULL, special TEXT NOT NULL, sharpness TEXT, sharpness_plus TEXT, buy INTEGER NOT NULL, forge INTEGER NOT NULL,
  text TEXT NOT NULL);
CREATE TABLE upgrades (weapon INTEGER NOT NULL REFERENCES weapons, becomes INTEGER NOT NULL REFERENCES weapons,
  PRIMARY KEY (weapon, becomes)) WITHOUT ROWID;
CREATE TABLE weapon_costs (weapon INTEGER NOT NULL REFERENCES weapons, how TEXT NOT NULL, item INTEGER NOT NULL
  REFERENCES items, count INTEGER NOT NULL);
CREATE TABLE armor_sets (id INTEGER PRIMARY KEY, slug TEXT NOT NULL UNIQUE, name TEXT NOT NULL, hunter TEXT NOT NULL);
CREATE TABLE armor (id INTEGER PRIMARY KEY, slug TEXT NOT NULL UNIQUE, name TEXT NOT NULL, part TEXT NOT NULL,
  rarity INTEGER NOT NULL, defense INTEGER NOT NULL, fire INTEGER, water INTEGER, thunder INTEGER, dragon INTEGER,
  blademaster INTEGER NOT NULL, gunner INTEGER NOT NULL, male INTEGER, female INTEGER, buy INTEGER NOT NULL,
  forge INTEGER NOT NULL, text TEXT NOT NULL);
CREATE TABLE set_pieces (set_id INTEGER NOT NULL REFERENCES armor_sets, piece INTEGER NOT NULL REFERENCES armor,
  PRIMARY KEY (set_id, piece)) WITHOUT ROWID;
CREATE TABLE armor_costs (piece INTEGER NOT NULL REFERENCES armor, item INTEGER NOT NULL REFERENCES items,
  count INTEGER NOT NULL);
CREATE TABLE trees (id INTEGER PRIMARY KEY, slug TEXT NOT NULL UNIQUE, name TEXT NOT NULL);
CREATE TABLE skills (tree INTEGER NOT NULL REFERENCES trees, points INTEGER NOT NULL, name TEXT NOT NULL,
  PRIMARY KEY (tree, points)) WITHOUT ROWID;
CREATE TABLE armor_skills (piece INTEGER NOT NULL REFERENCES armor, tree INTEGER NOT NULL REFERENCES trees,
  points INTEGER NOT NULL);
CREATE TABLE facts (name TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE INDEX drops_item ON drops (item);
CREATE INDEX drops_table ON drops (table_id);
CREATE INDEX carves_table ON carves (table_id);
CREATE INDEX rewards_quest ON rewards (quest);
CREATE INDEX rewards_table ON rewards (table_id);
CREATE INDEX spots_quest ON spots (quest);
CREATE INDEX spots_table ON spots (table_id);
CREATE INDEX quest_monsters_monster ON quest_monsters (monster);
CREATE INDEX weapon_costs_item ON weapon_costs (item);
CREATE INDEX weapon_costs_weapon ON weapon_costs (weapon);
CREATE INDEX upgrades_becomes ON upgrades (becomes);
CREATE INDEX armor_costs_item ON armor_costs (item);
CREATE INDEX armor_costs_piece ON armor_costs (piece);
CREATE INDEX armor_skills_piece ON armor_skills (piece);
CREATE INDEX armor_skills_tree ON armor_skills (tree);
CREATE INDEX set_pieces_piece ON set_pieces (piece);
CREATE VIRTUAL TABLE search USING fts5 (name, more, kind UNINDEXED, path UNINDEXED, note UNINDEXED, picture UNINDEXED,
  tokenize = "trigram");
"""


def slug(name):
    return re.sub(r"[^a-z0-9]+", "-", name.replace("+", " plus").replace("'", "").lower()).strip("-")


def counter(quest):
    n = quest["id"]
    if quest["event"]:
        return "event"
    if n >= 20000:
        return "training"
    if n >= 10000:
        return "village"
    return "treasure" if n // 1000 == 4 else "hall"


COUNTERS = ("village", "hall", "treasure", "event", "training")


def added_up(rows):
    """An item can be in one table more than once: its chances add up. Best chance first."""
    chances = defaultdict(float)
    for row in rows:
        item = None if row["item_id"] in NO_ITEM else row["item_id"]
        chances[item, row["count"] if item else 1] += row["chance"]
    return tuple((item, count, round(chance, 2)) for (item, count), chance in sorted(chances.items(), key=lambda r: -r[1]))


class Writer:
    def __init__(self, export, path):
        self.export, self.game = export, export.game
        self.db = sqlite3.connect(path)
        self.db.execute("PRAGMA foreign_keys = ON")
        self.db.executescript(SCHEMA)
        self.tables = {}

    def add(self, table, *rows):
        for row in rows:
            self.db.execute("INSERT INTO %s VALUES (%s)" % (table, ",".join("?" * len(row))), row)

    def table(self, rows, game_table=None):
        """The number of a drop table. Equal ones are kept once."""
        rows = added_up(rows)
        if rows not in self.tables:
            self.tables[rows] = len(self.tables) + 1
            self.add("tables", (self.tables[rows], game_table))
            self.add("drops", *((self.tables[rows], *row) for row in rows))
        return self.tables[rows]

    def icon(self, item):
        """Whether it is used in the hunt (1) or shot (2), its icon and the colour of that."""
        row = ITEMS + 20 * item
        return self.game.at(row + 1, "B")[0], *self.game.at(row + 5, "2B")

    def items(self):
        found = [i for i in self.export.items() if i["id"] not in NO_ITEM]
        sold = self.game.sold()
        for i in found:             # Prices that nobody ever pays say nothing
            if i["id"] not in sold:
                i["buy"] = 0
            if SUPPLY in i["description"]:
                i["sell"] = 0
        self.add("items", *((i["id"], "%s-%d" % (slug(i["name"]), i["id"]), i["name"], i["description"], i["rarity"],
                             i["carry"], i["buy"], i["sell"], *self.icon(i["id"])) for i in found))
        ids = {}
        for i in found:
            ids.setdefault(i["name"], i["id"])
        self.add("mixes", *((ids[m["result"]], *(ids[name] for name in m["items"]))
                            for m in self.export.combinations() if m["result"] in ids))

    def monsters(self):
        self.monster = {}           # the game's number: ours. Some small ones have two
        names = {}
        for m in self.export.monsters():
            if m["name"] in NOT_SHOWN:
                continue
            if m["name"] in names:
                self.monster[m["id"]] = names[m["name"]]
                continue
            number = names[m["name"]] = self.monster[m["id"]] = m["id"]
            status = m["status"]
            self.add("monsters", (number, slug(m["name"]), m["name"], m["large"], status and status["capture"],
                                  *models.size(models.monster(self.export.weak, self.game.bin, number))))
            for z in m["damage_taken"] or []:
                self.add("states", (number, z["state"], json.dumps(z["best_element"])))
                self.add("hitzones", *((number, z["state"], row, part, *z["parts"][part].values())
                                       for row, part in enumerate(self.export.weak.row_names(number)) if part))
            for name in AILMENTS if status else ():
                if status[name]:
                    s = status[name]
                    self.add("ailments", (number, name, s["limit"], s["rise"], s["highest_limit"], s["seconds"], s.get("damage")))
            for level, parts in m["drops"].items():
                self.add("carves", *((number, level, p["part"], p["carves"], self.table(p["items"])) for p in parts))
        self.names = names

    def quests(self):
        found = sorted(self.export.quests, key=lambda q: (COUNTERS.index(counter(q)), q["stars"], q["id"]))
        twins = defaultdict(list)
        for q in found:
            twins[q["title"], counter(q), q["stars"]].append(q["id"])
        for place, q in enumerate(found):
            same = twins[q["title"], counter(q), q["stars"]]
            name = q["title"] + (" (%d of %d)" % (same.index(q["id"]) + 1, len(same)) if len(same) > 1 else "")
            first, *text = q["details"].split("\n")
            self.add("quests", (
                q["id"], "%s-%d" % (slug(q["title"]), q["id"]), q["title"], name, place, counter(q), q["stars"],
                q["drop_level"], q["location"], q["goal"], " ".join(q["failure"].replace("Zero\n", "Zero, ").split("\n")),
                first.replace("Requestor:", "").strip(), " ".join(text).strip(), q["time_minutes"], q["contract_fee"],
                q["reward_money"], q["lost_per_faint"], None))
            large, small = Counter(), Counter()
            for m in q["large_monsters"]:
                large[self.monster[m["monster_id"]]] += m["count"]
            for area in q["small_monsters"]:
                small.update(self.names[m] for m in area["monsters"] if m in self.names)
            self.add("quest_monsters", *((q["id"], m, n) for m, n in large.items()),
                     *((q["id"], m, None) for m, _ in small.most_common() if m not in large))
            for r in q["rewards"]:
                self.reward(q, r, set(large))
            for area in q["gathering"]:
                spots = defaultdict(list)
                for point in area["points"]:
                    spots[point["kind"], point["table"]].append(point["uses"])
                for (kind, table), uses in spots.items():
                    items = self.export.rolls(self.game.drop_table(table))
                    self.add("spots", (q["id"], area["area"], kind, self.table(items, table), json.dumps(uses)))
            supplies = Counter()
            for s in q["supplies"]:
                supplies[s["item_id"]] += s["count"]
            self.add("supplies", *((q["id"], item, n) for item, n in supplies.items()))
        text = (ROOT / "asm/drops.asm").read_text("utf-8")
        text = text[text.index("ChiefGifts:"):text.index("ChiefGiftsEnd:")]
        self.add("gifts", *((int(quest), int(item), int(n)) for quest, _, item, n in GIFTS.findall(text)))

    def twins(self):
        """An event that is a quest of the hall too: the same goal in the same place, for the same monsters and rewards."""
        ask = lambda sql, *values: self.db.execute(sql, values).fetchall()
        def content(quest):
            return (*ask("SELECT place, goal FROM quests WHERE id = ?", quest),
                    *ask("SELECT monster, count FROM quest_monsters WHERE quest = ? AND count > 0 ORDER BY monster", quest),
                    *ask("SELECT condition, monster, table_id FROM rewards WHERE quest = ? ORDER BY id", quest))
        hall = {content(n): n for n, in ask("SELECT id FROM quests WHERE counter = 'hall' ORDER BY id DESC")}
        for event, in ask("SELECT id FROM quests WHERE counter = 'event'"):
            twin = hall.get(content(event))
            if twin:
                ask("UPDATE quests SET twin = ? WHERE id = ?", twin, event)
                ask("UPDATE quests SET twin = ? WHERE id = ?", event, twin)

    def stars(self):
        """{quest: stars} by the game's own lists, not by the quest files."""
        found, o = {}, QUEST_LISTS
        for stars in range(1, 9):
            while quest := self.game.at(o, "H")[0]:
                found[quest] = stars
                o += 2
            o = o + 4 & ~3
        return found

    def reward(self, quest, r, large):
        """The deed, without the monster's name, and the monster it is about if there is one."""
        about, deed = r["condition"].split(": ") if ": " in r["condition"] else (None, r["condition"])
        monster = None
        if about:
            of = [m for m in large if self.name_of(m).endswith(about)]
            if len(of) != 1:
                raise ValueError("quest %d: whose is '%s'?" % (quest["id"], r["condition"]))
            monster = of[0]
        first = r["items"][0]
        sure = r["condition"] == "Quest completed" and first["item_id"] not in NO_ITEM
        self.add("rewards", (None, quest["id"], monster, deed, self.table(r["items"]),
                             *((first["item_id"], first["count"]) if sure else (None, None))))

    def name_of(self, monster):
        return self.db.execute("SELECT name FROM monsters WHERE id = ?", (monster,)).fetchone()[0]

    def weapons(self):
        factors = [self.game.at(ATTACK_FACTORS + 4 * i, "I")[0] for i in range(7)]
        found, after = self.export.weapons(), []
        linked = {to["id"] for w in found for to in w.get("upgrades_to", [])}
        names = Counter()
        self.copies = 0
        for w in found:
            names[w["name"], w["ranged"]] += 1
            if names[w["name"], w["ranged"]] > 1 and w["create"] is None and w["id"] not in linked:
                self.copies += 1     # unused rows, filled with copies of the first weapons
                continue
            number = w["id"] + RANGED * w["ranged"]
            model, = self.game.at((RANGED_TABLE if w["ranged"] else MELEE) + 20 * w["id"], "B")
            factor = factors[self.game.at(CLASS_OF_MODEL + model, "B")[0]]
            self.add("weapons", (
                number, "%s-%d" % (slug(w["name"]), number), w["name"], w["class"], model, w["rarity"], w["attack"],
                w["attack"] * factor // 100, w["defense"], json.dumps(w.get("special", {})),
                *(json.dumps(list(w[s].values())) if not w["ranged"] else None for s in ("sharpness", "sharpness_plus_1")), w["price"], w["smithy_price"],
                w["description"]))
            for how, key in (("create", "create"), ("upgrade", "upgrade_materials")):
                needs = w.get(key) or []
                if not any(n["item_id"] in NO_ITEM for n in needs):     # the Polytans need the "Dummy item"
                    after += [("weapon_costs", (number, how, n["item_id"], n["count"])) for n in needs]
            after += [("upgrades", (number, to["id"])) for to in w.get("upgrades_to", [])]
        for table, row in dict.fromkeys(after):
            self.add(table, row)

    def armor(self):
        skills = self.export.skills()
        trees = {t["tree"]: i for i, t in enumerate(skills, 1)}
        self.add("trees", *((i, slug(name), name) for name, i in trees.items()))
        self.add("skills", *((trees[t["tree"]], s["points"], s["skill"]) for t in skills for s in t["skills"]))
        pieces = self.export.armor()
        for p in pieces:
            p["key"] = number = RANGED * (PARTS.index(p["part"]) + 1) + p["id"]
            row = ARMOR[p["part"]][0] + 28 * p["id"]
            looks, who = self.game.at(row, "2B"), self.game.at(row + 2, "B")[0]
            for i, gender in enumerate(("male", "female")):
                fits = who >> i & 1 and looks[i] < models.part_count(gender, p["part"])
                p[gender] = looks[i] if fits else None
            self.add("armor", (
                number, "%s-%d" % (slug(p["name"]), number), p["name"], p["part"], p["rarity"], p["defense"],
                *(p["resistance"][e] for e in ELEMENTS), p["blademaster"], p["gunner"], p["male"], p["female"], p["price"],
                p["smithy_price"], p["description"]))
            self.add("armor_costs", *((number, n["item_id"], n["count"]) for n in p["create"] or []))
            for s in p["skills"]:
                if s["tree"] not in trees:      # Torso Inc is no tree of its own
                    trees[s["tree"]] = len(trees) + 1
                    self.add("trees", (trees[s["tree"]], slug(s["tree"]), s["tree"]))
                self.add("armor_skills", (number, trees[s["tree"]], s["points"]))
        self.sets(pieces)

    def sets(self, pieces):
        """Pieces whose names only differ in the word for the part, for blademasters and for gunners"""
        families = defaultdict(lambda: defaultdict(list))
        for p in pieces:
            families[set_name(p["name"])][p["part"]].append(p)
        number = 0
        for name, parts in families.items():
            made = {}
            for hunter, hat in (("blademaster", ("Helm", "head")), ("gunner", ("Cap", "face"))):
                chosen = []
                for part in PARTS:
                    fits = [p for p in parts.get(part, []) if p[hunter]]
                    own = [p for p in fits if not (p["blademaster"] and p["gunner"]) or any(word in p["name"] for word in hat)]
                    if own or fits:
                        chosen.append((own or fits)[0]["key"])
                if len(chosen) >= 3 and name:
                    made[hunter] = tuple(chosen)
            if len(set(made.values())) == 1 and len(made) == 2:
                made = {"both": made["gunner"]}
            for hunter, chosen in made.items():
                number += 1
                ending = "" if len(made) == 1 else "-" + hunter
                self.add("armor_sets", (number, "%s%s" % (slug(name), ending), name, hunter))
                self.add("set_pieces", *((number, key) for key in chosen))

    def kitchen(self):
        at = self.game.at
        size = {"15B": 15, "BbBbH": 6, "7b": 8, "6B": 6, "3B": 3, "7H": 14, "10H": 20, "9h": 18}
        facts = {name: [at(start + size[form] * i, form) for i in range(count)] for name, (start, count, form) in KITCHEN.items()}
        for name in ("points", "levels", "experience"):
            facts[name], = facts[name]
        texts = self.game.bin.read(KITCHEN_TEXTS)
        texts = [t.decode("ascii") for t in texts[texts.index(FIRST_FOOD):].split(b"\0", 5 * FOODS + COMMENTS)[:-1]]
        facts["foods"] = [texts[FOODS * cats:FOODS * (cats + 1)] for cats in range(5)]
        facts["comments"] = texts[5 * FOODS:]
        if facts["foods"][4][-1] != "Blessed Wine" or max(row[4] for row in facts["effects"]) != COMMENTS - 1:
            raise SystemExit("The kitchen's texts are not where they should be")
        facts["skills"] = {s: self.game.text(0, at(SKILL_TEXTS + 2 * s, "H")[0]) for s in FELYNE_SKILLS}
        self.add("facts", ("kitchen", json.dumps(facts, ensure_ascii=False, separators=(",", ":"))))

    def search(self):
        self.db.executescript("""
            INSERT INTO search SELECT name, '', 'Monster', '/monsters/' || slug || '/',
              CASE large WHEN 1 THEN 'Large monster' ELSE 'Small monster' END, '/game/monsters/' || slug || '-small.webp'
              FROM monsters;
            INSERT INTO search SELECT q.name, goal || ' ' || place || ' ' || coalesce((SELECT group_concat(m.name, ' ')
              FROM quest_monsters x JOIN monsters m ON m.id = x.monster WHERE x.quest = q.id AND x.count > 0), ''),
              'Quest', '/quests/' || slug || '/', CASE counter WHEN 'hall' THEN
              CASE WHEN stars < 4 THEN 'Low' WHEN stars < 6 THEN 'High' ELSE 'G' END || ' Rank' ELSE upper(substr(counter, 1, 1)) || substr(counter, 2) END
              || ' ' || stars || '★', '' FROM quests q ORDER BY place_in_list;
            INSERT INTO search SELECT name, '', 'Item', '/items/' || slug || '/', text, icon || ' ' || tint FROM items;
            INSERT INTO search SELECT DISTINCT class, 'weapons', 'Weapon', '/weapons/' || lower(replace(class, ' ', '-')) || '/',
              'All of them', '' FROM weapons;
            INSERT INTO search SELECT name, class, 'Weapon', '/weapons/' || lower(replace(class, ' ', '-')) || '/' || slug || '/',
              class, '/game/weapons/' || model || '-small.webp' FROM weapons;
            INSERT INTO search SELECT name, '', 'Armor', '/armor/' || slug || '/', part, CASE WHEN coalesce(male, female) IS NULL
              THEN '' ELSE '/game/armor/' || CASE WHEN male IS NULL THEN 'female' ELSE 'male' END || '-' || part || '-' ||
              coalesce(male, female) || '-small.webp' END FROM armor;
            INSERT INTO search SELECT t.name, coalesce((SELECT group_concat(name, ' ') FROM skills s WHERE s.tree = t.id), ''),
              'Skill', '/armor/?skill=' || slug, 'Armor skill', '' FROM trees t;
        """)

    def check(self):
        """Every link leads somewhere, every table adds up, and nothing was lost on the way."""
        ask = lambda sql: self.db.execute(sql).fetchall()
        checks = {"broken links": ask("PRAGMA foreign_key_check"),
                  "tables that don't add up to 100%": ask(
                      "SELECT table_id, sum(chance) FROM drops GROUP BY table_id HAVING abs(sum(chance) - 100) > 0.1"),
                  "upgrades that cost nothing": ask(
                      "SELECT u.becomes FROM upgrades u LEFT JOIN weapon_costs c ON c.weapon = u.becomes AND c.how = 'upgrade' "
                      "JOIN weapons w ON w.id = u.becomes WHERE c.weapon IS NULL AND w.name NOT LIKE 'Polytan%'"),
                  "quests with other stars than in the game's lists": set(self.stars().items()) ^ set(ask(
                      "SELECT id, stars FROM quests WHERE counter IN ('village', 'hall', 'treasure')")),
                  "events that are in the hall too": [] if (n := ask("SELECT count(*) FROM quests WHERE counter = 'event' AND twin > 0")[0][0]) == MADE_PERMANENT else [n],
                  "rewards for a monster that is not in the quest": ask(
                      "SELECT r.id FROM rewards r LEFT JOIN quest_monsters m ON m.quest = r.quest AND m.monster = r.monster "
                      "WHERE r.monster IS NOT NULL AND m.monster IS NULL")}
        game = {"quests": len(self.export.quests), "weapons": len(self.export.weapons()) - self.copies, "armor": len(self.export.armor()),
                "rewards": sum(len(q["rewards"]) for q in self.export.quests)}
        for table, count in game.items():
            have, = ask("SELECT count(*) FROM " + table)[0]
            checks["%s missing" % table] = [] if have == count else [(have, count)]
        for what, wrong in checks.items():
            if wrong:
                raise SystemExit("The database is wrong, %s: %s" % (what, list(wrong)[:8]))
        return list(checks)


BARE = {"chest": 6, "arms": 6, "waist": 6, "legs": 0}  # where a set and leather have nothing for this hunter


def set_looks(db):
    """[(set, gender, {part: model})] for the pictures of hunters in whole sets. What a set lacks is shown in leather."""
    def of(number, gender):
        return dict(db.execute("SELECT part, %s FROM set_pieces JOIN armor ON armor.id = piece WHERE set_id = ? AND %s IS NOT NULL"
                               % (gender, gender), (number,)))
    leather, = db.execute("SELECT id FROM armor_sets WHERE name = 'Leather' ORDER BY id").fetchone()
    found = []
    for gender in models.PARTS:
        plain = of(leather, gender)
        for number, name in db.execute("SELECT id, slug FROM armor_sets").fetchall():
            looks = of(number, gender)
            if len(looks) > 1:
                found.append((name, gender, {"head": looks.get("head")} |
                              {part: looks.get(part) or plain.get(part) or bare for part, bare in BARE.items()}))
    return found


def replace(made):
    """Copies the new database over the old one in one transaction: a running site may have the old one open."""
    new, old = sqlite3.connect(made), sqlite3.connect(FILE)
    try:
        new.backup(old)
    finally:
        new.close()
        old.close()
    made.unlink()


def write(export):
    """Fills a new file, and puts it in place of the old one only when all checks pass."""
    FILE.parent.mkdir(exist_ok=True)
    made = FILE.with_suffix(".new")
    made.unlink(missing_ok=True)
    writer = Writer(export, made)
    try:
        with writer.db:
            for step in (writer.items, writer.monsters, writer.quests, writer.twins, writer.weapons, writer.armor, writer.kitchen, writer.search):
                step()
            passed = writer.check()
            writer.add("facts", ("checks", json.dumps(passed)))
        writer.db.execute("INSERT INTO search(search) VALUES ('optimize')")
        writer.db.commit()
        writer.db.execute("VACUUM")
        counts = {t: writer.db.execute("SELECT count(*) FROM " + t).fetchone()[0]
                  for t in ("quests", "monsters", "items", "weapons", "armor", "armor_sets", "tables", "drops")}
        looks = {
            "monsters": writer.db.execute("SELECT id, slug, large FROM monsters").fetchall(),
            "weapons": writer.db.execute("SELECT DISTINCT model, class FROM weapons").fetchall(),
            "armor": [(gender, *row) for gender in ("male", "female") for row in writer.db.execute(
                "SELECT DISTINCT part, %s FROM armor WHERE %s IS NOT NULL" % (gender, gender))],
            "sets": set_looks(writer.db)}
    finally:
        writer.db.close()
    replace(made)
    return counts, looks
