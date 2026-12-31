import type { ReactNode } from "react";
import { capital } from "@/lib/labels";
import words from "#locale/weapons.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.weaponParts;

const COLOURS: Record<string, string> = {
  fire: "text-[#ff8a6a]", water: "text-[#7fd6c0]", thunder: "text-[#fff08a]", dragon: "text-[#ff9ac8]",
  poison: "text-[#e79ac0]", paralysis: "text-[#ffe14a]", sleep: "text-[#b8e0b0]",
};
export const SHARPNESS = ["#c8342c", "#e07a2e", "#e8d23a", "#46b84a", "#4a7fe0", "#e8e8e8"];
const LONGEST = 400; // points, the end of the bar in the game
const NAMES = ["red", "orange", "yellow", "green", "blue", "white"];

export function Special({ values }: { values: Record<string, number> }) {
  return Object.entries(values).map(([name, value]) => <span key={name} className={COLOURS[name]}>{capital(name)} {value}</span>);
}

/** A number of a weapon beside the most that its class has. */
export function Strength({ label, value, best, children }: { label: string; value: number; best: number; children?: ReactNode }) {
  return (
    <div>
      <p className="flex items-baseline justify-between gap-3"><span className={COLOURS[label.toLowerCase()] ?? "text-dust"}>{label}</span><span className="numbers"><strong className="text-xl">{value}</strong>{children}</span></p>
      <span className={`chance block ${COLOURS[label.toLowerCase()] ?? "text-note"}`} role="img" aria-label={fillIn(texts.roundOfTheBestIn, { round: Math.round((100 * value) / best), best })}><span style={{ width: `${(100 * value) / best}%` }} /></span>
    </div>
  );
}

/** A blade in one bar: its colours as they are, then in grey what the skill Sharpness +1 adds. */
export function SharpnessBar({ values, plus = values, className = "h-4" }: { values: number[]; plus?: number[] | null; className?: string }) {
  const parts = [...values.map((n, i) => ({ n, i, more: false })), ...(plus ?? values).map((n, i) => ({ n: n - values[i], i, more: true }))].filter(({ n }) => n > 0);
  return (
    <span role="img" aria-label={fillIn(texts.sharpnessList, { list: parts.map(({ n, i, more }) => `${NAMES[i]} ${n}${more ? texts.withSharpness1 : ""}`).join(", ") })} className={`flex border border-dust/70 bg-black p-px ${className}`}>
      {parts.map(({ n, i, more }) => <span key={`${i} ${more}`} className={more ? "with-skill" : ""} style={{ width: `${(100 * n) / LONGEST}%`, backgroundColor: SHARPNESS[i] }} />)}
    </span>
  );
}

/** The bar with its best colour in words. */
export function Sharpness({ values, plus }: { values: number[]; plus: number[] }) {
  const best = values.findLastIndex((n) => n > 0);
  const more = plus.flatMap((n, i) => (n > values[i] ? [`${NAMES[i]} ${n - values[i]}`] : []));
  return (
    <div>
      <p className="mb-1 flex items-baseline justify-between gap-3"><span className="text-dust">{texts.sharpness}</span><span className="numbers">{NAMES[best]} <strong>{values[best]}</strong></span></p>
      <SharpnessBar values={values} plus={plus} />
      <p className="numbers mt-0.5 text-base leading-tight text-dust">{more.length ? <><span className="with-skill mr-1.5 inline-block h-2.5 w-5 bg-dust" />{fillIn(texts.sharpness1AddsMore, { more: more.join(" and ") })}</> : texts.fullSharpness1AddsNothing}</p>
    </div>
  );
}
