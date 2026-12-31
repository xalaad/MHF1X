import Link from "next/link";
import { PageHead } from "@/components/page-head";
import { bestWeapons, weaponCounts } from "@/lib/data/gear";
import { CLASSES, term } from "@/lib/labels";
import { weaponPicture } from "@/lib/paths";
import { asset, GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.weapons;

export const metadata = pageMetadata({
  title: texts.weaponTreesUpgradesAndMaterials,
  description: fillIn(texts.theWeaponTreesOfGame, { game: GAME }),
  path: "/weapons/",
});

const SHOWN = 4;

export default function WeaponsPage() {
  const counts = weaponCounts();
  return (
    <>
      <PageHead title={texts.chooseYourWeapon} path="/weapons/" />
      <ul className="grid gap-1.5 md:grid-cols-4 md:gap-2 lg:grid-cols-7">
        {CLASSES.map(({ name, slug }) => {
          const [first, ...others] = bestWeapons(name, SHOWN);
          return (
            <li key={slug} className={`rarity-${first.rarity}`}>
              <Link href={`/weapons/${slug}/`} className="hook group flex h-full items-center gap-x-3 px-2 md:flex-col md:p-3 md:text-center lg:min-h-[min(26rem,calc(100dvh-14rem))]">
                <img src={asset(weaponPicture(first.model))} alt="" width={144} height={144} className="w-16 max-w-full md:my-auto md:w-36 transition-transform duration-200 group-hover:-rotate-6 group-hover:scale-115" />
                <span className="hidden justify-center md:flex">{others.map((w) => <img key={w.slug} src={asset(weaponPicture(w.model))} alt="" width={144} height={144} className="w-1/3 max-w-14" />)}</span>
                <strong className="carved flex-1 text-xl leading-tight font-normal md:mt-2 md:flex-none">{term(name)}</strong>
                <span className="text-dust">{countOf(texts.nWeapons, counts.find((c) => c.class === name)!.count)}</span>
              </Link>
            </li>
          );
        })}
      </ul>
    </>
  );
}
