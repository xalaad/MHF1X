import Link from "next/link";
import { notFound } from "next/navigation";
import { PageHead } from "@/components/page-head";
import { Sharpness, Strength } from "@/components/weapon-parts";
import { WeaponBench } from "@/components/weapon-bench";
import { twin } from "@/lib/data/db";
import { allWeapons, classBest, targetsOf, weaponBySlug } from "@/lib/data/gear";
import { capital, classSlug, ELEMENTS, money } from "@/lib/labels";
import { monsterPicture, weaponPath } from "@/lib/paths";
import { asset, GAME, pageMetadata } from "@/lib/site";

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
    title: `${weapon.name}, ${weapon.class}${twin("weapons", weapon)}: materials`,
    description: `${weapon.name}, a ${weapon.class} of ${GAME}: attack ${weapon.shown_attack} (true ${weapon.attack}), rarity ${weapon.rarity}. ` +
      `${materials ? `Needs ${materials}. ` : ""}Every way to it, and the best quests for its materials.`,
    path: weaponPath(weapon),
  });
}

export default async function WeaponPage({ params }: Props) {
  const weapon = await weaponOf(params);
  const best = classBest(weapon.class);
  const targets = targetsOf(weapon.special);
  const about = (
    <>
      <PageHead title={weapon.name} trail={[{ name: "Weapons", path: "/weapons/" }, { name: weapon.class, path: `/weapons/${classSlug(weapon.class)}/` }]} path={weaponPath(weapon)}>
        <p className="leading-snug">{weapon.text}</p>
      </PageHead>
      <div className="grid gap-2.5">
        <Strength label="Attack" value={weapon.shown_attack} best={best.attack}><span className="text-dust"> (true {weapon.attack})</span></Strength>
        {Object.entries(weapon.special).map(([name, value]) => <Strength key={name} label={capital(name)} value={value} best={best[name]} />)}
        {weapon.sharpness && <Sharpness values={weapon.sharpness} plus={weapon.sharpness_plus!} />}
        <p className="flex flex-wrap gap-x-5 text-dust"><span>Rarity <strong className={`rarity-${weapon.rarity} text-(--rarity)`}>{weapon.rarity}</strong></span>
          {weapon.defense > 0 && <span>Defense <strong className="text-bone">+{weapon.defense}</strong></span>}
          {weapon.buy > 0 && !weapon.ways[0].total.length && <span>Price <strong className="text-bone">{money(weapon.buy)}</strong></span>}</p>
        {weapon.sharpness && weapon.sharpness.join() !== weapon.sharpness_plus!.join() && <p><Link href="/armor/?skill=artisan" className="link text-base text-dust">Armor for Sharpness +1</Link></p>}
      </div>
    </>
  );
  const good = {
    id: "good", label: "Good against", content: targets.map(({ name, monsters }) => (
      <section key={name} className="mb-4">
        <h2 className="mb-1 font-bold text-note">{ELEMENT.has(name) ? `${capital(name)} hurts these most` : `Least ${name} needed`}</h2>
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
