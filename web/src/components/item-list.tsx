"use client";

import { useDeferredValue, useState } from "react";
import { plural } from "@/lib/labels";
import type { ItemName } from "@/lib/types";
import { Find } from "./find";
import { ItemLink } from "./item-link";

const RARITIES = [1, 2, 3, 4, 5, 6, 7];

export function ItemList({ items }: { items: ItemName[] }) {
  const [text, setText] = useState("");
  const [rarity, setRarity] = useState<number | null>(null);
  const wanted = useDeferredValue(text).trim().toLowerCase();
  const found = items.filter((item) => (!rarity || item.rarity === rarity) && item.name.toLowerCase().includes(wanted));
  return (
    <>
      <div className="flex flex-wrap items-center gap-3">
        <Find label="Find an item" value={text} onChange={setText} placeholder="Find an item" className="sm:max-w-sm" />
        <div className="scroll-row max-w-full" role="group" aria-label="Rarity">
          {RARITIES.map((n) => (
            <button key={n} type="button" aria-label={`Rarity ${n}`} aria-pressed={rarity === n} onClick={() => setRarity(rarity === n ? null : n)} className={`choice rarity-${n}`}>
              <span aria-hidden="true" className="mr-1.5 inline-block size-2.5 rotate-45 bg-(--rarity)" />{n}
            </button>
          ))}
        </div>
        <p className="text-dust" role="status">{plural(found.length, "item")}</p>
      </div>
      <ul className="mt-4 grid bg-weave/80 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
        {found.map((item) => (
          <li key={item.id} className="border-b border-weave-light [content-visibility:auto] [contain-intrinsic-size:auto_2.75rem]">
            <ItemLink item={item} className={`row rarity-${item.rarity}`}>
              <span aria-hidden="true" className="size-2.5 shrink-0 rotate-45 bg-(--rarity)" />{item.name}
            </ItemLink>
          </li>
        ))}
      </ul>
      {!found.length && <p className="p-3">No item fits. Try fewer letters or another rarity.</p>}
    </>
  );
}
