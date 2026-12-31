import { capital, dropRank, HALL_OF, RANK_ORDER, rankOf } from "../labels";
import type { Haul } from "../odds";
import type { Counter, Drop, ItemName, Level, MonsterLine, QuestLine, Rank, Zones } from "../types";
import { all, one } from "./db";
import { dropsOf, tellApart } from "./drops";
import { questsWith } from "./quests";
import words from "#locale/data.json" with { type: "json" };
import { countOf, fillIn } from "../text.ts";

const texts = words.monsters;

export interface Carves {
  part: string;
  /** How many times it can be carved; null for what the monster loses during the fight. */
  carves: number | null;
  drops: Drop[];
}

/** Quests of one rank that share their drops: a column of the table. */
export interface LootRank {
  rank: Rank;
  /** Which quests they are, in short. */
  where: string;
  hauls: Haul[];
}

export interface LootCell {
  chance: number;
  /** For rewards: the quest with this chance, and how many give it. */
  quest?: { slug: string; name: string; rank: Rank; stars: number };
  quests?: number;
}

/** One way to its materials, with the chance of each in every rank. */
export interface LootGroup {
  id: string;
  title: string;
  /** For each rank what is to be said about it. */
  notes: string[];
  rows: { item: ItemName | null; count: number; cells: (LootCell | null)[] }[];
}

export interface Loot {
  ranks: LootRank[];
  groups: LootGroup[];
}

export interface MonsterDetails {
  id: number;
  slug: string;
  name: string;
  large: boolean;
  long: number;
  high: number;
  capture: boolean | null;
  zones: Zones[];
  ailments: { name: string; needs: number; rise: number; most: number; seconds: number; damage: number | null }[];
  loot: Loot;
  quests: QuestLine[];
}

export const monsterLines = () => all<Omit<MonsterLine, "large" | "best"> & { large: number; best: string | null }>(`
  SELECT slug, name, large, long, high, (SELECT best FROM states WHERE monster = m.id AND state = 'normal') AS best,
    (SELECT count(*) FROM quest_monsters WHERE monster = m.id) AS quests FROM monsters m ORDER BY large DESC, name`)
  .map((m): MonsterLine => ({ ...m, large: Boolean(m.large), best: JSON.parse(m.best ?? "[]") }));

export const carvesOf = (monster: number, level: Level): Carves[] =>
  all<{ part: string; carves: number | null; table_id: number }>(
    "SELECT part, carves, table_id FROM carves WHERE monster = ? AND level = ? ORDER BY rowid", monster, level)
    .map(({ table_id, ...carve }) => ({ ...carve, drops: dropsOf(table_id) }));

function zonesOf(monster: number): Zones[] {
  const states = all<{ state: Zones["state"]; best: string }>("SELECT state, best FROM states WHERE monster = ? ORDER BY state = 'normal' DESC", monster);
  return states.map(({ state, best }) => ({
    state, best: JSON.parse(best),
    rows: all<Record<string, number> & { part: string; row: number }>("SELECT * FROM hitzones WHERE monster = ? AND state = ? ORDER BY row", monster, state)
      .map((z) => ({ part: z.part, row: z.row, damage: [z.cut, z.impact, z.shot, z.fire, z.water, z.thunder, z.dragon] })),
  }));
}

type RewardRow = ItemName & { deed: string; count: number; chance: number; quest_slug: string; quest_name: string; counter: Counter; stars: number; quests: number };

/** The rewards of these quests that a condition finds, each item once with its best chance and the quest that has it. */
const rewardsWhere = (condition: string, quests: number[]) => all<RewardRow>(`
  SELECT id, slug, name, rarity, icon, tint, deed, count, max(chance) AS chance, quest_slug, quest_name, counter, stars, count(DISTINCT quest_slug) AS quests FROM (
    SELECT i.id, i.slug, i.name, i.rarity, i.icon, i.tint, ${condition} AS deed, d.count, q.slug AS quest_slug, q.name AS quest_name, q.counter, q.stars,
      CASE WHEN r.always_item = d.item AND r.always_count = d.count THEN 100 ELSE d.chance END AS chance
    FROM rewards r JOIN quests q ON q.id = r.quest JOIN drops d ON d.table_id = r.table_id JOIN items i ON i.id = d.item
    WHERE q.id IN (${quests.join() || "NULL"}))
  WHERE deed IS NOT NULL GROUP BY deed, id, count`);

/** All that hunting this monster gives, side by side for the ranks where it can be met. */
function lootOf(monster: number, quests: QuestLine[], hunted: Set<number>): Loot {
  const inHall = new Set(quests.filter((q) => q.counter === "hall").map((q) => q.level));
  // An event counts with the rank whose drops it has, if there is one
  const columns = [...Map.groupBy(quests, (q) => {
    const rank = q.counter === "event" && inHall.has(q.level) ? HALL_OF[q.level]! : dropRank(q.counter, q.level);
    return `${rank} ${q.level}`;
  })].map(([key, list]) => ({ rank: key.split(" ")[0] as Rank, level: list[0].level, list }))
    .sort((a, b) => RANK_ORDER.indexOf(a.rank) - RANK_ORDER.indexOf(b.rank) || b.list.length - a.list.length);

  const groups = new Map<string, LootGroup>();
  const fill = (id: string, title: string, note: string, at: number, item: ItemName | null, count: number, cell: LootCell) => {
    const group = groups.get(id) ?? groups.set(id, { id, title, notes: columns.map(() => ""), rows: [] }).get(id)!;
    group.notes[at] = note;
    let row = group.rows.find((r) => r.item?.id === item?.id && r.count === count);
    if (!row) group.rows.push(row = { item, count, cells: columns.map(() => null) });
    row.cells[at] = cell;
  };
  // What is carved in the training school stays there
  const carved = columns.map(({ rank, level }) => (rank === "training" ? [] : carvesOf(monster, level)));
  carved.forEach((carves, at) => carves.forEach(({ part, carves: times, drops }) => drops.forEach(({ item, count, chance }) =>
    fill(`carve ${part}`, times ? fillIn(texts.carvePart, { part: part.toLowerCase() }) : part, times ? fillIn(texts.carvesOneItemEach, { carves: countOf(texts.nCarves, times) }) : texts.fromEachPieceThatFalls, at, item, count, { chance }))));
  const paid = (condition: string, title: (deed: string) => string, note: string) => columns.forEach(({ list }, at) => {
    for (const { deed, count, chance, quest_slug, quest_name, counter, stars, quests: n, ...item } of rewardsWhere(condition, list.filter((q) => hunted.has(q.id)).map((q) => q.id)))
      fill(`reward ${deed}`, title(deed), note, at, item, count, { chance, quest: { slug: quest_slug, name: quest_name, rank: rankOf({ counter, stars, level: columns[at].level }), stars }, quests: n });
  });
  paid(`CASE WHEN r.monster = ${monster} THEN r.condition END`, capital, texts.oneOfTheseAtThe);
  paid("CASE WHEN r.monster IS NULL THEN 'all' END", () => texts.questRewards, texts.theBestChanceOfEach);

  const used = columns.map((_, at) => [...groups.values()].some((g) => g.rows.some((r) => r.cells[at])));
  const kept = <T,>(list: T[]) => list.filter((_, at) => used[at]);
  return {
    ranks: kept(columns.map(({ rank, list }, at) => ({
      rank, where: list.length === 1 ? list[0].name : countOf(texts.nQuests, list.length),
      hauls: carved[at].filter((c) => c.carves).map((c) => ({ id: c.part, title: `${c.part}, ${countOf(texts.nCarves, c.carves!)}`, how: "carve" as const, times: c.carves!, drops: c.drops, always: null, on: true })),
    }))),
    groups: [...groups.values()].map((g) => ({ ...g, notes: kept(g.notes), rows: tellApart(g.rows).map((r) => ({ ...r, cells: kept(r.cells) })) })),
  };
}

export function monsterBySlug(slug: string): MonsterDetails | null {
  const monster = one<{ id: number; slug: string; name: string; large: number; long: number; high: number; capture: number | null }>("SELECT * FROM monsters WHERE slug = ?", slug);
  if (!monster) return null;
  const quests = questsWith(monster.id);
  const hunted = new Set(all<{ quest: number }>("SELECT quest FROM quest_monsters WHERE monster = ? AND count > 0", monster.id).map((q) => q.quest));
  return {
    ...monster, large: Boolean(monster.large), capture: monster.capture === null ? null : Boolean(monster.capture),
    zones: zonesOf(monster.id),
    ailments: all("SELECT name, needs, rise, most, seconds, damage FROM ailments WHERE monster = ?", monster.id),
    loot: lootOf(monster.id, quests, hunted),
    quests,
  };
}
