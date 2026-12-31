import { notFound } from "next/navigation";
import { PageHead } from "@/components/page-head";
import { weaponLines } from "@/lib/data/gear";
import { CLASSES, term } from "@/lib/labels";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.weaponsClass;

interface Props {
  params: Promise<{ class: string }>;
}

const kindOf = async (params: Props["params"]) => {
  const { class: slug } = await params;
  return CLASSES.find((c) => c.slug === slug) ?? notFound();
};

export async function generateMetadata({ params }: Props) {
  const { name, slug } = await kindOf(params);
  const count = weaponLines(name).length;
  return pageMetadata({
    title: fillIn(texts.nameAllCountAndTheir, { name: term(name), count }),
    description: fillIn(texts.allCountWeaponsOfThe, { count, name: term(name), game: GAME }),
    path: `/weapons/${slug}/`,
  });
}

export default async function ClassPage({ params }: Props) {
  const { name, slug } = await kindOf(params);
  return (
    <PageHead title={term(name)} trail={[{ name: texts.weapons, path: "/weapons/" }]} path={`/weapons/${slug}/`}>
      <p>{texts.linesAreUpgradesPointAt}</p>
    </PageHead>
  );
}
