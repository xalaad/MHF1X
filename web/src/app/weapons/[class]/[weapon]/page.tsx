import Link from "next/link";
import { notFound } from "next/navigation";
import { PageHead } from "@/components/page-head";
import { Sharpness, Strength } from "@/components/weapon-parts";
import { WeaponBench } from "@/components/weapon-bench";
import { twin } from "@/lib/data/db";
import { allWeapons, classBest, targetsOf, weaponBySlug } from "@/lib/data/gear";
import { capital, classSlug, ELEMENTS, money, term } from "@/lib/labels";
import { monsterPicture, weaponPath } from "@/lib/paths";
import { asset, GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.weaponsClassWeapon;

const ELEMENT = new Set<string>(ELEMENTS.map((name) => name.toLowerCase()));

interface Props {
  params: Promise<{ class: string; weapon: string }>;
}

export const generateStaticParams = () => allWeapons().map((w) => ({ class: classSlug(w.class), weapon: w.slug }));

async function weaponOf(params: Props["params"]) {
  const { class: kind, weapon: slug } = await params;
  const weapon = weaponBySlug(slug);
  return weapon && classSlug(weapon.class) === kind ? weapon : notFound();
}

export async function generateMetadata({ params }: Props) {
  const weapon = await weaponOf(params);
  const materials = weapon.ways[0].total.slice(0, 4).map((c) => c.item.name).join(", ");
  return pageMetadata({
    title: fillIn(texts.nameClassTwinMaterials, { name: weapon.name, class: term(weapon.class), twin: twin("weapons", weapon) }),
    description: fillIn(texts.nameAClassOfGame, { name: weapon.name, class: term(weapon.class), game: GAME, shown_attack: weapon.shown_attack, attack: weapon.attack, rarity: weapon.rarity }) +
      fillIn(texts.moreEveryWayToIt, { more: materials ? fillIn(texts.needsMaterials, { materials }) : "" }),
    path: weaponPath(weapon),
  });
}

export default async function WeaponPage({ params }: Props) {
  const weapon = await weaponOf(params);
  const best = classBest(weapon.class);
  const targets = targetsOf(weapon.special);
  const about = (
    <>
      <PageHead title={weapon.name} trail={[{ name: texts.weapons, path: "/weapons/" }, { name: term(weapon.class), path: `/weapons/${classSlug(weapon.class)}/` }]} path={weaponPath(weapon)}>
        <p className="leading-snug">{weapon.text}</p>
      </PageHead>
      <div className="grid gap-2.5">
        <Strength label={texts.attack} value={weapon.shown_attack} best={best.attack}><span className="text-dust">{" "}{fillIn(texts.trueAttack, { attack: weapon.attack })}</span></Strength>
        {Object.entries(weapon.special).map(([name, value]) => <Strength key={name} label={capital(term(name))} value={value} best={best[name]} />)}
        {weapon.sharpness && <Sharpness values={weapon.sharpness} plus={weapon.sharpness_plus!} />}
        <p className="flex flex-wrap gap-x-5 text-dust"><span>{richText(texts.rarityRarity, { strong: (inner) => <strong className={`rarity-${weapon.rarity} text-(--rarity)`}>{inner}</strong>, rarity: weapon.rarity })}</span>
          {weapon.defense > 0 && <span>{richText(texts.defenseDefense, { strong: (inner) => <strong className="text-bone">{inner}</strong>, defense: weapon.defense })}</span>}
          {weapon.buy > 0 && !weapon.ways[0].total.length && <span>{richText(texts.pricePrice, { strong: (inner) => <strong className="text-bone">{inner}</strong>, price: money(weapon.buy) })}</span>}</p>
        {weapon.sharpness && weapon.sharpness.join() !== weapon.sharpness_plus!.join() && <p><Link href="/armor/?skill=artisan" className="link text-base text-dust">{texts.armorForSharpness1}</Link></p>}
      </div>
    </>
  );
  const good = {
    id: "good", label: texts.goodAgainst, content: targets.map(({ name, monsters }) => (
      <section key={name} className="mb-4">
        <h2 className="mb-1 font-bold text-note">{ELEMENT.has(name) ? fillIn(texts.nameHurtsTheseMost, { name: capital(term(name)) }) : fillIn(texts.leastNameNeeded, { name: term(name) })}</h2>
        <ul className="grid grid-cols-3 gap-1">
          {monsters.map((m) => (
            <li key={m.slug}><Link href={`/monsters/${m.slug}/`} className="lair block h-full p-1 text-center text-sm leading-tight"><img src={asset(monsterPicture(m.slug, "small"))} alt="" width={320} height={207} loading="lazy" className="w-full" />{m.name}</Link></li>
          ))}
        </ul>
      </section>
    )),
  };
  return <WeaponBench key={weapon.id} weapon={weapon} about={about} more={targets.length ? [good] : []} />;
}
