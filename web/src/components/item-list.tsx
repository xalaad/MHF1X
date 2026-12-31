"use client";

import { useDeferredValue, useEffect, useState } from "react";
import { ALWAYS, EFFECTS } from "@/data/effects";
import { ITEM_GROUPS, itemGroup, term } from "@/lib/labels";
import type { ItemRow } from "@/lib/types";
import { Find } from "./find";
import { ItemIcon } from "./item-icon";
import { ItemLink } from "./item-link";
import { showItem } from "./item-sheet";
import { Pick } from "./pick";
import words from "#locale/items.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.itemList;

type Column = "id" | "name" | "rarity" | "carry" | "buy" | "sell";
const COLUMNS: { id: Column; name: string; className: string }[] = [
  { id: "rarity", name: texts.rarity, className: "max-sm:hidden w-20" }, { id: "carry", name: texts.carry, className: "max-md:hidden w-20" },
  { id: "buy", name: texts.buy, className: "max-md:hidden w-24" }, { id: "sell", name: texts.sell, className: "w-20 sm:w-24" },
];
const RARITIES = [1, 2, 3, 4, 5, 6, 7];

/** What an item does, short enough for a line. */
const inShort = (item: ItemRow) => EFFECTS[item.id]?.slice(0, 2).map((e) => (e.value === ALWAYS ? e.name : `${e.name} ${e.value}`)).join(", ");

/** The item box: every item with its icon, to sort and to sift. A row opens the item at the side. */
export function ItemList({ items }: { items: ItemRow[] }) {
  const [text, setText] = useState("");
  const [group, setGroup] = useState("");
  const [rarity, setRarity] = useState("");
  const [sort, setSort] = useState<{ by: Column; down: boolean }>({ by: "id", down: false }); // the order of the game's own box
  useEffect(() => setGroup(ITEM_GROUPS.find((g) => g === new URLSearchParams(location.search).get("kind")) ?? ""), []); // from the menu
  const wanted = useDeferredValue(text).trim().toLowerCase();
  const found = items.filter((item) => (!rarity || item.rarity === Number(rarity)) && (!group || itemGroup(item) === group) && item.name.toLowerCase().includes(wanted));
  const { by } = sort;
  found.sort((a, b) => (by === "name" ? a.name.localeCompare(b.name) : a[by] - b[by]));
  if (sort.down) found.reverse();

  const head = (id: Column, name: string, className: string) => (
    <th key={id} scope="col" aria-sort={sort.by === id ? (sort.down ? "descending" : "ascending") : undefined} className={className}>
      <button type="button" onClick={() => setSort({ by: id, down: by === id ? !sort.down : id !== "name" })}>
        {name}<span aria-hidden="true" className={sort.by === id ? "" : "invisible"}>{sort.down ? "▼" : "▲"}</span>
      </button>
    </th>
  );
  return (
    <>
      <div className="grid grid-cols-2 items-center gap-2 sm:grid-cols-[1.4fr_1fr_1fr_auto]">
        <Find label={texts.findAnItem} value={text} onChange={setText} placeholder={texts.findAnItem} className="max-sm:col-span-2" />
        <Pick label={texts.kind} value={group} onChange={setGroup} options={[{ value: "", label: texts.everyKind }, ...ITEM_GROUPS.map((g) => ({ value: g, label: term(g) }))]} />
        <Pick label={texts.rarity} value={rarity} onChange={setRarity} options={[{ value: "", label: texts.anyRarity }, ...RARITIES.map((n) => ({ value: String(n), label: fillIn(texts.rarityN, { n }) }))]} />
        <p className="numbers text-dust max-sm:col-span-2 sm:min-w-20 sm:text-right" role="status">{countOf(texts.nItems, found.length)}</p>
      </div>
      <div className="panel mt-3">
        <table className="ledger">
          <thead><tr>{head("name", texts.item, "")}{COLUMNS.map((c) => head(c.id, c.name, `number ${c.className}`))}</tr></thead>
          <tbody>
            {found.map((item) => (
              <tr key={item.id} onClick={(event) => !(event.target as HTMLElement).closest("a") && showItem(item.id)} className="cursor-pointer">
                <td>
                  <span className="flex items-center gap-3">
                    <ItemIcon item={item} />
                    <span className="min-w-0 flex-1">
                      <ItemLink item={item} className="font-bold hover:text-note" />
                      <span className={`block truncate text-base leading-tight ${inShort(item) ? "text-jade" : "text-dust"}`}>{inShort(item) ?? item.text}</span>
                    </span>
                  </span>
                </td>
                <td className={`number max-sm:hidden rarity-${item.rarity}`}><span className="text-(--rarity)">{item.rarity}</span></td>
                <td className="number max-md:hidden">{item.carry}</td>
                <td className="number max-md:hidden">{item.buy ? `${item.buy}z` : <span className="text-dust">–</span>}</td>
                <td className="number">{item.sell ? `${item.sell}z` : <span className="text-dust">–</span>}</td>
              </tr>
            ))}
          </tbody>
        </table>
        {!found.length && <p className="p-3">{texts.noItemFitsTryFewer}</p>}
      </div>
    </>
  );
}
