"use client";

import Link from "next/link";
import { useMemo, useState } from "react";
import { useHunter } from "@/lib/hunter";
import { clearPlan, toggleGoal, toggleHave, usePlan } from "@/lib/plan";
import type { HuntPlan } from "@/lib/types";
import { useAnswer } from "@/lib/use-answer";
import { BestQuests, planPath } from "./best-quests";
import { Icon } from "./icons";
import { ItemIcon } from "./item-icon";
import { ItemLink } from "./item-link";
import { RankMark } from "./rank-mark";
import { GearPicture } from "./picture";
import { Failed, ListShimmer } from "./states";

/** What the visitor wants to make: all materials added up, to tick off, and the quests for the rest. */
export function HuntPlanner() {
  const { goals, have } = usePlan();
  const [sure, setSure] = useState(false);
  const box = useHunter()?.items;
  const needs = useMemo(() => {
    const total = new Map<number, number>();
    for (const { id, count } of goals.flatMap((g) => g.needs)) total.set(id, (total.get(id) ?? 0) + count);
    return [...total].map(([id, count]) => ({ id, count }));
  }, [goals]);
  // Ready is what one has ticked off, and what the loaded save has enough of
  const owned = (id: number) => box?.[id] ?? 0;
  const ready = new Set(needs.filter((n) => have.includes(n.id) || owned(n.id) >= n.count).map((n) => n.id));
  const all = useAnswer<HuntPlan>(planPath(needs));
  const rest = useAnswer<HuntPlan>(planPath(needs.filter((n) => !ready.has(n.id)).map((n) => ({ ...n, count: n.count - owned(n.id) }))));

  if (!goals.length) {
    return (
      <div className="p-2">
        <p>Nothing on it yet. Open a weapon, a piece of armor or an item and choose “Hunt for this”. Its materials and the best quests for them come together here.</p>
        <div className="mt-3 flex flex-wrap gap-3">
          <Link href="/weapons/" className="button">Forge a weapon</Link>
          <Link href="/armor/" className="button quiet">Dress a hunter</Link>
        </div>
      </div>
    );
  }
  const done = ready.size;
  return (
    <div className="grid gap-4 md:grid-cols-[20rem_1fr] md:items-start">
      <div>
        <h2 className="bar-title">You want</h2>
        <ul>
          {goals.map((goal) => (
            <li key={goal.key} className="flex items-center border-b border-weave-light">
              <Link href={goal.path} className="row min-h-12 py-0.5">
                <GearPicture src={goal.picture} icon="gear" size={40} />
                <span className="leading-tight"><span className="block font-bold">{goal.name}</span><span className="text-base text-dust">{goal.note}</span></span>
              </Link>
              <button type="button" className="tool" aria-label={`Take ${goal.name} off the wishlist`} onClick={() => toggleGoal(goal)}><Icon name="close" className="size-5" /></button>
            </li>
          ))}
        </ul>
        <h2 className="bar-title mt-3">Materials, {done} of {needs.length} ready</h2>
        {all.failed ? <Failed again={all.again} /> : !all.data ? all.slow && <ListShimmer /> : (
          <ul>
            {all.data.needs.map(({ item, count, best }) => {
              const enough = ready.has(item.id);
              return (
                <li key={item.id} className="flex min-h-12 items-center border-b border-weave-light py-1.5">
                  <button type="button" role="checkbox" aria-checked={enough} disabled={owned(item.id) >= count} aria-label={`I have ${item.name}`} onClick={() => toggleHave(item.id)} className="tool">
                    <span className={`grid size-6 place-items-center border ${enough ? "border-jade bg-pick text-white" : "border-dust"}`}>{enough && <Icon name="check" className="size-4" />}</span>
                  </button>
                  <ItemIcon item={item} />
                  <span className={`min-w-0 flex-1 px-2.5 leading-tight ${enough ? "text-dust" : ""}`}>
                    <ItemLink item={item} />
                    {best && !enough && <span className="mt-0.5 flex flex-wrap items-center gap-x-2 gap-y-1 text-base text-dust"><span>{best.title}{best.chance !== null && <strong className="numbers ml-1.5 text-much">{best.chance}%</strong>}</span>{best.ranks.map((rank) => <RankMark key={rank} rank={rank} stars={best.stars} />)}</span>}
                  </span>
                  <strong className={`numbers pr-3 ${box ? (enough ? "text-jade" : "text-most") : ""}`}>{box ? `${owned(item.id)}/${count}` : `×${count}`}</strong>
                </li>
              );
            })}
          </ul>
        )}
        <button type="button" className="row justify-center text-dust" onBlur={() => setSure(false)} onClick={() => (sure ? clearPlan() : setSure(true))}>{sure ? "Press again to take everything off" : "Clear the wishlist"}</button>
      </div>
      <div>
        <h2 className="bar-title mb-2">Go on these quests</h2>
        {done === needs.length ? <p>You have everything. Off to the smith!</p> : <BestQuests answer={rest} />}
        <p className="mt-4 max-w-[65ch] text-base text-dust">
          The percentages are the chance of one carve, reward or gathering, at the best spot of that quest. The wishlist is kept on this device only.
        </p>
      </div>
    </div>
  );
}
