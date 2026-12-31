"use client";

import { useEffect, useMemo, useState } from "react";
import { findWays, goodSkills, type Outfit, RAREST, skillKey, TORSO_INC, type Found, type Wish } from "@/lib/armor";
import { useHunter } from "@/lib/hunter";
import type { Gender, Piece, Tree } from "@/lib/types";
import type { Items } from "./piece-card";
import { Pick } from "./pick";
import { FoundWays } from "./piece-picker";
import { ListShimmer } from "./states";
import words from "#locale/armor.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.skillSearch;

const MOST = 3;
const NOTHING: number[] = [];
const RARITIES = Array.from({ length: RAREST }, (_, i) => RAREST - i).map((r) => ({ value: String(r), label: r === RAREST ? texts.anyRarity : fillIn(texts.rarityUpToR, { r }) }));

interface Props {
  pieces: Piece[];
  trees: Tree[];
  items: Items;
  gender: Gender;
  first: Wish | null;
  onChoose: (outfit: Outfit) => void;
}

/** Every way to get up to three skills, with the needed pieces only. Of what the smith makes, or the hunter of the loaded save owns. */
export function SkillSearch({ pieces, trees, items, gender, first, onChoose }: Props) {
  const skills = useMemo(() => goodSkills(trees), [trees]);
  const [wishes, setWishes] = useState<string[]>(() => (first ? [skillKey(first), ""] : [""]));
  const [answer, setAnswer] = useState<{ asked: string; pieces: Piece[]; owned: number[]; found: Found } | null>(null);
  const [rarity, setRarity] = useState(String(RAREST));
  const owned = useHunter()?.pieces ?? NOTHING;
  const chosen = wishes.flatMap((key) => skills.find((s) => skillKey(s) === key) ?? []);
  const asked = chosen.length ? `${chosen.map(skillKey).join()} ${rarity}` : "";

  // Only the answer to what is asked now counts
  const current = answer?.asked === asked && answer.pieces === pieces && answer.owned === owned ? answer : null;
  const [ways, busy] = [current?.found.ways ?? [], !current];

  useEffect(() => {
    if (!asked) return;
    const torso = trees.find((tree) => tree.slug === TORSO_INC)!.id;
    // Afterwards, so the choice shows at once
    const timer = window.setTimeout(() => setAnswer({ asked, pieces, owned, found: findWays(pieces.filter((piece) => piece.rarity <= Number(rarity)), chosen, torso, new Set(owned)) }));
    return () => clearTimeout(timer);
  }, [asked, pieces, owned, trees]);

  function change(at: number, key: string) {
    const next = wishes.map((wish, i) => (i === at ? key : wish)).filter(Boolean);
    setWishes(next.length < MOST ? [...next, ""] : next);
  }

  return (
    <div className="flex min-h-0 flex-1 flex-col pt-2">
      {wishes.map((wish, at) => (
        <Pick key={at} label={fillIn(texts.skillN, { n: at + 1 })} className="mb-1.5 w-full" value={wish} onChange={(key) => change(at, key)} options={[{ value: "", label: at ? texts.anotherSkillIfYouLike : texts.chooseASkill },
          ...skills.filter((s) => skillKey(s) === wish || !chosen.some((c) => c.tree === s.tree)).map((s) => ({ value: skillKey(s), label: s.name, note: s.of }))]} />
      ))}
      <Pick label={texts.rarity} className="mb-1.5 w-full" value={rarity} onChange={setRarity} options={RARITIES} />
      {!asked && <p className="p-1 text-dust">{texts.showsEveryWayToGet}</p>}
      {asked && <p className="px-1 pb-1 text-base text-dust" role="status">{busy ? texts.searching : ways.length ? fillIn(texts.waysTheEasiestToGet, { ways: countOf(texts.nWays, ways.length), more: owned.length ? texts.whatYouOwnCountsToo : "" }) : texts.noArmorHasAllOf}</p>}
      {ways.length > 0 ? <FoundWays key={asked} found={current!.found} wishes={chosen} owned={owned} trees={trees} items={items} gender={gender} onChoose={onChoose} /> : asked && busy && <ListShimmer />}
    </div>
  );
}
