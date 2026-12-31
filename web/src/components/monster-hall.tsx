"use client";

import Link from "next/link";
import { useState } from "react";
import { capital, ELEMENTS, KINDS, term } from "@/lib/labels";
import { monsterPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import type { MonsterLine } from "@/lib/types";
import { Find } from "./find";
import { ElementMark } from "./element-mark";
import { hint } from "./hint";
import { LineUp } from "./line-up";
import words from "#locale/monsters.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.monsterHall;

/** Every monster by its kind, to be found by its name or by what it is weak to. Or all of them in a row by size. */
export function MonsterHall({ monsters }: { monsters: MonsterLine[] }) {
  const [view, setView] = useState<"kind" | "size">("kind");
  const [text, setText] = useState("");
  const [weak, setWeak] = useState<string | null>(null);
  const fits = (m: MonsterLine) => m.name.toLowerCase().includes(text.trim().toLowerCase()) && (!weak || m.best.includes(weak));
  const kinds = Object.entries(KINDS).map(([kind, slugs]) => ({ kind, list: slugs.flatMap((slug) => monsters.find((m) => m.slug === slug) ?? []).filter(fits) })).filter(({ list }) => list.length);
  return (
    <>
      <div className="mb-3 flex flex-wrap items-center gap-2">
        <div className="flex" role="group" aria-label={texts.view}>
          <button type="button" className="choice" aria-pressed={view === "kind"} onClick={() => setView("kind")}>{texts.byKind}</button>
          <button type="button" className="choice" aria-pressed={view === "size"} onClick={() => setView("size")}>{texts.bySize}</button>
        </div>
        {view === "kind" && (
          <>
            <Find label={texts.findAMonster} value={text} onChange={setText} placeholder={texts.name} className="min-w-32 max-w-52 flex-1" />
            <div className="flex items-center" role="group" aria-label={texts.weakTo}>
              <span className="mr-2 text-dust">{texts.weakTo}</span>
              {ELEMENTS.map((element) => element.toLowerCase()).map((name) => (
                <button key={name} type="button" className="choice grid! min-w-11 place-items-center px-2!" aria-label={capital(term(name))} title={capital(term(name))} aria-pressed={weak === name} onClick={() => setWeak(weak === name ? null : name)}><ElementMark name={name} /></button>
              ))}
            </div>
          </>
        )}
      </div>
      {view === "size" ? <LineUp monsters={monsters} /> : (
        <div className="flex flex-wrap gap-x-5 gap-y-2">
          {kinds.map(({ kind, list }) => (
            <section key={kind} className="max-sm:w-full">
              <h2 className="carved mb-1 border-b border-slate text-lg">{term(kind)}</h2>
              <ul className="grid grid-cols-4 gap-1.5 sm:flex sm:flex-wrap">
                {list.map((m) => (
                  <li key={m.slug} className="sm:w-[5.9rem]">
                    <Link href={`/monsters/${m.slug}/`} {...hint(() => <MonsterHint monster={m} />)} className="lair group relative block h-full p-1 pb-1 text-center text-sm leading-[1.1]">
                      <img src={asset(monsterPicture(m.slug, "small"))} alt="" width={320} height={207} loading="lazy" className="w-full transition-transform duration-200 group-hover:scale-112" />
                      {m.name}
                      <span className="absolute top-1 right-1 flex">{m.best.map((name) => <ElementMark key={name} name={name} />)}</span>
                    </Link>
                  </li>
                ))}
              </ul>
            </section>
          ))}
        </div>
      )}
      {!kinds.length && <p>{texts.noMonsterFits}{" "}<button type="button" className="link min-h-11" onClick={() => { setText(""); setWeak(null); }}>{texts.showAll}</button></p>}
    </>
  );
}

function MonsterHint({ monster: { slug, name, large, best, long, high, quests } }: { monster: MonsterLine }) {
  return (
    <>
      <img src={asset(monsterPicture(slug, "small"))} alt="" width={320} height={207} className="w-full" />
      <p className="px-2 text-lg font-bold">{name}</p>
      <p className="px-2 pb-1 text-base text-dust">
        {large && <span className="block">{best.length ? fillIn(texts.weakToBest, { best: best.join(" and ") }) : texts.noWeakElement}</span>}
        <span className="numbers block">{fillIn(texts.longMLongHighM, { long: long.toFixed(1), high: high.toFixed(1) })}</span>{countOf(texts.nQuests, quests)}
      </p>
    </>
  );
}
