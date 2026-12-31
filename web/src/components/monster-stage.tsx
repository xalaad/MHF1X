"use client";

import { useMemo, useState } from "react";
import { capital, DAMAGE, grade, GRADE_PAINT, GRADE_TEXT, term } from "@/lib/labels";
import type { Loot } from "@/lib/data/monsters";
import { HUNTER, monsterModel, monsterPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import type { Zones } from "@/lib/types";
import type { Company } from "@/lib/viewer";
import { ElementMark } from "./element-mark";
import { ModelView } from "./model-view";
import { LootTable } from "./loot-table";
import { type Tab, Tabs } from "./tabs";
import words from "#locale/monsters.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.monsterStage;

interface Props {
  slug: string;
  name: string;
  size: string;
  zones: Zones[];
  loot: Loot;
  /** The other tabs. */
  more: Tab[];
}

const TURN = -1.0821;
const TILT = 0.3142;
const BESIDE: Company = { paths: HUNTER, at: "front" };
const STATES = { normal: texts.normal, broken: texts.chestBroken, hardened: texts.hardened };
const SHORT = [texts.cut, texts.imp, texts.shot, texts.fire, texts.wat, texts.thu, texts.dra];

/** The row of the hitzones that a deed or a carve is about: "wings broken" is about Wings. */
const rowOf = (title: string, zones?: Zones) =>
  zones?.rows.find(({ part }) => title.toLowerCase().includes(part.toLowerCase().replace(/s$/, "")))?.row ?? null;

/** A monster on its stage. What is chosen beside it shows on the model, and a touch on the model chooses beside it. */
export function MonsterStage({ slug, name, size, zones, loot, more }: Props) {
  const [tab, setTab] = useState(zones.length ? "hit" : "loot");
  const [kind, setKind] = useState(0);
  const [state, setState] = useState(0);
  const [part, setPart] = useState<number | null>(null);
  const [beside, setBeside] = useState(false);
  const [level, setLevel] = useState(0);
  const [group, setGroup] = useState(0);
  const now = zones[state];
  const models = useMemo(() => [monsterModel(slug)], [slug]);
  const painted = tab === "hit" && now;
  const paint = useMemo(() => (painted ? new Map(painted.rows.map(({ row, damage }) => [row, GRADE_PAINT[grade(damage[kind], kind)]])) : null), [painted, kind]);
  const { groups } = loot;
  const chosen = tab === "hit" ? part : tab === "loot" ? rowOf(groups[group]?.title ?? "", now) : null;

  function touch(row: number | null) {
    if (tab === "loot") {
      const at = groups.findIndex((g) => row !== null && rowOf(g.title, now) === row);
      if (at >= 0) setGroup(at);
    } else setPart(row === part || !now?.rows.some((r) => r.row === row) ? null : row);
  }

  const tabs: Tab[] = [];
  if (now) {
    tabs.push({
      id: "hit", label: texts.whereToHit, content: (
        <>
          <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
            <p className="flex items-center gap-2">{texts.bestElement}{" "}{now.best.length ? now.best.map((e) => <strong key={e} className="inline-flex items-center gap-1 text-note"><ElementMark name={e} />{capital(term(e))}</strong>) : <strong>{texts.none}</strong>}</p>
            {zones.length > 1 && (
              <div className="flex" role="group" aria-label={texts.stateOfTheMonster}>
                {zones.map((zone, i) => <button key={zone.state} type="button" aria-pressed={i === state} onClick={() => setState(i)} className="choice">{STATES[zone.state]}</button>)}
              </div>
            )}
          </div>
          <table className="numbers w-full table-fixed text-center">
            <caption className="sr-only">{fillIn(texts.percentOfTheDamageThat, { name })}</caption>
            <thead>
              <tr>
                <th scope="col" className="w-[24%] text-left font-normal text-dust">{texts.part}</th>
                {DAMAGE.map((damage, i) => (
                  <th key={damage} scope="col" className="p-0">
                    <button type="button" aria-pressed={i === kind} aria-label={fillIn(texts.colourByDamage, { damage: term(damage) })} onClick={() => setKind(i)} className="row justify-center px-0 text-sm sm:text-base">{SHORT[i]}</button>
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {now.rows.map(({ part: label, row, damage }) => (
                <tr key={row} className={row === part ? "lit" : "border-t border-weave-light"}>
                  <th scope="row" className="p-0 text-left font-bold">
                    <button type="button" aria-pressed={row === part} onClick={() => touch(row)} className={`min-h-11 w-full text-left leading-tight ${GRADE_TEXT[grade(damage[kind], kind)]}`}>{label}</button>
                  </th>
                  {damage.map((value, i) => <td key={DAMAGE[i]} className={`${GRADE_TEXT[grade(value, i)]} ${i === kind ? "bg-pick/35 text-xl font-bold" : ""}`}>{value}</td>)}
                </tr>
              ))}
            </tbody>
          </table>
          <p className="mt-3 text-base text-dust">
            {texts.howMuchOfYourDamage}{" "}<span className="text-little">{texts.little}</span>, <span className="text-some">{texts.some}</span>,{" "}
            <span className="text-much">{texts.much}</span>, <span className="text-most">{texts.most}</span>.
          </p>
        </>
      ),
    });
  }
  tabs.push({
    id: "loot", label: texts.whatItGives, content: <LootTable name={name} loot={loot} rank={level} onRank={setLevel} group={group} onGroup={setGroup} />,
  });

  return (
    <div className="grid grid-cols-1 gap-3 lg:grid-cols-[1.25fr_1fr] lg:items-start">
      <div className="stage relative lg:sticky lg:top-18">
        <ModelView models={models} label={fillIn(texts.nameIn3d, { name })} turn={TURN} tilt={TILT} paint={paint} chosen={chosen} company={beside ? BESIDE : undefined} onPick={touch}
          className="h-[44dvh] min-h-64 w-full lg:h-[calc(100dvh-18.5rem)] lg:min-h-80"
          poster={<img src={asset(monsterPicture(slug))} alt={name} width={960} height={620} className="max-h-full w-full object-contain" />} />
        <div className="flex items-center justify-between gap-3 px-2 pb-2">
          <p className="text-base leading-tight text-dust"><span className="numbers">{size}</span><span className="block">{fillIn(texts.dragToTurnMore, { more: now && texts.touchAPart })}</span></p>
          <button type="button" className="choice" aria-pressed={beside} onClick={() => setBeside(!beside)}>{texts.standBesideIt}</button>
        </div>
      </div>
      <Tabs label={fillIn(texts.aboutName, { name })} tabs={[...tabs, ...more]} onChoose={setTab} className="panel lg:max-h-[max(24rem,calc(100dvh-14.5rem))] lg:overflow-y-auto lg:overscroll-contain" />
    </div>
  );
}
