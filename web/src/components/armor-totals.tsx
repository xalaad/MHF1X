import type { Totals } from "@/lib/armor";
import { ELEMENTS, signed, term } from "@/lib/labels";
import words from "#locale/armor.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.armorTotals;

/** What an outfit adds up to. Skills that are active glow; the others say how many points they lack. */
export function ArmorTotals({ totals }: { totals: Totals }) {
  return (
    <>
      <dl className="grid grid-cols-5 text-center [&_dt]:text-sm">
        <div className="p-1"><dt className="text-dust">{texts.defense}</dt><dd className="numbers text-3xl leading-none font-bold text-note">{totals.defense}</dd></div>
        {ELEMENTS.map((name, i) => (
          <div key={name} className="p-1">
            <dt className="text-dust">{term(name)}</dt>
            <dd className={`numbers text-2xl leading-tight font-bold ${totals.resistance[i] < 0 ? "text-most" : ""}`}>{signed(totals.resistance[i])}</dd>
          </div>
        ))}
      </dl>
      <h3 className="bar-title mt-2">{texts.skills}</h3>
      {!totals.trees.length && <p className="p-3 text-dust">{texts.noSkillPointsYet}</p>}
      <ul>
        {totals.trees.map(({ tree, points, skill, good, next }) => (
          <li key={tree.id} className={`border-b border-weave-light px-3 py-1.5 ${skill ? (good ? "bg-pick/40" : "bg-[#7a2a1c]/50") : ""}`}>
            <p className="flex justify-between gap-3 leading-tight">
              <span>{skill ? <strong>{skill}</strong> : <span className="text-dust">{tree.name}</span>}</span>
              <span className={`numbers font-bold ${good ? "text-jade" : "text-most"}`}>{signed(points)}</span>
            </p>
            {good && next && (
              <p className="numbers flex items-center gap-2 text-base text-dust">
                <span className="chance flex-1 text-jade" aria-hidden="true"><span style={{ width: `${(100 * points) / next.points}%` }} /></span>
                {fillIn(texts.nMoreForName, { n: next.points - points, name: next.name })}
              </p>
            )}
          </li>
        ))}
      </ul>
    </>
  );
}
