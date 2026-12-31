"use client";

import { useState } from "react";
import { type Got, type Haul, roll } from "@/lib/odds";
import { ItemIcon } from "./item-icon";
import { ItemLink } from "./item-link";
import words from "#locale/quests.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.roller;

const MANY = 100;
const RARE = 10; // percent and less

type Result = { kind: "once"; got: Got[]; run: number } | { kind: "many"; list: { got: Got; pieces: number; quests: number }[]; run: number };

/** Rolls what a hunt gives by the game's own rules: once, piece by piece, or a hundred times as a list. */
export function Roller({ hauls, once, many }: { hauls: Haul[]; once: string; many: string }) {
  const [on, setOn] = useState(() => new Set(hauls.filter((h) => h.on).map((h) => h.id)));
  const [result, setResult] = useState<Result | null>(null);
  const run = (result?.run ?? 0) + 1;
  const hunt = () => hauls.filter((h) => on.has(h.id)).flatMap((h) => roll(h));

  function tally() {
    const list = new Map<string, { got: Got; pieces: number; quests: number }>();
    for (let i = 0; i < MANY; i++) {
      const seen = new Set<string>();
      for (const got of hunt()) {
        const entry = list.get(got.item.slug) ?? { got, pieces: 0, quests: 0 };
        entry.pieces += got.count;
        if (!seen.has(got.item.slug)) entry.quests++;
        seen.add(got.item.slug);
        list.set(got.item.slug, entry);
      }
    }
    setResult({ kind: "many", list: [...list.values()].sort((a, b) => a.quests - b.quests || a.pieces - b.pieces), run });
  }

  function toggle(id: string) {
    const next = new Set(on);
    if (!next.delete(id)) next.add(id);
    setOn(next);
  }

  return (
    <div>
      {hauls.length > 1 && (
        <div className="mb-3 flex flex-wrap gap-1" role="group" aria-label={texts.whatYouDoInThe}>
          {hauls.map((haul) => (
            <button key={haul.id} type="button" className="choice m-0! min-h-9 px-2 text-base whitespace-normal pointer-coarse:min-h-11" aria-pressed={on.has(haul.id)} onClick={() => toggle(haul.id)}>{haul.title}</button>
          ))}
        </div>
      )}
      <div className="flex flex-wrap gap-2">
        <button type="button" className="button flex-1 basis-48" disabled={!on.size} onClick={() => setResult({ kind: "once", got: hunt(), run })}>{result?.kind === "once" ? texts.onceMore : once}</button>
        <button type="button" className="button quiet flex-1" disabled={!on.size} onClick={tally}>{many}</button>
      </div>
      <div aria-live="polite">
        {result?.kind === "once" && (
          <>
            <ul key={result.run} className="mt-3 grid grid-cols-2 gap-1.5 xs:grid-cols-3 sm:grid-cols-[repeat(auto-fill,minmax(8.5rem,1fr))]">
              {result.got.map((got, i) => (
                <li key={i} className={`loot rarity-${got.item.rarity} ${got.chance <= RARE ? "rare" : ""}`} style={{ animationDelay: `${i * 70}ms` }}>
                  <ItemLink item={got.item} className="grid min-h-18 content-center justify-items-center gap-1 p-2 text-center leading-tight">
                    <ItemIcon item={got.item} />
                    <strong className="text-(--rarity)">{got.item.name}{got.count > 1 && ` ×${got.count}`}</strong>
                    <span className="numbers text-base text-dust">{got.chance === 100 ? texts.always : `${got.chance < 1 ? texts.under1 : got.chance}%`}</span>
                  </ItemLink>
                </li>
              ))}
            </ul>
            {!result.got.length && <p className="mt-3">{texts.nothingThisTime}</p>}
          </>
        )}
        {result?.kind === "many" && (
          <ul className="mt-3 max-h-96 overflow-y-auto">
            {result.list.map(({ got, pieces, quests }) => (
              <li key={got.item.slug} className="flex min-h-11 items-center gap-3 border-b border-weave-light">
                <ItemIcon item={got.item} />
                <span className="min-w-0 flex-1 leading-tight"><ItemLink item={got.item} className="hover:text-note hover:underline" /></span>
                <span className="numbers text-right leading-tight"><strong>{fillIn(texts.questsOfManyTimes, { quests, many: MANY })}</strong><span className="block text-base text-dust">{fillIn(texts.piecesInAll, { pieces: countOf(texts.nPieces, pieces) })}</span></span>
              </li>
            ))}
          </ul>
        )}
      </div>
    </div>
  );
}
