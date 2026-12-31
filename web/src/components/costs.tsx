"use client";

import { useHunter } from "@/lib/hunter";
import { money } from "@/lib/labels";
import type { Cost, Need } from "@/lib/types";
import { ItemIcon } from "./item-icon";
import { ItemLink } from "./item-link";
import words from "#locale/weapons.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.costs;

/** How many are needed, and with a loaded save how many of them are in the box. */
function Count({ item, count }: { item: number; count: number }) {
  const hunter = useHunter();
  if (!hunter) return <strong className="numbers">×{count}</strong>;
  const have = hunter.items[item] ?? 0;
  return <strong className={`numbers whitespace-nowrap ${have >= count ? "text-jade" : "text-most"}`}>{have}/{count}</strong>;
}

export function Costs({ costs, className = "" }: { costs: Cost[]; className?: string }) {
  return (
    <ul className={className}>
      {costs.map(({ item, count }) => (
        <li key={item.id} className="flex min-h-8 items-center justify-between gap-3 border-b border-weave-light py-0.5 leading-tight"><span className="flex items-center gap-2"><ItemIcon item={item} size={18} /><ItemLink item={item} className="hover:text-note hover:underline" /></span><Count item={item.id} count={count} /></li>
      ))}
    </ul>
  );
}

const MOST_LINES = 7;

/** Materials in a hint, where nothing can be clicked. It stays small: the rest is behind the click. */
export function NeedList({ needs, price = 0, none = texts.theSmithDoesntMakeIt }: { needs: Need[]; price?: number; none?: string }) {
  if (!needs.length) return <p className="px-2 pb-1 text-base text-dust">{none}</p>;
  return (
    <ul className="px-2 pb-1">
      {needs.slice(0, needs.length > MOST_LINES ? MOST_LINES - 1 : MOST_LINES).map(([item, count, name]) => <li key={item} className="flex justify-between gap-3 py-0.5"><span>{name}</span><Count item={item} count={count} /></li>)}
      {needs.length > MOST_LINES && <li className="text-dust">{fillIn(texts.andNMore, { n: needs.length - MOST_LINES + 1 })}</li>}
      {price > 0 && <li className="numbers mt-1 border-t border-slate pt-1 text-base text-dust">{money(price)}</li>}
    </ul>
  );
}
