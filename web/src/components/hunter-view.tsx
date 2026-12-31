"use client";

import { type ReactNode, useMemo } from "react";
import type { Outfit } from "@/lib/armor";
import { PART_ORDER } from "@/lib/labels";
import { armorModel } from "@/lib/paths";
import type { Gender, Part } from "@/lib/types";
import { ModelView } from "./model-view";
import words from "#locale/monsters.json" with { type: "json" };

const texts = words.hunterView;

/** The room around a hunter, so that nobody changes size with their clothes. */
const BOUNDS = { low: [-46, -106, -30], high: [46, 74, 30] };
const LEATHER: Record<Part, number> = { head: 0, chest: 6, arms: 6, waist: 6, legs: 0 };
const FACE = 2;

export function HunterView({ outfit, gender, hair, leather, poster, className }: { outfit: Outfit; gender: Gender; hair: number; leather: Outfit; poster?: ReactNode; className?: string }) {
  const models = useMemo(() => {
    const at = gender === "male" ? 0 : 1;
    const parts = PART_ORDER.map((part) => {
      const look = outfit[part]?.looks[at] || leather[part]?.looks[at];
      // Piercings can't be seen, and without a helmet the hunter shows their hair
      if (part === "head") return armorModel(gender, part, outfit.head?.looks[at] || hair);
      return armorModel(gender, part, look || LEATHER[part]);
    });
    return [armorModel(gender, "face", FACE), ...parts];
  }, [outfit, gender, hair, leather]);
  return <ModelView models={models} label={texts.theHunterIn3d} turn={0.4} tilt={0.06} bounds={BOUNDS} poster={poster} className={className} />;
}
