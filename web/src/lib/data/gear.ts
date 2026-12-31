import { armorPicture } from "../paths";
import { stageOf } from "../labels";
import type { Cost, Counter, Craft, Hunter, ItemName, Level, Need, Part, Piece, Tree } from "../types";
import { all, one } from "./db";

export interface WeaponLine {
  id: number;
  slug: string;
  name: string;
  class: string;
  model: number;
  rarity: number;
  attack: number;
  shown_attack: number;
  special: Record<string, number>;
  /** How long each colour is: red, orange, yellow, green, blue, white. Bowguns have none. */
  sharpness: number[] | null;
  /** With the skill Sharpness +1. */
  sharpness_plus: number[] | null;
  /** What the smith needs: to make it, or for the last upgrade to it. */
  needs: Need[];
  price: number;
  /** The weapons it becomes. */
  into: number[];
  /** Whether the smith makes it without another weapon. */
  forged: boolean;
}

export interface WeaponDetails extends Omit<WeaponLine, "into" | "forged" | "needs" | "price"> {
  defense: number;
  buy: number;
  forge: number;
  text: string;
  ways: Way[];
  into: { slug: string; name: string; class: string; model: number; rarity: number; shown_attack: number }[];
}

/** One way to a weapon: the first is forged, the others are upgrades. */
export interface Way {
  steps: { id: number; slug: string; name: string; class: string; model: number; rarity: number; costs: Cost[]; price: number }[];
  total: Cost[];
  price: number;
}

const COSTS = "SELECT i.id, i.slug, i.name, i.rarity, i.icon, i.tint, c.count FROM";
const costs = (rows: (ItemName & { count: number })[]): Cost[] => rows.map(({ count, ...item }) => ({ item, count }));
const weaponCosts = (weapon: number, how: "create" | "upgrade") =>
  costs(all(`${COSTS} weapon_costs c JOIN items i ON i.id = c.item WHERE c.weapon = ? AND c.how = ?`, weapon, how));

/** All costs of a list, each item once. */
export function addedUp(lists: Cost[][]): Cost[] {
  const total = new Map<number, Cost>();
  for (const { item, count } of lists.flat()) total.set(item.id, { item, count: (total.get(item.id)?.count ?? 0) + count });
  return [...total.values()].sort((a, b) => b.item.rarity - a.item.rarity || b.count - a.count);
}

export function weaponLines(klass: string): WeaponLine[] {
  const rows = all<Omit<WeaponLine, "special" | "sharpness" | "sharpness_plus" | "into" | "forged" | "needs"> & { special: string; sharpness: string | null; sharpness_plus: string | null; into_json: string; forged: number }>(`
    SELECT w.id, w.slug, w.name, w.class, w.model, w.rarity, w.attack, w.shown_attack, w.special, w.sharpness, w.sharpness_plus, w.forge AS price,
      (SELECT json_group_array(becomes) FROM upgrades WHERE weapon = w.id) AS into_json,
      EXISTS (SELECT 1 FROM weapon_costs WHERE weapon = w.id AND how = 'create') AS forged
    FROM weapons w WHERE w.class = ? ORDER BY w.id`, klass);
  return rows.map(({ into_json, special, sharpness, sharpness_plus, forged, ...w }) => ({
    ...w, special: JSON.parse(special), sharpness: sharpness && JSON.parse(sharpness), sharpness_plus: sharpness_plus && JSON.parse(sharpness_plus),
    into: JSON.parse(into_json), forged: Boolean(forged), needs: weaponCosts(w.id, forged ? "create" : "upgrade").map(({ item, count }): Need => [item.id, count, item.name]),
  }));
}

export const weaponCounts = () => all<{ class: string; count: number; model: number }>(
  "SELECT class, count(*) AS count, max(CASE WHEN rarity >= 4 THEN model END) AS model FROM weapons GROUP BY class");

/** The strongest weapons of each class, for its card. */
export const bestWeapons = (klass: string, count: number) =>
  all<{ slug: string; name: string; model: number; rarity: number; shown_attack: number }>(`SELECT slug, name, max(model) AS model, rarity, shown_attack FROM weapons
    WHERE class = ? GROUP BY model ORDER BY rarity DESC, shown_attack DESC LIMIT ?`, klass, count);

/** The most that any weapon of the class has: its attack, and each element and ailment. */
export function classBest(klass: string) {
  const best: Record<string, number> = {};
  for (const { shown_attack, special } of weaponLines(klass)) {
    for (const [name, value] of Object.entries({ attack: shown_attack, ...special })) best[name] = Math.max(best[name] ?? 0, value);
  }
  return best;
}

const TARGETS = 6;

/** For each element, the large monsters it is best against; for each ailment, those that need least of it. */
export const targetsOf = (special: Record<string, number>) => Object.keys(special).map((name) => ({
  name,
  monsters: ["fire", "water", "thunder", "dragon"].includes(name)
    ? all<{ slug: string; name: string }>(`SELECT m.slug, m.name FROM monsters m JOIN states s ON s.monster = m.id AND s.state = 'normal', json_each(s.best) e
        WHERE m.large AND e.value = ? ORDER BY (SELECT max(${name}) FROM hitzones WHERE monster = m.id AND state = 'normal') DESC, m.name LIMIT ${TARGETS}`, name)
    : all<{ slug: string; name: string }>(`SELECT m.slug, m.name FROM ailments a JOIN monsters m ON m.id = a.monster WHERE a.name = ? ORDER BY a.needs, m.name LIMIT ${TARGETS}`, name),
})).filter((t) => t.monsters.length);

type StepRow = { id: number; slug: string; name: string; class: string; model: number; rarity: number; forge: number };

/** Every way to a weapon: forged as it is, or from each weapon before it that can be forged. The shortest first. */
function waysTo(target: StepRow): Way[] {
  const ways: Way[] = [];
  const walk = (at: StepRow, after: Way["steps"], seen: Set<number>) => {
    const create = weaponCosts(at.id, "create");
    const step = { id: at.id, slug: at.slug, name: at.name, class: at.class, model: at.model, rarity: at.rarity, price: at.forge };
    if (create.length) {
      const steps = [{ ...step, costs: create }, ...after];
      ways.push({ steps, total: addedUp(steps.map((s) => s.costs)), price: steps.reduce((sum, s) => sum + s.price, 0) });
    }
    const upgrade = weaponCosts(at.id, "upgrade");
    const before = all<StepRow>("SELECT w.id, w.slug, w.name, w.class, w.model, w.rarity, w.forge FROM upgrades u JOIN weapons w ON w.id = u.weapon WHERE u.becomes = ?", at.id);
    if (!create.length && !before.length) {     // the start of a tree: sold, found or given
      ways.push({ steps: [{ ...step, costs: [], price: 0 }, ...after], total: addedUp(after.map((s) => s.costs)), price: after.reduce((sum, s) => sum + s.price, 0) });
    }
    for (const parent of before) {
      if (!seen.has(parent.id)) walk(parent, [{ ...step, costs: upgrade }, ...after], new Set([...seen, parent.id]));
    }
  };
  walk(target, [], new Set([target.id]));
  return ways.sort((a, b) => a.steps.length - b.steps.length);
}

export function weaponBySlug(slug: string): WeaponDetails | null {
  const row = one<Omit<WeaponDetails, "special" | "sharpness" | "sharpness_plus" | "ways" | "into"> & { special: string; sharpness: string | null; sharpness_plus: string | null }>("SELECT * FROM weapons WHERE slug = ?", slug);
  return row ? {
    ...row, special: JSON.parse(row.special), sharpness: row.sharpness && JSON.parse(row.sharpness), sharpness_plus: row.sharpness_plus && JSON.parse(row.sharpness_plus), ways: waysTo(row),
    into: all("SELECT w.slug, w.name, w.class, w.model, w.rarity, w.shown_attack FROM upgrades u JOIN weapons w ON w.id = u.becomes WHERE u.weapon = ?", row.id),
  } as WeaponDetails : null;
}

/** Every weapon with what the smith needs, for the profile of a hunter. */
export function weaponCrafts(): Craft[] {
  const needs = Map.groupBy(all<{ weapon: number; how: string; item: number; count: number }>("SELECT weapon, how, item, count FROM weapon_costs"), (c) => `${c.weapon} ${c.how}`);
  const before = Map.groupBy(all<{ weapon: number; becomes: number }>("SELECT weapon, becomes FROM upgrades"), (u) => u.becomes);
  const listed = (key: string) => (needs.get(key) ?? []).map(({ item, count }): [number, number] => [item, count]);
  return all<Omit<Craft, "create" | "upgrade" | "from">>("SELECT id, slug, name, class, model, rarity, forge FROM weapons ORDER BY id")
    .map((w) => ({ ...w, create: listed(`${w.id} create`), upgrade: listed(`${w.id} upgrade`), from: (before.get(w.id) ?? []).map((u) => u.weapon) }));
}

export const allWeapons = () => all<{ slug: string; class: string }>("SELECT slug, class FROM weapons");

interface PieceRow {
  id: number; slug: string; name: string; part: Part; rarity: number; defense: number; fire: number; water: number; thunder: number; dragon: number;
  blademaster: number; gunner: number; male: number | null; female: number | null; buy: number; forge: number; text: string; skills: string; needs: string;
}

const PIECES = `SELECT a.*, coalesce((SELECT json_group_array(json_array(tree, points)) FROM armor_skills WHERE piece = a.id), '[]') AS skills,
  coalesce((SELECT json_group_array(json_array(item, count)) FROM armor_costs WHERE piece = a.id), '[]') AS needs FROM armor a`;

let itemStages: Map<number, number> | undefined;

/** The earliest stage at which each item can be had, also by combining. */
function stages(): Map<number, number> {
  if (itemStages) return itemStages;
  const found = new Map<number, number>();
  const rows = all<{ item: number; counter: Counter; stars: number; level: Level }>(`
    SELECT DISTINCT d.item, q.counter, q.stars, q.level FROM drops d JOIN carves c ON c.table_id = d.table_id JOIN quest_monsters x ON x.monster = c.monster
      JOIN quests q ON q.id = x.quest AND q.level = c.level WHERE q.counter <> 'training'
    UNION SELECT d.item, q.counter, q.stars, q.level FROM drops d JOIN rewards r ON r.table_id = d.table_id JOIN quests q ON q.id = r.quest
    UNION SELECT r.always_item, q.counter, q.stars, q.level FROM rewards r JOIN quests q ON q.id = r.quest
    UNION SELECT d.item, q.counter, q.stars, q.level FROM drops d JOIN spots s ON s.table_id = d.table_id JOIN quests q ON q.id = s.quest WHERE q.counter <> 'training'
    UNION SELECT g.item, q.counter, q.stars, q.level FROM gifts g JOIN quests q ON q.id = g.quest`);
  for (const { item, ...quest } of rows) if (item !== null) found.set(item, Math.min(found.get(item) ?? Infinity, stageOf(quest)));
  const mixes = all<{ result: number; first: number; second: number }>("SELECT result, first, second FROM mixes");
  for (let changed = true; changed;) {
    changed = false;
    for (const { result, first, second } of mixes) {
      const stage = Math.max(found.get(first) ?? Infinity, found.get(second) ?? Infinity);
      if (stage < (found.get(result) ?? Infinity)) { found.set(result, stage); changed = true; }
    }
  }
  // From fishing, the farm or people, whose chances are not in the data: their rarity has to do
  for (const { id, rarity } of all<{ id: number; rarity: number }>("SELECT id, rarity FROM items")) if (!found.has(id)) found.set(id, Math.max(0, rarity - 2));
  return (itemStages = found);
}

const pieceStage = (needs: Piece["needs"]) => (needs.length ? Math.max(...needs.map(([item]) => stages().get(item)!)) : null);

const pieceOf = (a: PieceRow): Piece => ({
  stage: pieceStage(JSON.parse(a.needs)),
  id: a.id, slug: a.slug, name: a.name, part: a.part, rarity: a.rarity, defense: a.defense, resistance: [a.fire, a.water, a.thunder, a.dragon],
  blademaster: Boolean(a.blademaster), gunner: Boolean(a.gunner), looks: [a.male, a.female], skills: JSON.parse(a.skills), needs: JSON.parse(a.needs), forge: a.forge,
});

export const pieceLook = (a: { part: Part; male: number | null; female: number | null }) =>
  a.male !== null ? armorPicture("male", a.part, a.male) : a.female !== null ? armorPicture("female", a.part, a.female) : null;

let pieces: Piece[] | undefined;
export const allPieces = () => (pieces ??= all<PieceRow>(`${PIECES} ORDER BY a.id`).map(pieceOf));

export const pieceCosts = (piece: number) => costs(all(`${COSTS} armor_costs c JOIN items i ON i.id = c.item WHERE c.piece = ?`, piece));

export interface ArmorSet {
  id: number;
  slug: string;
  name: string;
  hunter: Hunter | "both";
  pieces: number[];
}

export const armorSets = () => all<Omit<ArmorSet, "pieces"> & { list: string }>(
  "SELECT s.*, (SELECT json_group_array(piece) FROM set_pieces WHERE set_id = s.id) AS list FROM armor_sets s ORDER BY s.id")
  .map(({ list, ...set }): ArmorSet => ({ ...set, pieces: JSON.parse(list) }));

export function pieceBySlug(slug: string) {
  const row = one<PieceRow>(`${PIECES} WHERE a.slug = ?`, slug);
  if (!row) return null;
  const sets = all<{ name: string; hunter: string; list: string }>(`SELECT s.name, s.hunter, (SELECT json_group_array(json_object('slug', a.slug, 'name', a.name, 'part', a.part, 'rarity', a.rarity,
    'male', a.male, 'female', a.female)) FROM set_pieces x JOIN armor a ON a.id = x.piece WHERE x.set_id = s.id) AS list
    FROM armor_sets s JOIN set_pieces p ON p.set_id = s.id WHERE p.piece = ?`, row.id);
  return {
    ...pieceOf(row), text: row.text, buy: row.buy, forge: row.forge, costs: pieceCosts(row.id),
    sets: sets.map(({ list, ...set }) => ({ ...set, pieces: JSON.parse(list) as { slug: string; name: string; part: Part; rarity: number; male: number | null; female: number | null }[] })),
  };
}

export function skillTrees(): Tree[] {
  const skills = all<{ tree: number; points: number; name: string }>("SELECT * FROM skills ORDER BY tree, points");
  return all<Omit<Tree, "skills">>("SELECT * FROM trees ORDER BY name")
    .map((tree) => ({ ...tree, skills: skills.filter((s) => s.tree === tree.id).map(({ points, name }) => ({ points, name })) }));
}
