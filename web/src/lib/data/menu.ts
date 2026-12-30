// What the menu shows beside the names of the pages: pictures and short ways into them.
import { CLASSES, ITEM_GROUPS, itemGroup, RANK_ORDER, rankOf } from "../labels";
import { monsterPicture, setPicture, weaponPicture } from "../paths";
import type { ItemName, Rank } from "../types";
import { armorSets, bestWeapons, weaponCounts } from "./gear";
import { itemLines } from "./items";
import { monsterLines } from "./monsters";
import { questLines } from "./quests";

export interface Way {
  href: string;
  name: string;
  note?: string;
  picture?: string;
  item?: Pick<ItemName, "icon" | "tint">;
}

export interface Menu {
  monsters: Way[];
  ranks: { rank: Rank; count: number; stars: number[]; picture: string }[];
  weapons: Way[];
  sets: Way[];
  items: Way[];
  /** The icons of the pages under Town and Mod. */
  pages: Record<string, Pick<ItemName, "icon" | "tint">>;
}

const MONSTERS = ["rathian", "rathalos", "khezu", "gravios", "diablos", "monoblos", "yian-kut-ku", "gypceros", "velocidrome", "plesioth", "cephadrome", "kirin", "lao-shan-lung", "fatalis"];
const SETS = ["Rathalos", "Kirin", "Rathian", "Gravios", "Khezu", "Diablo", "Basarios", "Monoblos"];
/** Who stands for a rank. */
const PREY: Partial<Record<Rank, string>> = { village: "yian-kut-ku", low: "rathian", high: "gravios", g: "fatalis", event: "yian-garuga", treasure: "felyne", training: "velocidrome" };
const SIGNS: Record<string, string> = {
  "/kitchen/": "Gourmet Steak", "/farm/": "Iron Pickaxe", "/gathering-hall/": "Guild Ticket",
  "/patcher/": "Whetstone", "/mhx/": "Map", "/features/": "Alchemy Guide", "/changelog/": "Commendation",
};

let made: Menu | undefined;

export function menu(): Menu {
  if (made) return made;
  const items = itemLines();
  const icon = (name: string) => { const { icon, tint } = items.find((i) => i.name === name)!; return { icon, tint }; };
  const ranks = Map.groupBy(questLines(), rankOf);
  const counts = weaponCounts();
  const known = new Map(monsterLines().map((m) => [m.slug, m]));
  const sets = armorSets();
  return (made = {
    monsters: MONSTERS.flatMap((slug) => known.get(slug) ?? []).map((m) => ({ href: `/monsters/${m.slug}/`, name: m.name, picture: monsterPicture(m.slug, "small") })),
    ranks: RANK_ORDER.flatMap((rank) => { const list = ranks.get(rank); return list ? [{ rank, count: list.length, stars: [...new Set(list.map((q) => q.stars))].sort((a, b) => a - b), picture: monsterPicture(PREY[rank] ?? "rathalos", "small") }] : []; }),
    weapons: CLASSES.map(({ name, slug }) => ({ href: `/weapons/${slug}/`, name, note: `${counts.find((c) => c.class === name)!.count} weapons`, picture: weaponPicture(bestWeapons(name, 1)[0].model) })),
    sets: SETS.flatMap((name) => { const set = sets.find((s) => s.name === name && s.slug.endsWith("-blademaster")); return set ? [{ href: `/armor/?wear=${set.pieces.join("-")}`, name, picture: setPicture(set.slug, "male") }] : []; }),
    items: ITEM_GROUPS.map((group) => { const all = items.filter((i) => itemGroup(i) === group).sort((a, b) => a.id - b.id); return { href: `/items/?kind=${encodeURIComponent(group)}`, name: group, note: `${all.length} items`, item: { icon: all[0].icon, tint: all[0].tint } }; }),
    pages: Object.fromEntries(Object.entries(SIGNS).map(([href, name]) => [href, icon(name)])),
  });
}
