import { notFound } from "next/navigation";
import { PageHead } from "@/components/page-head";
import { weaponLines } from "@/lib/data/gear";
import { CLASSES } from "@/lib/labels";
import { GAME, pageMetadata } from "@/lib/site";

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
    title: `${name}: all ${count} and their upgrades`,
    description: `All ${count} weapons of the class ${name} in ${GAME}, with pictures, attack, elements, upgrade paths and materials.`,
    path: `/weapons/${slug}/`,
  });
}

export default async function ClassPage({ params }: Props) {
  const { name, slug } = await kindOf(params);
  return (
    <PageHead title={name} trail={[{ name: "Weapons", path: "/weapons/" }]} path={`/weapons/${slug}/`}>
      <p>Lines are upgrades. Point at a weapon to see what it needs, open it for 3D and the best quests.</p>
    </PageHead>
  );
}
