"use client";

import { useEffect, useMemo, useState } from "react";
import { findSets, goodSkills, type Outfit, skillKey, TORSO_INC, type Wish } from "@/lib/armor";
import type { Gender, Piece, Tree } from "@/lib/types";
import type { Items } from "./piece-card";
import { Pick } from "./pick";
import { FoundSets } from "./piece-picker";
import { ListShimmer } from "./states";

const MOST = 3;
const RARITIES = [7, 6, 5, 4, 3, 2, 1];
const EACH = [6, 3, 3, 3, 3, 3, 3]; // sets to show, for each of them

interface Props {
  pieces: Piece[];
  trees: Tree[];
  items: Items;
  gender: Gender;
  first: Wish | null;
  onChoose: (outfit: Outfit) => void;
}

/** The mod's own armor search, in the browser: mixes pieces of any sets for up to three skills, from the rarest gear down to what a beginner can make. */
export function SkillSearch({ pieces, trees, items, gender, first, onChoose }: Props) {
  const skills = useMemo(() => goodSkills(trees), [trees]);
  const [wishes, setWishes] = useState<string[]>(() => (first ? [skillKey(first), ""] : [""]));
  const [answer, setAnswer] = useState<{ asked: string; pieces: Piece[]; sets: Piece[][]; done: boolean } | null>(null);
  const chosen = wishes.flatMap((key) => skills.find((s) => skillKey(s) === key) ?? []);
  const asked = chosen.map(skillKey).join();

  // Only the answer to what is asked now counts
  const current = answer?.asked === asked && answer.pieces === pieces ? answer : null;
  const [found, busy] = [current?.sets ?? [], !current?.done];

  useEffect(() => {
    if (!asked) return;
    const torso = trees.find((tree) => tree.slug === TORSO_INC)!.id;
    const all = new Map<string, Piece[]>();
    let timer = 0;
    // One rarity after the other, so the page never stands still
    const step = (at: number) => {
      const usable = pieces.filter((piece) => piece.rarity <= RARITIES[at]);
      for (const set of findSets(usable, chosen, torso).slice(0, EACH[at])) all.set(set.map((piece) => piece.id).sort().join(), set);
      const done = at + 1 === RARITIES.length;
      setAnswer({ asked, pieces, sets: [...all.values()], done });
      if (!done) timer = window.setTimeout(step, 0, at + 1);
    };
    timer = window.setTimeout(step, 0, 0);
    return () => clearTimeout(timer);
  }, [asked, pieces, trees]);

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
      {!asked && <p className="p-1 text-dust">Pieces of all sets are mixed until you have the skill, whatever their rarity. Up to three skills together.</p>}
      {asked && <p className="px-1 pb-1 text-base text-dust" role="status">{busy ? "Mixing…" : found.length ? `${found.length} mixed sets, from the strongest to the easiest to get` : "No mix has all of these for this hunter. Take one skill away."}</p>}
      {found.length > 0 ? <FoundSets sets={found} trees={trees} items={items} gender={gender} onChoose={onChoose} /> : asked && busy && <ListShimmer />}
    </div>
  );
}
