import { KitchenTable } from "@/components/kitchen-table";
import { PageHead } from "@/components/page-head";
import { fact } from "@/lib/data/db";
import { skillsOf } from "@/lib/kitchen";
import { GAME, pageMetadata } from "@/lib/site";
import type { Kitchen } from "@/lib/types";

export const metadata = pageMetadata({
  title: "Felyne Kitchen: meals and skill chances",
  description: `What every meal in the ${GAME} kitchen does, and the exact chance of all 28 Felyne skills, by your cats' tastes, levels and skills.`,
  path: "/kitchen/",
});

const RANKS = [1, 4, 7];

export default function KitchenPage() {
  const kitchen = fact<Kitchen>("kitchen");
  const skills = Object.entries(kitchen.skills).map(([id, name]) => {
    const sets = kitchen.sets.map((_, set) => set).filter((set) => kitchen.sets[set].slice(0, 3).includes(Number(id)));
    return { id, name, cats: sets.length, best: RANKS.map((level) => Math.max(...sets.map((set) => skillsOf(kitchen, set, level).find((s) => s.id === Number(id))!.weight))) };
  }).sort((a, b) => a.name.localeCompare(b.name));
  return (
    <>
      <PageHead title="Felyne Kitchen" path="/kitchen/">
        <p>Point at a food to see what comes of it. The chances are the game's own.</p>
      </PageHead>
      <KitchenTable kitchen={kitchen} />
      <details className="mt-3">
        <summary className="min-h-11 py-2 font-bold text-note">All 28 Felyne skills, and how the chances work</summary>
        <div className="panel scroll-row">
          <table className="numbers w-full min-w-[34rem] text-left [&_td]:px-3 [&_th]:px-3 [&_th]:py-1">
            <thead className="bar-title">
              <tr><th scope="col" rowSpan={2}>Skill</th><th scope="col" rowSpan={2}>Kinds of cats that have it</th><th scope="colgroup" colSpan={3}>Best share of a cat's skills at level</th></tr>
              <tr><th scope="col">1 to 3</th><th scope="col">4 to 6</th><th scope="col">7 to 9</th></tr>
            </thead>
            <tbody>
              {skills.map(({ id, name, cats, best }) => (
                <tr key={id} className="border-t border-weave-light"><th scope="row">{name}</th><td>{cats} of {kitchen.sets.length}</td>{best.map((share, i) => <td key={i}>{share}%</td>)}</tr>
              ))}
            </tbody>
          </table>
        </div>
        <p className="mt-3 max-w-[70ch] text-dust">
          Each cat at work rolls once. How much it likes the two foods and its level decide whether it brings a skill, and the share decides which one.
          The number of cats at work also changes what a pair of foods does.
        </p>
      </details>
    </>
  );
}
