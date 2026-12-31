"use client";

import Link from "next/link";
import { useMemo, useState } from "react";
import { monsterModel, monsterPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import { ModelView } from "./model-view";
import words from "#locale/monsters.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.preyStage;

/** What waits in a quest, in 3D. */
export function PreyStage({ prey }: { prey: { slug: string; name: string; count: number | null }[] }) {
  const [at, setAt] = useState(0);
  const { slug, name } = prey[at];
  const models = useMemo(() => [monsterModel(slug)], [slug]);
  return (
    <div className="stage relative">
      <ModelView key={slug} models={models} label={fillIn(texts.nameIn3d, { name })} turn={-1.0821} tilt={0.3142} className="h-[26dvh] min-h-48 w-full"
        poster={<img src={asset(monsterPicture(slug))} alt={name} width={960} height={620} className="max-h-full w-full object-contain" />} />
      <div className="flex flex-wrap items-center justify-between gap-2 px-3 pb-2">
        <div className="flex flex-wrap gap-1" role="group" aria-label={texts.monstersOfThisQuest}>
          {prey.map((m, i) => (
            <button key={m.slug} type="button" className="choice m-0!" aria-pressed={i === at} onClick={() => setAt(i)}>{m.name}{(m.count ?? 0) > 1 && ` ×${m.count}`}</button>
          ))}
        </div>
        <Link href={`/monsters/${slug}/`} className="link inline-flex min-h-11 items-center">{texts.whereToHitIt}</Link>
      </div>
    </div>
  );
}
