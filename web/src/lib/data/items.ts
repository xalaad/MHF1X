import { areaName, capital, PARTS, rankOf, RANKS, ranksOf, SPOTS } from "../labels";
import { weaponPath, weaponPicture } from "../paths";
import type { Counter, ItemDetails, ItemRow, Level, Part, Source, SpotKind, Use } from "../types";
import { all, one } from "./db";
import { nameOf } from "./drops";
import { pieceLook } from "./gear";
import words from "#locale/data.json" with { type: "json" };
import { fillIn } from "../text.ts";

const texts = words.items;

export const itemLines = () => all<ItemRow>("SELECT * FROM items ORDER BY name, id").map((item) => ({ ...item, name: nameOf(item.id) }));

const byChance = (a: Source, b: Source) => (b.chance ?? 0) - (a.chance ?? 0);

/** Every way to get an item, the best chance of each kind first. */
export function sourcesOf(item: number): Source[] {
  // The same chance in several ranks is one line
  const together = <Row extends { counter: Counter; level: Level }>(rows: Row[], key: (row: Row) => string, source: (row: Row) => Omit<Source, "ranks">): Source[] =>
    [...Map.groupBy(rows, key).values()].map((same) => ({ ...source(same[0]), ranks: ranksOf(same) }));

  const carves = together(all<{ name: string; slug: string; part: string; counter: Counter; level: Level; count: number; chance: number }>(`
    SELECT DISTINCT m.name, m.slug, c.part, q.counter, q.level, d.count, d.chance FROM drops d JOIN carves c ON c.table_id = d.table_id JOIN monsters m ON m.id = c.monster
    JOIN quest_monsters x ON x.monster = m.id JOIN quests q ON q.id = x.quest AND q.level = c.level WHERE d.item = ? AND q.counter <> 'training'`, item),
    (c) => `${c.slug} ${c.part} ${c.count} ${c.chance}`,
    (c) => ({ kind: "carve", title: c.name, note: c.part === "Fallen shell" ? c.part : fillIn(texts.carvePart, { part: c.part.toLowerCase() }), path: `/monsters/${c.slug}/`, count: c.count, chance: c.chance }));
  const rewards = all<{ name: string; slug: string; counter: Counter; stars: number; level: Level; condition: string; monster: string | null; count: number; chance: number }>(`
    SELECT q.name, q.slug, q.counter, q.stars, q.level, r.condition, m.name AS monster, d.count,
      CASE WHEN r.always_item = d.item AND r.always_count = d.count THEN 100 ELSE d.chance END AS chance
    FROM drops d JOIN rewards r ON r.table_id = d.table_id JOIN quests q ON q.id = r.quest LEFT JOIN monsters m ON m.id = r.monster WHERE d.item = ?`, item)
    .map((r): Source => ({
      kind: "reward", title: r.name, note: capital(r.monster ? `${r.monster} ${r.condition}` : r.condition), stars: r.stars,
      path: `/quests/${r.slug}/`, ranks: [rankOf(r)], count: r.count, chance: r.chance }));
  const spots = together(all<{ place: string; area: number; counter: Counter; level: Level; kind: SpotKind; count: number; chance: number }>(`
    SELECT DISTINCT q.place, s.area, q.counter, q.level, s.kind, d.count, d.chance FROM drops d JOIN spots s ON s.table_id = d.table_id JOIN quests q ON q.id = s.quest
    WHERE d.item = ? AND q.counter <> 'training'`, item),
    (s) => `${s.place} ${s.area} ${s.kind} ${s.count} ${s.chance}`,
    (s) => ({ kind: "spot", title: `${s.place}, ${areaName(s.area).toLowerCase()}`, note: SPOTS[s.kind], path: null, count: s.count, chance: s.chance }));
  const mixes = all<{ a: string; b: string }>("SELECT a.name AS a, b.name AS b FROM mixes m JOIN items a ON a.id = m.first JOIN items b ON b.id = m.second WHERE m.result = ?", item)
    .map((m): Source => ({ kind: "mix", title: `${m.a} + ${m.b}`, note: texts.combine, path: null, ranks: [], count: 1, chance: null }));
  const gifts = all<{ name: string; slug: string; counter: Counter; stars: number; level: Level; count: number }>("SELECT q.name, q.slug, q.counter, q.stars, q.level, g.count FROM gifts g JOIN quests q ON q.id = g.quest WHERE g.item = ?", item)
    .map((g): Source => ({ kind: "gift", title: g.name, note: texts.giftOfTheVillageChief, path: `/quests/${g.slug}/`, ranks: [rankOf(g)], stars: g.stars, count: g.count, chance: 100 }));
  const supplies = all<{ n: number }>("SELECT count(*) AS n FROM supplies WHERE item = ?", item)[0].n;
  const supply: Source[] = supplies ? [{ kind: "supply", title: texts.supplyBox, note: fillIn(texts.inSuppliesQuestsForThe, { supplies }), path: null, ranks: [], count: 1, chance: null }] : [];
  const price = one<{ buy: number }>("SELECT buy FROM items WHERE id = ?", item)?.buy;
  const shop: Source[] = price ? [{ kind: "shop", title: texts.shop, note: fillIn(texts.priceZEachWhatIt, { price }), path: null, ranks: [], count: 1, chance: null }] : [];
  return [...gifts, ...carves.sort(byChance), ...rewards.sort(byChance), ...spots.sort(byChance), ...mixes, ...shop, ...supply];
}

function usesOf(item: number): Use[] {
  const weapons = all<{ name: string; slug: string; class: string; model: number; how: string; count: number }>(
    "SELECT w.name, w.slug, w.class, w.model, c.how, c.count FROM weapon_costs c JOIN weapons w ON w.id = c.weapon WHERE c.item = ? ORDER BY w.rarity, w.id", item)
    .map((w): Use => ({ name: w.name, kind: w.class, path: weaponPath(w), picture: weaponPicture(w.model), upgrade: w.how === "upgrade", count: w.count }));
  const armor = all<{ name: string; slug: string; part: Part; male: number | null; female: number | null; count: number }>(
    "SELECT a.name, a.slug, a.part, a.male, a.female, c.count FROM armor_costs c JOIN armor a ON a.id = c.piece WHERE c.item = ? ORDER BY a.rarity, a.id", item)
    .map((a): Use => ({ name: a.name, kind: PARTS[a.part], path: `/armor/${a.slug}/`, picture: pieceLook(a), upgrade: false, count: a.count }));
  const mixes = all<{ name: string; slug: string; icon: number; tint: number }>(
    "SELECT DISTINCT i.name, i.slug, i.icon, i.tint FROM mixes m JOIN items i ON i.id = m.result WHERE ? IN (m.first, m.second)", item)
    .map((m): Use => ({ name: m.name, kind: "Combine", path: `/items/${m.slug}/`, picture: null, item: { icon: m.icon, tint: m.tint }, upgrade: false, count: 1 }));
  return [...weapons, ...armor, ...mixes];
}

const details = (item: Omit<ItemDetails, "sources" | "uses"> | undefined): ItemDetails | null =>
  item ? { ...item, sources: sourcesOf(item.id), uses: usesOf(item.id) } : null;

export const itemBySlug = (slug: string) => details(one("SELECT * FROM items WHERE slug = ?", slug));
export const itemById = (id: number) => details(one("SELECT * FROM items WHERE id = ?", id));

/** A source in words, for descriptions. */
export const inWords = (source: Source) =>
  `${source.title}${source.ranks.length ? ` (${source.ranks.map((rank) => RANKS[rank]).join(", ")}${source.chance ? `, ${source.chance}%` : ""})` : ""}`;
