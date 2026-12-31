"use client";

import Link from "next/link";
import { useParams } from "next/navigation";
import { useEffect, useRef } from "react";
import { monsterPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import type { MonsterLine } from "@/lib/types";
import { useDrag } from "@/lib/use-drag";
import words from "#locale/monsters.json" with { type: "json" };

const texts = words.monsterStrip;

/** The other monsters, to go from one to the next. Only beside a monster. */
export function MonsterStrip({ monsters }: { monsters: MonsterLine[] }) {
  const { slug } = useParams<{ slug?: string }>();
  const box = useRef<HTMLElement>(null);
  const drag = useDrag(box);
  useEffect(() => {
    const here = box.current?.querySelector<HTMLElement>("[aria-current]");
    if (here) box.current!.scrollTo({ left: here.offsetLeft - (box.current!.clientWidth - here.offsetWidth) / 2, behavior: "instant" });
  }, [slug]);
  if (!slug) return null;
  return (
    <nav ref={box} {...drag} aria-label={texts.otherMonsters} className="scroll-row relative mt-2 select-none [scrollbar-width:none]">
      {monsters.map((m) => (
        <Link key={m.slug} href={`/monsters/${m.slug}/`} prefetch={false} draggable={false} aria-current={m.slug === slug ? "page" : undefined}
          className="group w-18 shrink-0 border-b-3 border-transparent px-1 pb-0.5 text-center text-xs leading-tight text-dust hover:text-bone aria-[current]:border-note aria-[current]:font-bold aria-[current]:text-note">
          <img src={asset(monsterPicture(m.slug, "small"))} alt="" width={320} height={207} draggable={false} loading="lazy" className="w-full opacity-65 group-hover:opacity-100 group-aria-[current]:opacity-100" />
          {m.name}
        </Link>
      ))}
    </nav>
  );
}
