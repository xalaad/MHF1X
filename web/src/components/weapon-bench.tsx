"use client";

import Link from "next/link";
import { type ReactNode, useEffect, useMemo, useRef, useState } from "react";
import type { WeaponDetails } from "@/lib/data/gear";
import { money, plural } from "@/lib/labels";
import { HUNTER, weaponModel, weaponPath, weaponPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import type { HuntPlan } from "@/lib/types";
import { useAnswer } from "@/lib/use-answer";
import type { Company } from "@/lib/viewer";
import { Pick } from "./pick";
import { BestQuests, planPath } from "./best-quests";
import { Costs, NeedList } from "./costs";
import { hint } from "./hint";
import { ModelView } from "./model-view";
import { PlanButton } from "./plan-button";
import { type Tab, Tabs } from "./tabs";

const BESIDE: Company = { paths: HUNTER, at: "side" };

/** One weapon on one screen: what it is, the weapon in 3D, what it needs, and below them the chain of its upgrades. */
export function WeaponBench({ weapon, about, more }: { weapon: WeaponDetails; about: ReactNode; more: Tab[] }) {
  const [at, setAt] = useState(0);
  const [beside, setBeside] = useState(false);
  const chain = useRef<HTMLOListElement>(null);
  const way = weapon.ways[at];
  const answer = useAnswer<HuntPlan>(useMemo(() => planPath(way.total.map(({ item, count }) => ({ id: item.id, count }))), [way]));
  const models = useMemo(() => [weaponModel(weapon.model)], [weapon.model]);

  useEffect(() => {
    const here = chain.current!.querySelector<HTMLElement>("[aria-current]");
    if (here) chain.current!.scrollTo({ left: here.offsetLeft - (chain.current!.clientWidth - here.offsetWidth) / 2, behavior: "instant" });
  }, [way]);

  const last = way.steps.at(-1)!;
  const never = weapon.name.startsWith("Polytan") ? "The smith can't make it: it needs an item that doesn't exist in the game." : "The smith doesn't make it: it is bought, found or given.";
  const tabs: Tab[] = [
    { id: "needs", label: "Materials", content: way.total.length ? (
      <>
        {weapon.ways.length > 1 && (
          <Pick label="Way to this weapon" className="mb-2 w-full" value={String(at)} onChange={(i) => setAt(Number(i))} options={weapon.ways.map(({ steps }, i) => ({ value: String(i), label: steps.length === 1 ? "Forge it" : `From ${steps[0].name}, ${plural(steps.length, "step")}` }))} />
        )}
        {way.steps.length > 1 && last.costs.length > 0 && <><h2 className="font-bold text-note">The last step, {money(last.price)}</h2><Costs costs={last.costs} className="mb-3" /></>}
        <h2 className="font-bold text-note">{way.steps.length > 1 ? `All ${plural(way.steps.length, "step")}` : "To forge it"}, {money(way.price)}</h2>
        <Costs costs={way.total} />
        <PlanButton className="mt-3 w-full" goal={{
          key: `weapon ${weapon.id}`, name: weapon.name, note: weapon.class, path: weaponPath(weapon), picture: weaponPicture(weapon.model),
          needs: way.total.map(({ item, count }) => ({ id: item.id, count })),
        }} />
      </>
    ) : <p>{never}</p> },
    ...(way.total.length ? [{ id: "quests", label: "Quests", content: <BestQuests answer={answer} /> }] : []),
    ...more,
  ];

  return (
    <div className={`rarity-${weapon.rarity} forge grid lg:h-[calc(100dvh-12.5rem)] lg:min-h-[31rem] lg:grid-cols-[17rem_1fr_21rem] lg:grid-rows-[minmax(0,1fr)_auto]`}>
      <div className="px-4 pb-3 lg:overflow-y-auto">{about}</div>
      <div className="relative max-lg:order-first">
        <ModelView models={models} label={`${weapon.name} in 3D`} turn={0.35} company={beside ? BESIDE : undefined} className="h-[34dvh] w-full lg:absolute lg:inset-0 lg:h-auto"
          poster={<img src={asset(weaponPicture(weapon.model))} alt="" width={144} height={144} />} />
        <button type="button" className="choice absolute right-1 bottom-1" aria-pressed={beside} onClick={() => setBeside(!beside)}>Beside a hunter</button>
      </div>
      <Tabs label={`About ${weapon.name}`} tabs={tabs} className="bg-[#0b1814b0] lg:overflow-y-auto" />
      <ol ref={chain} aria-label="Its upgrades" className="scroll-row relative items-center border-t border-slate bg-[#0b1814b0] p-2 lg:col-span-3">
        {way.steps.map((step, i) => <Step key={step.id} step={step} joined={i > 0} here={step.id === weapon.id}
          tip={<NeedList needs={step.costs.map(({ item, count }) => [item.id, count, item.name])} price={step.price} none={step.id === weapon.id ? never : undefined} />} />)}
        {weapon.into.filter((next) => !way.steps.some((step) => step.slug === next.slug)).map((next, i) => <Step key={`into ${next.slug}`} step={next} joined later here={false} tip={<p className="px-2 pb-1 text-base text-dust">{i ? "Or it" : "It"} can become this. Open it for its materials.</p>} />)}
      </ol>
    </div>
  );
}

function Step({ step, joined, later = false, here, tip }: { step: { slug: string; name: string; class: string; model: number; rarity: number }; joined: boolean; later?: boolean; here: boolean; tip: ReactNode }) {
  return (
    <li className="flex shrink-0 items-center">
      {joined && <span aria-hidden="true" className={`w-6 border-t-3 ${later ? "border-dashed border-dust" : "border-note"}`} />}
      <Link href={weaponPath(step)} prefetch={false} aria-current={here ? "page" : undefined} {...hint(() => <><p className="px-2 pt-1 text-lg font-bold">{step.name}</p>{tip}</>)}
        className={`hook rarity-${step.rarity} flex min-h-14 max-w-48 items-center gap-1.5 pr-3 text-base leading-tight ${later ? "opacity-80 hover:opacity-100" : ""}`}>
        <img src={asset(weaponPicture(step.model))} alt="" width={144} height={144} loading="lazy" className="size-12" /><span className={here ? "font-bold text-note" : ""}>{step.name}</span>
      </Link>
    </li>
  );
}
