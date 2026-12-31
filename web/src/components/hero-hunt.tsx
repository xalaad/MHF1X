"use client";

import Link from "next/link";
import { useMemo, useState } from "react";
import { capital, DAMAGE, grade, GRADE_PAINT, GRADE_TEXT, term } from "@/lib/labels";
import { monsterModel, monsterPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import type { Zones } from "@/lib/types";
import { ModelView } from "./model-view";
import words from "#locale/site.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.heroHunt;

export interface Prey {
  slug: string;
  name: string;
  zones: Zones;
}

/** The title screen's monster. A touch on a part tells how much it takes. */
export function HeroHunt({ prey }: { prey: Prey[] }) {
  const [at, setAt] = useState(0);
  const [row, setRow] = useState<number | null>(null);
  const { slug, name, zones } = prey[at];
  const models = useMemo(() => [monsterModel(slug)], [slug]);
  const part = zones.rows.find((r) => r.row === row);
  const paint = useMemo(() => (part ? new Map(zones.rows.map((r) => [r.row, GRADE_PAINT[grade(r.damage[0], 0)]])) : null), [part, zones]);
  return (
    <div className="relative">
      <img src={asset("/game/carving.webp")} alt="" width={768} height={768} className="absolute top-1/2 left-1/2 -z-10 w-[min(34rem,100%)] -translate-1/2" />
      <ModelView key={slug} models={models} label={fillIn(texts.nameIn3d, { name })} turn={-1.0821} tilt={0.3142} paint={paint} chosen={row}
        onPick={(picked) => setRow(zones.rows.some((r) => r.row === picked) ? picked : null)} className="h-[min(26rem,44dvh)] w-full md:h-[min(34rem,62dvh)]"
        poster={<img src={asset(monsterPicture(slug))} alt={name} width={960} height={620} fetchPriority="high" className="max-h-full w-full object-contain" />} />
      <div className="mx-auto min-h-21 max-w-lg bg-weave/90 px-3 py-2 leading-tight" aria-live="polite">
        {part ? (
          <>
            <p className="flex justify-between"><strong>{name}, {part.part.toLowerCase()}</strong><Link className="link text-dust" href={`/monsters/${slug}/`}>{texts.allAboutIt}</Link></p>
            <ul className="numbers mt-1 grid grid-cols-7 text-center text-sm">
              {part.damage.map((n, i) => <li key={DAMAGE[i]}><span className="text-dust">{term(DAMAGE[i])}</span><strong className={`block text-xl ${GRADE_TEXT[grade(n, i)]}`}>{n}</strong></li>)}
            </ul>
          </>
        ) : (
          <p className="text-center"><strong className="block text-lg">{name}</strong><span className="text-dust">{fillIn(texts.turnItAndTouchA, { more: zones.best.length > 0 && fillIn(texts.bestElementList, { list: zones.best.map((e) => capital(term(e))).join(", ") }) })}</span></p>
        )}
      </div>
      <div className="mt-2 flex justify-center gap-1" role="group" aria-label={texts.monster}>
        {prey.map((other, i) => (
          <button key={other.slug} type="button" aria-label={other.name} title={other.name} aria-pressed={i === at} onClick={() => { setAt(i); setRow(null); }}
            className={`h-12 w-16 border p-0.5 ${i === at ? "border-note bg-pick/50" : "border-slate bg-weave/80 hover:border-jade"}`}>
            <img src={asset(monsterPicture(other.slug, "small"))} alt="" width={64} height={41} className="size-full object-contain" />
          </button>
        ))}
      </div>
    </div>
  );
}
