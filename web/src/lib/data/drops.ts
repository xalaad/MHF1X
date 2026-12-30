import type { Drop, ItemName } from "../types";
import { all } from "./db";

interface Row extends ItemName {
  count: number;
  chance: number;
}

const kept = new Map<number, Drop[]>();
let names: Map<number, string> | null = null;

/** The name of an item. Different ones that share a name get a number, like the five Ruststones. */
export function nameOf(item: number): string {
  names ??= new Map(all<{ id: number; name: string }>(`
    SELECT id, name || CASE WHEN count(*) OVER same > 1 THEN ' (' || row_number() OVER (same ORDER BY id) || ' of ' || count(*) OVER same || ')' ELSE '' END AS name
    FROM items WINDOW same AS (PARTITION BY name)`).map((i) => [i.id, i.name]));
  return names.get(item)!;
}

/** Numbers the items of one list that share their name. */
export function tellApart<Entry extends { item: ItemName | null }>(list: Entry[]): Entry[] {
  const twins = (item: ItemName) => list.some((other) => other.item?.name === item.name && other.item.id !== item.id);
  return list.map((entry) => (entry.item && twins(entry.item) ? { ...entry, item: { ...entry.item, name: nameOf(entry.item.id) } } : entry));
}

/** The rows of a drop table, the best chance first. */
export function dropsOf(table: number): Drop[] {
  const known = kept.get(table);
  if (known) return known;
  const rows = all<Row>(`SELECT i.id, i.slug, i.name, i.rarity, i.icon, i.tint, d.count, d.chance FROM drops d LEFT JOIN items i ON i.id = d.item
    WHERE d.table_id = ? ORDER BY d.chance DESC`, table);
  const drops = tellApart(rows.map(({ count, chance, ...item }): Drop => ({ item: item.id ? item : null, count, chance })));
  kept.set(table, drops);
  return drops;
}
