import type { Counter, Drop, ItemName, Level, QuestLine, SpotKind } from "../types";
import { all, one } from "./db";
import { dropsOf } from "./drops";
import { carvesOf, type Carves } from "./monsters";

const LINE = `q.id, q.slug, q.name, q.counter, q.stars, q.level, q.twin, q.place, q.goal, q.reward, coalesce((SELECT json_group_array(m.name)
  FROM quest_monsters x JOIN monsters m ON m.id = x.monster WHERE x.quest = q.id AND x.count > 0), '[]') AS monsters,
  coalesce((SELECT json_group_array(m.slug) FROM quest_monsters x JOIN monsters m ON m.id = x.monster WHERE x.quest = q.id AND x.count > 0), '[]') AS prey,
  (SELECT json_group_array(slug) FROM (SELECT m.slug FROM quest_monsters x JOIN monsters m ON m.id = x.monster
    WHERE x.quest = q.id AND x.count IS NULL ORDER BY m.large DESC, m.long * m.high DESC LIMIT 2)) AS met,
  (SELECT m.slug FROM quest_monsters x JOIN monsters m ON m.id = x.monster WHERE x.quest = q.id AND x.count IS NULL AND instr(q.goal, m.name) ORDER BY length(m.name) DESC LIMIT 1) AS named`;

export const lineOf = (row: Omit<QuestLine, "monsters" | "prey" | "met"> & { monsters: string; prey: string; met: string }): QuestLine =>
  ({ ...row, monsters: JSON.parse(row.monsters), prey: JSON.parse(row.prey), met: JSON.parse(row.met) });

/** The quests in the order of the counters: by counter, stars, then the game's own number. */
export const questLines = () => all<Parameters<typeof lineOf>[0]>(`SELECT ${LINE} FROM quests q ORDER BY place_in_list`).map(lineOf);

/** Only these counters can be played with others. */
const ONLINE = ["hall", "event", "treasure"];
export const onlineQuests = () => questLines().filter(({ counter }) => ONLINE.includes(counter));

export const questsWith = (monster: number) => all<Parameters<typeof lineOf>[0]>(
  `SELECT ${LINE} FROM quests q JOIN quest_monsters p ON p.quest = q.id WHERE p.monster = ? ORDER BY place_in_list`, monster).map(lineOf);

export interface QuestDetails {
  id: number;
  slug: string;
  name: string;
  counter: Counter;
  stars: number;
  level: Level;
  place: string;
  goal: string;
  failure: string;
  client: string;
  text: string;
  minutes: number;
  fee: number;
  reward: number;
  faint: number;
  monsters: { slug: string; name: string; large: number; count: number | null }[];
  rewards: { id: number; condition: string; monster: string | null; always: { item: number; count: number } | null; drops: Drop[] }[];
  gift: Drop | null;
  carves: { monster: string; slug: string; large: boolean; parts: Carves[] }[];
  areas: { area: number; spots: { kind: SpotKind; uses: (number | null)[]; drops: Drop[] }[] }[];
  supplies: (ItemName & { count: number })[];
  /** The same quest at the other counter. */
  twin: { slug: string; name: string; counter: Counter; stars: number; level: Level } | null;
  before: { slug: string; name: string } | null;
  after: { slug: string; name: string } | null;
}

export function questBySlug(slug: string): QuestDetails | null {
  const quest = one<Omit<QuestDetails, "twin"> & { place_in_list: number; twin: number | null }>("SELECT * FROM quests WHERE slug = ?", slug);
  if (!quest) return null;
  const { id, level, place_in_list, counter } = quest;
  const monsters = all<QuestDetails["monsters"][number] & { id: number }>(`SELECT m.id, m.slug, m.name, m.large, x.count
    FROM quest_monsters x JOIN monsters m ON m.id = x.monster WHERE x.quest = ? ORDER BY x.count IS NULL, m.large DESC, m.name`, id);
  const rewards = all<{ id: number; condition: string; monster: string | null; table_id: number; always_item: number | null; always_count: number }>(
    `SELECT r.id, r.condition, m.name AS monster, r.table_id, r.always_item, r.always_count
     FROM rewards r LEFT JOIN monsters m ON m.id = r.monster WHERE r.quest = ? ORDER BY r.id`, id);
  const gift = one<ItemName & { count: number }>(`SELECT i.id, i.slug, i.name, i.rarity, i.icon, i.tint, g.count FROM gifts g JOIN items i ON i.id = g.item WHERE g.quest = ?`, id);
  const areas = new Map<number, QuestDetails["areas"][number]>();
  for (const s of all<{ area: number; kind: SpotKind; table_id: number; uses: string }>("SELECT * FROM spots WHERE quest = ? ORDER BY area", id)) {
    if (!areas.has(s.area)) areas.set(s.area, { area: s.area, spots: [] });
    areas.get(s.area)!.spots.push({ kind: s.kind, uses: JSON.parse(s.uses), drops: dropsOf(s.table_id) });
  }
  const beside = (way: number) => one<{ slug: string; name: string }>(
    "SELECT slug, name FROM quests WHERE place_in_list = ? AND counter = ?", place_in_list + way, counter) ?? null;
  return {
    ...quest, monsters,
    twin: quest.twin ? one<NonNullable<QuestDetails["twin"]>>("SELECT slug, name, counter, stars, level FROM quests WHERE id = ?", quest.twin) ?? null : null,
    rewards: rewards.map(({ always_item, always_count, table_id, ...r }) => ({
      ...r, always: always_item ? { item: always_item, count: always_count } : null, drops: dropsOf(table_id),
    })),
    gift: gift ? { item: gift, count: gift.count, chance: 100 } : null,
    carves: monsters.map((m) => ({ monster: m.name, slug: m.slug, large: Boolean(m.large), parts: carvesOf(m.id, level) })).filter((m) => m.parts.length),
    areas: [...areas.values()],
    supplies: all(`SELECT i.id, i.slug, i.name, i.rarity, i.icon, i.tint, s.count FROM supplies s JOIN items i ON i.id = s.item WHERE s.quest = ?`, id),
    before: beside(-1), after: beside(1),
  };
}
