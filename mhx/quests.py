"""The quests that can be played with others, built into both apps: an SOS flare has only their numbers. Made from the website's data."""
import json, sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def quests():
    ranks = json.loads((ROOT / "web/src/locales/en/labels.json").read_text(encoding="utf-8"))["ranks"]
    db = sqlite3.connect(f"file:{(ROOT / 'web/data/mhf1.db').as_posix()}?mode=ro", uri=True)
    rows = db.execute("SELECT id, slug, name, counter, stars, place, goal FROM quests WHERE counter IN ('hall', 'event', 'treasure') ORDER BY place_in_list").fetchall()
    prey = {}
    for quest, name in db.execute("SELECT x.quest, m.name FROM quest_monsters x JOIN monsters m ON m.id = x.monster WHERE x.count > 0"):
        prey.setdefault(quest, []).append(name)
    db.close()
    rank = lambda counter, stars: ranks[counter if counter != "hall" else "low" if stars < 4 else "high" if stars < 6 else "g"]
    return [{"id": i, "slug": slug, "name": name, "stars": stars, "rank": rank(counter, stars), "place": place, "goal": goal, "monsters": prey.get(i, [])} for i, slug, name, counter, stars, place, goal in rows]


def write(to):
    all = quests()
    assert len(all) == 153, len(all)
    Path(to).write_text(json.dumps(all, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    return to
