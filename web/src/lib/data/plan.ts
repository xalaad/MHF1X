import type { Cost, HuntPlan, ItemName, QuestLine } from "../types";
import { all } from "./db";
import { sourcesOf } from "./items";
import { questLines } from "./quests";

const QUESTS = 6;
const LEAST = 1; // percent: below this a source is no help

/**
 * The quests that help most with a list of materials. For each item, a quest counts with its best single way to it
 * (a carve, a broken part, a reward or a gathering point), so the numbers are the chances the game rolls with.
 */
export function planFor(wanted: { id: number; count: number }[]): HuntPlan {
  const items = new Map(all<ItemName>(`SELECT id, slug, name, rarity, icon, tint FROM items WHERE id IN (${wanted.map(() => "?").join()})`, ...wanted.map((w) => w.id)).map((i) => [i.id, i]));
  const needs = wanted.filter((w) => items.has(w.id)).map((w): Cost => ({ item: items.get(w.id)!, count: w.count }));
  const quests = new Map<number, Map<number, { chance: number; how: string }>>();
  for (const { item } of needs) {
    const rows = all<{ quest: number; chance: number; how: string }>(`
      SELECT r.quest, CASE WHEN r.always_item = d.item AND r.always_count = d.count THEN 100 ELSE d.chance END AS chance,
        CASE WHEN r.monster IS NULL THEN 'reward' ELSE r.condition END AS how FROM drops d JOIN rewards r ON r.table_id = d.table_id WHERE d.item = :item
      UNION ALL SELECT x.quest, d.chance, 'carve ' || m.name FROM drops d JOIN carves c ON c.table_id = d.table_id JOIN monsters m ON m.id = c.monster
        JOIN quest_monsters x ON x.monster = c.monster JOIN quests q ON q.id = x.quest AND q.level = c.level WHERE d.item = :item
      UNION ALL SELECT s.quest, d.chance, s.kind FROM drops d JOIN spots s ON s.table_id = d.table_id WHERE d.item = :item`.replaceAll(":item", String(Number(item.id))));
    for (const { quest, chance, how } of rows) {
      if (chance < LEAST) continue;
      const gives = quests.get(quest) ?? quests.set(quest, new Map()).get(quest)!;
      if ((gives.get(item.id)?.chance ?? 0) < chance) gives.set(item.id, { chance, how });
    }
  }
  const lines = new Map(questLines().map((q) => [q.id, q]));
  const covered = new Set<number>();
  const chosen: HuntPlan["quests"] = [];
  // Each time the quest that adds most: items that no chosen quest gives yet count in full, the others a little
  while (chosen.length < QUESTS && quests.size) {
    let best: { id: number; worth: number } | undefined;
    for (const [id, gives] of quests) {
      if (lines.get(id)!.counter === "training") continue;
      const worth = [...gives].reduce((sum, [item, { chance }]) => sum + (covered.has(item) ? 0.1 : 1) * Math.sqrt(chance / 100), 0);
      if (!best || worth > best.worth) best = { id, worth };
    }
    if (!best) break;
    const quest: QuestLine = lines.get(best.id)!;
    const gives = quests.get(best.id)!;
    if (chosen.length && [...gives.keys()].every((item) => covered.has(item))) break;
    chosen.push({
      slug: quest.slug, name: quest.name, counter: quest.counter, stars: quest.stars, level: quest.level, monsters: quest.monsters,
      gives: [...gives].sort((a, b) => b[1].chance - a[1].chance).map(([item, how]) => ({ item: items.get(item)!.name, ...how })),
    });
    for (const item of gives.keys()) covered.add(item);
    quests.delete(best.id);
  }
  return { needs: needs.map((need) => ({ ...need, best: sourcesOf(need.item.id).find((s) => s.kind !== "supply") ?? null })), quests: chosen };
}

