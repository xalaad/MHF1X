"use client";

import { useState } from "react";
import { perQuest as inOneQuest, roundChance } from "@/lib/odds";
import { useWanted } from "@/lib/plan";
import type { Drop } from "@/lib/types";
import { Icon } from "./icons";
import { ItemLink } from "./item-link";

const COLOURS: [number, string][] = [[100, "text-note"], [25, "text-jade"], [10, "text-bone"], [5, "text-much"], [0, "text-most"]];
export const chanceColour = (percent: number) => COLOURS.find(([from]) => percent >= from)![1];
export const chanceText = (percent: number) => `${percent < 1 ? "<1" : percent}%`;

/** A chance as a bar and a number, coloured by how rare it is. */
export function Chance({ percent }: { percent: number }) {
  return (
    <span className={`numbers flex w-28 shrink-0 items-center gap-2 ${chanceColour(percent)}`}>
      <span className="chance flex-1" aria-hidden="true"><span style={{ width: `${percent}%` }} /></span>
      <span className="w-12 text-right font-bold">{chanceText(percent)}</span>
    </span>
  );
}

/** Beside a material that is on the visitor's wishlist. */
export function Wanted({ item }: { item: number }) {
  return useWanted().has(item) ? <span role="img" aria-label="On your wishlist" title="On your wishlist" className="ml-1 inline-block align-[-.1em] text-note"><Icon name="mod" className="size-4 fill-note" /></span> : null;
}

interface Props {
  drops: Drop[];
  /** The row that comes in any case, so its own chance is only for one more. */
  always?: { item: number; count: number } | null;
  /** The table is rolled several times: say how likely a row is in the whole quest. */
  perQuest?: boolean;
}

/** What a table gives: a bar cut into the share of each item, and the items below it. Pointing at one lights up the other. */
export function DropList({ drops, always, perQuest = false }: Props) {
  const [at, setAt] = useState<number | null>(null);
  return (
    <div className="@container" onPointerLeave={() => setAt(null)}>
      <div className="share" aria-hidden="true">
        {drops.map(({ item, chance }, i) => <span key={i} onPointerEnter={() => setAt(i)} className={`${item ? `rarity-${item.rarity}` : "empty"} ${at === i ? "on" : ""}`} style={{ flexGrow: chance }} />)}
      </div>
      <ul className="gap-8 @2xl:columns-2">
        {drops.map(({ item, count, chance }, i) => {
          const sure = always && item?.id === always.item && count === always.count;
          return (
            <li key={i} onPointerEnter={() => setAt(i)} className={`flex min-h-9 break-inside-avoid items-center gap-2 border-b border-weave-light leading-tight pointer-coarse:min-h-11 ${at === i ? "bg-white/8" : ""} ${item ? `rarity-${item.rarity}` : ""}`}>
              <span aria-hidden="true" className={`gem ${item ? "" : "opacity-30"}`} />
              <span className="min-w-0 flex-1">
                {item ? <><ItemLink item={item} />{count > 1 && <strong className="numbers"> ×{count}</strong>}<Wanted item={item.id} /></> : <span className="text-dust">Nothing</span>}
                {sure && chance < 100 && <span className="block text-base text-dust">and {chance}% for each other reward</span>}
              </span>
              {perQuest && !sure && item && <span className="numbers text-base text-dust" title="The chance to get it at least once in the quest">{roundChance(inOneQuest(chance))}</span>}
              {sure ? <strong className="text-note">Always</strong> : <strong className={`numbers w-12 text-right ${chanceColour(chance)}`}>{chanceText(chance)}</strong>}
            </li>
          );
        })}
      </ul>
    </div>
  );
}
