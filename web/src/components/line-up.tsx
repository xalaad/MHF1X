"use client";

import Link from "next/link";
import { type CSSProperties, useEffect, useRef, useState } from "react";
import { monsterPicture, setPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import type { MonsterLine } from "@/lib/types";
import { useDrag } from "@/lib/use-drag";
import { Icon } from "./icons";
import words from "#locale/armor.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.lineUp;

const TALL = 1.8; // m, a hunter
const FIRST = "yian-kut-ku"; // the first one to stand before

/** All monsters in a row from the smallest to the biggest, drawn to one scale. The hunter walks along at the left. */
export function LineUp({ monsters }: { monsters: MonsterLine[] }) {
  const box = useRef<HTMLDivElement>(null);
  const drag = useDrag(box);
  const [near, setNear] = useState(false);
  // Kinds that share a model stand there once
  const kinds = [...Map.groupBy(monsters, (m) => `${m.long.toFixed(1)} ${m.high.toFixed(1)}`).values()]
    .sort((a, b) => a[0].long * a[0].high - b[0].long * b[0].high);
  useEffect(() => {
    const first = box.current!.querySelector<HTMLElement>(`[data-kind="${FIRST}"]`);
    if (first) box.current!.scrollTo({ left: first.offsetLeft - 7 * parseFloat(getComputedStyle(document.documentElement).fontSize), behavior: "instant" });
  }, []);
  const walk = (way: number) => box.current!.scrollBy({ left: way * box.current!.clientWidth * 0.75, behavior: "smooth" });

  return (
    <section aria-label={texts.allMonstersBySize} className={`relative ${near ? "[--m:1.7rem] sm:[--m:2.4rem]" : "[--m:.85rem] sm:[--m:1.4rem]"}`}>
      <div ref={box} {...drag} tabIndex={0} role="group" aria-label={texts.scrollToWalkPastThe}
        className="line-up relative flex cursor-grab items-end overflow-x-auto overscroll-x-contain select-none active:cursor-grabbing">
        <div className="sticky left-0 z-10 flex shrink-0 flex-col items-center self-end bg-linear-to-r from-hide from-60% to-transparent pr-6 pl-2">
          <img src={asset(setPicture("leather", "male"))} alt="" draggable={false} style={{ height: `calc(${TALL} * var(--m))` }} className="w-auto max-w-none" />
          <span className="flex h-16 flex-col items-center pt-2 leading-tight"><strong>{texts.you}</strong><span className="numbers text-base text-dust">{TALL} m</span></span>
        </div>
        {kinds.map((kind) => {
          const [{ slug, long, high }] = kind;
          return (
            <div key={slug} data-kind={kind.some((m) => m.slug === FIRST) ? FIRST : slug} className="flex min-w-32 shrink-0 flex-col items-center px-3 sm:px-5">
              <Link href={`/monsters/${slug}/`} prefetch={false} draggable={false} aria-label={kind[0].name} tabIndex={-1} className="transition-[filter] hover:brightness-150">
                <img src={asset(monsterPicture(slug, "side"))} alt="" draggable={false} loading="lazy" className="max-w-none"
                  style={{ width: `calc(${long} * var(--m))`, height: `calc(${high} * var(--m))` } as CSSProperties} />
              </Link>
              <span className="h-16 pt-2 text-center leading-tight">
                <span className="block whitespace-nowrap">
                  {kind.slice(0, 2).map((m, i) => <span key={m.slug}>{i > 0 && ", "}<Link href={`/monsters/${m.slug}/`} prefetch={false} draggable={false} className="link font-bold">{m.name}</Link></span>)}
                  {kind.length > 2 && fillIn(texts.andNMore, { n: kind.length - 2 })}
                </span>
                <span className="numbers text-base text-dust">{fillIn(texts.longMLong, { long: long.toFixed(1) })}</span>
              </span>
            </div>
          );
        })}
      </div>
      <div className="absolute top-3 right-2 flex bg-weave">
        <button type="button" className="choice grid! place-items-center" aria-label={texts.backToTheSmallerOnes} onClick={() => walk(-1)}><Icon name="back" className="size-5" /></button>
        <button type="button" className="choice grid! place-items-center" aria-label={texts.onToTheBiggerOnes} onClick={() => walk(1)}><Icon name="next" className="size-5" /></button>
        <button type="button" className="choice" aria-pressed={near} onClick={() => setNear(!near)}>{texts.closer}</button>
      </div>
      <p className="mt-2 text-base text-dust">{texts.theSizesAreThoseOf}</p>
    </section>
  );
}
