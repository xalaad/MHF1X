"use client";

import { useState } from "react";
import { FELYNE_SKILLS, KINDS, type SkillKind } from "@/data/felyne-skills";
import { felyneName, RARITIES, RARITY_LEVELS, rarityOf, skillsOf } from "@/lib/kitchen";
import type { Kitchen } from "@/lib/types";

/** Every Felyne skill in the colour of its rarity: what it does, and how strongly cats bring it. A tap looks for it in the kitchen above. */
export function FelyneSkills({ kitchen, wanted, onWant }: { kitchen: Kitchen; wanted: number | null; onWant: (skill: number) => void }) {
  const [kind, setKind] = useState<SkillKind | null>(null);
  const all = Object.keys(kitchen.skills).map(Number).filter((id) => !kind || FELYNE_SKILLS[id].kind === kind)
    .map((id) => ({ id, rarity: rarityOf(kitchen, id), name: felyneName(kitchen, id) })).sort((a, b) => b.rarity - a.rarity || a.name.localeCompare(b.name));
  const best = (id: number, level: number) => Math.max(...kitchen.sets.map((_, set) => skillsOf(kitchen, set, level).find((s) => s.id === id)?.weight ?? 0));

  return (
    <section className="mt-6" aria-label="Felyne skills">
      <div className="mb-2 flex flex-wrap items-center justify-between gap-x-6 gap-y-2">
        <h2 className="carved text-2xl">Felyne skills</h2>
        <div className="scroll-row" role="group" aria-label="Kind of skill">
          {[null, ...KINDS].map((k) => <button key={k ?? "all"} type="button" className="choice shrink-0" aria-pressed={kind === k} onClick={() => setKind(k)}>{k ?? "All 28"}</button>)}
        </div>
      </div>
      {RARITIES.map((label, rarity) => ({ label, rarity, skills: all.filter((s) => s.rarity === rarity) })).reverse().filter(({ skills }) => skills.length).map(({ label, rarity, skills }) => (
        <div key={label} className={`mb-4 rarity-${rarity}`}>
          <h3 className="skill-rank"><span aria-hidden="true">{"◆".repeat(rarity + 1)}</span>{label}</h3>
          <ul className="grid gap-2 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
            {skills.map(({ id, name }) => (
              <li key={id}>
                <button type="button" className="skill-card" aria-pressed={wanted === id} onClick={() => onWant(id)}>
                  <span className="flex items-baseline justify-between gap-2"><strong className="text-lg text-(--rare)">{name}</strong><strong className="numbers shrink-0 text-note">{FELYNE_SKILLS[id].gives}</strong></span>
                  <span className="block flex-1">{FELYNE_SKILLS[id].text}</span>
                  <span className="numbers mt-1.5 flex items-center gap-3 text-base text-dust">
                    {RARITY_LEVELS.map((level) => <span key={level}>Lv{level} <span className="text-bone">{best(id, level)}%</span></span>)}
                  </span>
                </button>
              </li>
            ))}
          </ul>
        </div>
      ))}
      <p className="max-w-[75ch] text-base text-dust">
        Each cat at work rolls once. How much it likes the two foods and its level decide whether it brings a skill. The percentages are the best share a cat can give to this one, at level 1, 4 and 7.
        Rarity is how often a skill comes up over all kinds of cats. Tap a skill to find the cats and the meal for it. What the skills do comes from players&apos; notes on this game; Gunpowder and Throw were read in its code.
      </p>
    </section>
  );
}
