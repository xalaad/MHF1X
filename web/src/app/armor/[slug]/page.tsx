import Link from "next/link";
import { notFound } from "next/navigation";
import { Costs } from "@/components/costs";
import { ModelView } from "@/components/model-view";
import { PageHead } from "@/components/page-head";
import { GearPicture } from "@/components/picture";
import { PlanButton } from "@/components/plan-button";
import { RarityMark } from "@/components/rarity";
import { twin } from "@/lib/data/db";
import { pieceBySlug, pieceLook, skillTrees } from "@/lib/data/gear";
import { ELEMENTS, money, PARTS, signed, STAGES, term } from "@/lib/labels";
import { armorModel } from "@/lib/paths";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.armorSlug;

interface Props {
  params: Promise<{ slug: string }>;
}

export const generateStaticParams = () => []; // made when somebody asks for one, then kept

export async function generateMetadata({ params }: Props) {
  const piece = pieceBySlug((await params).slug);
  if (!piece) notFound();
  return pageMetadata({
    title: fillIn(texts.nameTwinSkillsAndMaterials, { name: piece.name, twin: twin("armor", piece) }),
    description: fillIn(texts.namePartsArmorOfGame, { name: piece.name, parts: PARTS[piece.part].toLowerCase(), game: GAME, defense: piece.defense, rarity: piece.rarity }),
    path: `/armor/${piece.slug}/`,
  });
}

export default async function PiecePage({ params }: Props) {
  const piece = pieceBySlug((await params).slug);
  if (!piece) notFound();
  const trees = new Map(skillTrees().map((tree) => [tree.id, tree]));
  const [male, female] = piece.looks;
  const model = male ? armorModel("male", piece.part, male) : female ? armorModel("female", piece.part, female) : null;
  const hunter = `${male === null ? "female" : "male"}-${piece.blademaster ? "blademaster" : "gunner"}`;
  const path = `/armor/${piece.slug}/`;
  return (
    <>
      <PageHead title={piece.name} trail={[{ name: texts.armor, path: "/armor/" }]} path={path}><p>{piece.text}</p></PageHead>
      <div className="grid gap-5 md:grid-cols-[22rem_1fr] md:items-start">
        <div className={`panel rarity-${piece.rarity}`}>
          {model ? <ModelView models={[model]} label={fillIn(texts.nameIn3d, { name: piece.name })} turn={0.45} tilt={0.1} className="stage glow aspect-square" />
            : <div className="stage glow grid aspect-square place-items-center"><GearPicture src={null} icon={piece.part} rarity={piece.rarity} size={160} /></div>}
          <Link href={`/armor/?hunter=${hunter}&wear=${piece.id}`} className="button w-full">{texts.tryItOn}</Link>
        </div>
        <div className="panel">
          <dl className="grid grid-cols-3 gap-y-2 p-3 sm:grid-cols-6 [&_dd]:text-xl [&_dd]:font-bold [&_dt]:text-base [&_dt]:text-dust">
            <div><dt>{texts.defense}</dt><dd className="numbers text-note">{piece.defense}</dd></div>
            {ELEMENTS.map((name, i) => <div key={name}><dt>{term(name)}</dt><dd className="numbers">{signed(piece.resistance[i])}</dd></div>)}
            <div><dt>{texts.rarity}</dt><dd><RarityMark rarity={piece.rarity} className="text-xl!" /></dd></div>
          </dl>
          <p className="px-3 text-dust">
            {[PARTS[piece.part], piece.blademaster && piece.gunner ? texts.blademastersAndGunners : piece.gunner ? texts.gunnersOnly : texts.blademastersOnly,
              male === null ? texts.womenOnly : female === null ? texts.menOnly : null].filter(Boolean).join(", ")}
            {piece.stage !== null && fillIn(texts.itsMaterialsStages, { stages: STAGES[piece.stage] })}{piece.buy > 0 && fillIn(texts.inTheShopPrice, { price: money(piece.buy) })}
          </p>
          <h2 className="bar-title mt-3">{texts.skillPoints}</h2>
          {piece.skills.length ? (
            <ul>
              {piece.skills.map(([id, points]) => {
                const tree = trees.get(id)!;
                const levels = tree.skills.filter((s) => (s.points > 0) === (points > 0));
                return (
                  <li key={id} className="row min-h-14 border-b border-weave-light hover:bg-transparent">
                    <strong className={`numbers w-10 text-xl ${points < 0 ? "text-most" : "text-jade"}`}>{signed(points)}</strong>
                    <span className="leading-tight"><Link className="link font-bold" href={`/armor/?skill=${tree.slug}`}>{tree.name}</Link>
                      <span className="block text-base text-dust">{levels.map((s) => fillIn(texts.nameAtPoints, { name: s.name, points: signed(s.points) })).join(", ") || texts.countsTheChestsPointsOnce}</span></span>
                  </li>
                );
              })}
            </ul>
          ) : <p className="p-3 text-dust">{texts.none}</p>}
          <h2 className="bar-title mt-3">{fillIn(texts.materialsMore, { more: piece.forge > 0 && `, ${money(piece.forge)}` })}</h2>
          <div className="p-3">
            {piece.costs.length ? (
              <>
                <Costs costs={piece.costs} className={piece.costs.length > 1 ? "sm:columns-2 sm:gap-8 [&>*]:break-inside-avoid" : ""} />
                <PlanButton className="mt-3" goal={{ key: `piece ${piece.id}`, name: piece.name, note: PARTS[piece.part], path, picture: pieceLook({ part: piece.part, male, female }), needs: piece.costs.map(({ item, count }) => ({ id: item.id, count })) }} />
              </>
            ) : <p className="text-dust">{fillIn(texts.theSmithDoesntMakeIt, { more: piece.buy > 0 && fillIn(texts.itCostsPriceWhereIt, { price: money(piece.buy) }) })}</p>}
          </div>
          {piece.sets.map((set) => (
            <section key={set.name + set.hunter}>
              <h2 className="bar-title">{fillIn(texts.nameSet, { name: set.name })}</h2>
              <ul className="grid sm:grid-cols-2">
                {set.pieces.map((other) => (
                  <li key={other.slug}>
                    <Link href={`/armor/${other.slug}/`} aria-current={other.slug === piece.slug ? "page" : undefined} className="row min-h-14">
                      <GearPicture src={pieceLook(other)} icon={other.part} rarity={other.rarity} size={44} /><span className="flex-1">{other.name}</span><RarityMark rarity={other.rarity} />
                    </Link>
                  </li>
                ))}
              </ul>
            </section>
          ))}
        </div>
      </div>
    </>
  );
}
