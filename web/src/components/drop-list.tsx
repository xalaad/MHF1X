"use client";

import { chanceText } from "@/lib/labels";
import { perQuest as inOneQuest, roundChance } from "@/lib/odds";
import { useWanted } from "@/lib/plan";
import type { Drop } from "@/lib/types";
import { Icon } from "./icons";
import { ItemIcon } from "./item-icon";
import { ItemLink } from "./item-link";
import words from "#locale/monsters.json" with { type: "json" };

const texts = words.dropList;

const COLOURS: [number, string][] = [[100, "text-note"], [25, "text-jade"], [10, "text-bone"], [5, "text-much"], [0, "text-most"]];
export const chanceColour = (percent: number) => COLOURS.find(([from]) => percent >= from)![1];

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
  return useWanted().has(item) ? <span role="img" aria-label={texts.onYourWishlist} title={texts.onYourWishlist} className="ml-1 inline-block align-[-.1em] text-note"><Icon name="mod" className="size-4 fill-note" /></span> : null;
}

interface Props {
  drops: Drop[];
  /** The row that comes in any case, so its own chance is only for one more. */
  always?: { item: number; count: number } | null;
  /** The table is rolled several times: say how likely a row is in the whole quest. */
  perQuest?: boolean;
}

/** What a table gives, a line for each item. */
export const DropList = ({ drops, always, perQuest = false }: Props) => (
  <table className="ledger">
    {perQuest && <thead><tr><th scope="col">{texts.item}</th><th scope="col" className="number w-20" title={texts.theChanceToGetIt}>{texts.inAQuest}</th><th scope="col" className="number w-16" title={texts.theChanceForEachReward}>{texts.each}</th></tr></thead>}
    <tbody>
      {drops.map(({ item, count, chance }, i) => {
        const sure = always && item?.id === always.item && count === always.count;
        return (
          <tr key={i}>
            <td>
              <span className="flex items-center gap-2.5 leading-tight">
                <ItemIcon item={item} />
                {item ? <span><ItemLink item={item} className="hover:text-note hover:underline" />{count > 1 && <strong className="numbers"> ×{count}</strong>}<Wanted item={item.id} /></span> : <span className="text-dust">{texts.nothing}</span>}
              </span>
            </td>
            {perQuest && <td className="number font-bold">{sure ? <span className="text-note">{texts.always}</span> : item && roundChance(inOneQuest(chance))}</td>}
            <td className={`number w-16 ${perQuest ? "text-base text-dust" : `font-bold ${sure ? "text-note" : chanceColour(chance)}`}`}>{sure && !perQuest ? texts.always : chanceText(chance)}</td>
          </tr>
        );
      })}
    </tbody>
  </table>
);
