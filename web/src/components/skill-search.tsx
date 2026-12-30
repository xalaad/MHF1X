"use client";

import { useEffect, useMemo, useState } from "react";
import { goodSkills, type Mix, mixesAt, NOTHING_YET, type Outfit, skillKey, type Wish } from "@/lib/armor";
import type { ArmorSet } from "@/lib/data/gear";
import { useHunter } from "@/lib/hunter";
import { plural, STAGES } from "@/lib/labels";
import type { Gender, Piece, Tree } from "@/lib/types";
import type { Items } from "./piece-card";
import { Pick } from "./pick";
import { FoundSets } from "./piece-picker";
import { ListShimmer } from "./states";

const MOST = 3;
const NOTHING: number[] = [];

interface Props {
  sets: ArmorSet[];
  pieces: Piece[];
  trees: Tree[];
  items: Items;
  gender: Gender;
  first: Wish | null;
  onChoose: (outfit: Outfit) => void;
}

/** Mixes pieces of any sets for up to three skills, from what a beginner can make up to G Rank. Only what the smith makes, or the hunter of the loaded save owns. */
export function SkillSearch({ sets, pieces, trees, items, gender, first, onChoose }: Props) {
  const skills = useMemo(() => goodSkills(trees), [trees]);
  const [wishes, setWishes] = useState<string[]>(() => (first ? [skillKey(first), ""] : [""]));
  const [answer, setAnswer] = useState<{ asked: string; pieces: Piece[]; owned: number[]; mixes: Mix[]; done: boolean } | null>(null);
  const owned = useHunter()?.pieces ?? NOTHING;
  const chosen = wishes.flatMap((key) => skills.find((s) => skillKey(s) === key) ?? []);
  const asked = chosen.map(skillKey).join();

  // Only the answer to what is asked now counts
  const current = answer?.asked === asked && answer.pieces === pieces && answer.owned === owned ? answer : null;
  const [found, busy] = [current?.mixes ?? [], !current?.done];

  useEffect(() => {
    if (!asked) return;
    const all: Mix[] = [];
    const mine = new Set(owned);
    let reached = NOTHING_YET;
    let timer = 0;
    // One stage of the game after the other, so the page never stands still
    const step = (stage: number) => {
      const found = mixesAt(stage, pieces, chosen, trees, sets, mine, reached);
      all.push(...found.mixes);
      reached = found.reached;
      const done = stage + 1 === STAGES.length;
      setAnswer({ asked, pieces, owned, mixes: [...all], done });
      if (!done) timer = window.setTimeout(step, 0, stage + 1);
    };
    timer = window.setTimeout(step, 0, 0);
    return () => clearTimeout(timer);
  }, [asked, pieces, owned, sets, trees]);

  function change(at: number, key: string) {
    const next = wishes.map((wish, i) => (i === at ? key : wish)).filter(Boolean);
    setWishes(next.length < MOST ? [...next, ""] : next);
  }

  return (
    <div className="flex min-h-0 flex-1 flex-col pt-2">
      {wishes.map((wish, at) => (
        <Pick key={at} label={`Skill ${at + 1}`} className="mb-1.5 w-full" value={wish} onChange={(key) => change(at, key)} options={[{ value: "", label: at ? "Another skill, if you like" : "Choose a skill" },
          ...skills.filter((s) => skillKey(s) === wish || !chosen.some((c) => c.tree === s.tree)).map((s) => ({ value: skillKey(s), label: s.name, note: s.of }))]} />
      ))}
      {!asked && <p className="p-1 text-dust">Pieces of all sets are mixed until you have the skill, with only what the smith can make. Up to three skills together.</p>}
      {asked && <p className="px-1 pb-1 text-base text-dust" role="status">{busy ? "Mixing…" : found.length ? `${plural(found.length, "way")}, the easiest to get first${owned.length ? ". What you own counts too" : ""}` : "No mix has all of these for this hunter. Take one skill away."}</p>}
      {found.length > 0 ? <FoundSets mixes={found} owned={owned} trees={trees} items={items} gender={gender} onChoose={onChoose} /> : asked && busy && <ListShimmer />}
    </div>
  );
}
