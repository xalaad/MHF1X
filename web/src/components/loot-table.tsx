"use client";

import Link from "next/link";
import type { Loot, LootCell } from "@/lib/data/monsters";
import { RANK_TEXT, RANKS, chanceText } from "@/lib/labels";
import { chanceColour, Wanted } from "./drop-list";
import { ItemIcon } from "./item-icon";
import { ItemLink } from "./item-link";
import { RankMark } from "./rank-mark";
import { Roller } from "./roller";
import words from "#locale/monsters.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.lootTable;

interface Props {
  name: string;
  loot: Loot;
  rank: number;
  onRank: (at: number) => void;
  group: number;
  onGroup: (at: number) => void;
}

/** Everything a monster gives, with the chances of all ranks side by side. The heading of a rank puts its best first. */
export function LootTable({ name, loot: { ranks, groups }, rank, onRank, group, onGroup }: Props) {
  if (!groups.length) return <p>{texts.itDropsNothing}</p>;
  const best = (cells: (LootCell | null)[]) => Math.max(...cells.map((cell) => cell?.chance ?? 0));
  return (
    <>
      <div className="mb-2 flex flex-wrap gap-1" role="group" aria-label={texts.whatToTake}>
        {groups.map((g, i) => <button key={g.id} type="button" className="choice m-0! px-2.5!" aria-pressed={i === group} onClick={() => onGroup(i)}>{g.title}</button>)}
      </div>
      <div className="mb-1 grid grid-cols-3 gap-1 sm:hidden" role="group" aria-label={texts.rank}>
        {ranks.map(({ rank: id }, at) => <button key={at} type="button" aria-pressed={at === rank} onClick={() => onRank(at)} className={`rank-head rank-${id}`}>{RANKS[id]}</button>)}
      </div>
      {groups.map((g, i) => (
        <table key={g.id} hidden={i !== group} className="numbers w-full table-fixed text-center leading-tight">
          <caption className="sr-only">{fillIn(texts.titleChanceOfEachItem, { title: g.title })}</caption>
          <colgroup><col className="sm:w-[34%]" />{ranks.map((_, at) => <col key={at} className={at === rank ? "max-sm:w-24" : "max-sm:hidden"} />)}</colgroup>
          <thead>
            <tr>
              <th scope="col" className="p-1 text-left align-bottom text-base font-normal text-dust">{g.notes[rank] || texts.notInThisRank}</th>
              {ranks.map(({ rank: id, where }, at) => (
                <th key={at} scope="col" className="p-0 align-bottom max-sm:hidden"><div className="@container">
                  <button type="button" aria-pressed={at === rank} aria-label={`${RANK_TEXT[id]}, ${where}`} title={`${RANK_TEXT[id]}: ${where}`} onClick={() => onRank(at)} className={`rank-head rank-${id}`}>{RANKS[id]}</button>
                </div></th>
              ))}
            </tr>
          </thead>
          <tbody>
            {[...g.rows].sort((a, b) => (b.cells[rank]?.chance ?? 0) - (a.cells[rank]?.chance ?? 0) || best(b.cells) - best(a.cells)).map(({ item, count, cells }) => {
              const here = cells[rank];
              return (
                <tr key={`${item?.id} ${count}`} className={`border-t border-weave-light ${item ? `rarity-${item.rarity}` : ""} ${here ? "" : "opacity-70 hover:opacity-100 max-sm:hidden"}`}>
                  <th scope="row" className="h-11 py-1 pr-2 text-left font-normal">
                    <span className="flex items-center gap-2.5"><ItemIcon item={item} />
                      <span className="min-w-0">{item ? <><ItemLink item={item} className="hover:text-note hover:underline" />{count > 1 && <strong> ×{count}</strong>}<Wanted item={item.id} /></> : <span className="text-dust">{texts.nothing}</span>}
                        {here?.quest && <span className="mt-0.5 block text-base text-dust"><RankMark rank={here.quest.rank} stars={here.quest.stars} /> <Link href={`/quests/${here.quest.slug}/`} prefetch={false} className="hover:text-bone hover:underline">{here.quest.name}</Link>{here.quests! > 1 && ` +${here.quests! - 1}`}</span>}
                      </span></span>
                  </th>
                  {cells.map((cell, at) => (
                    <td key={at} className={`relative ${at === rank ? "" : "max-sm:hidden"} ${at === rank ? "bg-pick/25 text-lg font-bold" : "text-base"} ${cell ? chanceColour(cell.chance) : "text-slate"}`}>
                      {cell ? chanceText(cell.chance) : "–"}
                      {cell && at === rank && <span aria-hidden="true" className="absolute bottom-0 left-0 h-0.75 bg-current" style={{ width: `${cell.chance}%` }} />}
                    </td>
                  ))}
                </tr>
              );
            })}
          </tbody>
        </table>
      ))}
      <p className="mt-2 text-base text-dust">{RANK_TEXT[ranks[rank].rank]}: {ranks[rank].where}</p>
      {ranks.map(({ hauls }, at) => hauls.length > 0 && (
        <details key={at} hidden={at !== rank} className="mt-2 border-t border-slate">
          <summary className="min-h-11 py-2 font-bold text-note">{fillIn(texts.tryYourLuckOnName, { name })}</summary>
          <Roller hauls={hauls} once={texts.carveIt} many={texts.carve100} />
        </details>
      ))}
    </>
  );
}
