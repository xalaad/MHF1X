// What the menu shows beside the names of the pages: pictures and short ways into them.
import { CLASSES, ITEM_GROUPS, itemGroup, RANK_ORDER, rankOf, term } from "../labels";
import { monsterPicture, setPicture, weaponPicture } from "../paths";
import type { ItemName, Rank } from "../types";
import { armorSets, bestWeapons, weaponCounts } from "./gear";
import { itemLines } from "./items";
import { monsterLines } from "./monsters";
import { questLines } from "./quests";
import words from "#locale/data.json" with { type: "json" };
import { fillIn } from "../text.ts";

const texts = words.menu;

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
  /** The icons of the pages that share a place in the menu. */
  pages: Record<string, Pick<ItemName, "icon" | "tint">>;
}

const MONSTERS = ["rathian", "rathalos", "khezu", "gravios", "diablos", "monoblos", "yian-kut-ku", "gypceros", "velocidrome", "plesioth", "cephadrome", "kirin", "lao-shan-lung", "fatalis"];
const SETS = ["rathalos", "kirin", "rathian", "gravios", "khezu", "diablo", "basarios", "monoblos"];
/** Who stands for a rank. */
const PREY: Partial<Record<Rank, string>> = { village: "yian-kut-ku", low: "rathian", high: "gravios", g: "fatalis", event: "yian-garuga", treasure: "felyne", training: "velocidrome" };
const SIGNS: Record<string, string> = {
  "/kitchen/": "gourmet-steak", "/farm/": "iron-pickaxe", "/gathering-hall/": "guild-ticket", "/sos/": "flash-bomb",
  "/patcher/": "whetstone", "/save-converter/": "book-of-combos-1", "/mhx/": "map", "/features/": "alchemy-guide", "/testing/": "binoculars", "/changelog/": "commendation", "/roadmap/": "organizer-guide",
  "/items/": "mega-potion",
};

let made: Menu | undefined;

export function menu(): Menu {
  if (made) return made;
  const items = itemLines();
  const icon = (slug: string) => { const { icon, tint } = items.find((i) => i.slug.replace(/-\d+$/, "") === slug)!; return { icon, tint }; };
  const ranks = Map.groupBy(questLines(), rankOf);
  const counts = weaponCounts();
  const known = new Map(monsterLines().map((m) => [m.slug, m]));
  const sets = armorSets();
  return (made = {
    monsters: MONSTERS.flatMap((slug) => known.get(slug) ?? []).map((m) => ({ href: `/monsters/${m.slug}/`, name: m.name, picture: monsterPicture(m.slug, "small") })),
    ranks: RANK_ORDER.flatMap((rank) => { const list = ranks.get(rank); return list ? [{ rank, count: list.length, stars: [...new Set(list.map((q) => q.stars))].sort((a, b) => a - b), picture: monsterPicture(PREY[rank] ?? "rathalos", "small") }] : []; }),
    weapons: CLASSES.map(({ name, slug }) => ({ href: `/weapons/${slug}/`, name: term(name), note: fillIn(texts.countWeapons, { count: counts.find((c) => c.class === name)!.count }), picture: weaponPicture(bestWeapons(name, 1)[0].model) })),
    sets: SETS.flatMap((slug) => { const set = sets.find((s) => s.slug === `${slug}-blademaster`); return set ? [{ href: `/armor/?wear=${set.pieces.join("-")}`, name: set.name, picture: setPicture(set.slug, "male") }] : []; }),
    items: ITEM_GROUPS.map((group) => { const all = items.filter((i) => itemGroup(i) === group).sort((a, b) => a.id - b.id); return { href: `/items/?kind=${encodeURIComponent(group)}`, name: term(group), note: fillIn(texts.nItems, { n: all.length }), item: { icon: all[0].icon, tint: all[0].tint } }; }),
    pages: Object.fromEntries(Object.entries(SIGNS).map(([href, slug]) => [href, icon(slug)])),
  });
}
