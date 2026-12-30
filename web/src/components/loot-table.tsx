"use client";

import Link from "next/link";
import type { Loot, LootCell } from "@/lib/data/monsters";
import { RANK_TEXT, RANKS } from "@/lib/labels";
import type { Rank } from "@/lib/types";
import { chanceColour, chanceText, Wanted } from "./drop-list";
import { ItemLink } from "./item-link";
import { Roller } from "./roller";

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
  if (!groups.length) return <p>It drops nothing.</p>;
  const best = (cells: (LootCell | null)[]) => Math.max(...cells.map((cell) => cell?.chance ?? 0));
  const isHall = (id: Rank) => id === "low" || id === "high" || id === "g";
  const inHall = ranks.filter((r) => isHall(r.rank)).length;
  const hallAt = ranks.findIndex((r) => isHall(r.rank));
  return (
    <>
      <div className="mb-2 flex flex-wrap gap-1" role="group" aria-label="What to take">
        {groups.map((g, i) => <button key={g.id} type="button" className="choice m-0! px-2.5!" aria-pressed={i === group} onClick={() => onGroup(i)}>{g.title}</button>)}
      </div>
      <div className="mb-1 grid grid-cols-3 gap-1 sm:hidden" role="group" aria-label="Rank">
        {ranks.map(({ rank: id }, at) => <button key={at} type="button" aria-pressed={at === rank} onClick={() => onRank(at)} className={`rank-head rank-${id}`}>{RANKS[id]}</button>)}
      </div>
      {groups.map((g, i) => (
        <table key={g.id} hidden={i !== group} className="numbers w-full table-fixed text-center leading-tight">
          <caption className="sr-only">{g.title}: chance of each item in percent</caption>
          <colgroup><col className="sm:w-[34%]" />{ranks.map((_, at) => <col key={at} className={at === rank ? "max-sm:w-24" : "max-sm:hidden"} />)}</colgroup>
          <thead>
            {inHall > 1 && (
              <tr aria-hidden="true" className="max-sm:hidden">
                {hallAt >= 0 && <td colSpan={hallAt + 1} />}<td colSpan={inHall} className="bg-weave-light text-base">Gathering Hall</td>
              </tr>
            )}
            <tr>
              <th scope="col" className="p-1 text-left align-bottom text-base font-normal text-dust">{g.notes[rank] || "Not in this rank"}</th>
              {ranks.map(({ rank: id, where }, at) => (
                <th key={at} scope="col" className="p-0 align-bottom max-sm:hidden"><div className="@container">
                  <button type="button" aria-pressed={at === rank} aria-label={`${RANK_TEXT[id]}, ${where}`} title={`${RANK_TEXT[id]}: ${where}`} onClick={() => onRank(at)} className={`rank-head rank-${id}`}>{inHall > 1 ? RANKS[id].replace(/^GH /, "").replace(" Hunt", "") : RANKS[id]}</button>
                </div></th>
              ))}
            </tr>
          </thead>
          <tbody>
            {[...g.rows].sort((a, b) => (b.cells[rank]?.chance ?? 0) - (a.cells[rank]?.chance ?? 0) || best(b.cells) - best(a.cells)).map(({ item, count, cells }) => {
              const here = cells[rank];
              return (
                <tr key={`${item?.id} ${count}`} className={`border-t border-weave-light ${item ? `rarity-${item.rarity}` : ""} ${here ? "" : "opacity-70 hover:opacity-100 max-sm:hidden"}`}>
                  <th scope="row" className="h-9 py-0.5 pr-1 text-left font-normal pointer-coarse:h-11">
                    <span className="flex items-center gap-1.5"><span aria-hidden="true" className={`gem ${item ? "" : "opacity-30"}`} />
                      <span className="min-w-0">{item ? <><ItemLink item={item} />{count > 1 && <strong> ×{count}</strong>}<Wanted item={item.id} /></> : <span className="text-dust">Nothing</span>}
                        {here?.quest && <span className="block truncate text-base text-dust"><Link href={`/quests/${here.quest.slug}/`} prefetch={false} className="hover:text-bone hover:underline">{here.quest.name}</Link>{here.quests! > 1 && ` +${here.quests! - 1}`}</span>}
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
          <summary className="min-h-11 py-2 font-bold text-note">Try your luck on {name}</summary>
          <Roller hauls={hauls} once="Carve it" many="Carve 100" />
        </details>
      ))}
    </>
  );
}
