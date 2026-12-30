import { notFound } from "next/navigation";
import { ItemView } from "@/components/item-view";
import { PageHead } from "@/components/page-head";
import { PlanButton } from "@/components/plan-button";
import { twin } from "@/lib/data/db";
import { inWords, itemBySlug } from "@/lib/data/items";
import { GAME, pageMetadata } from "@/lib/site";

interface Props {
  params: Promise<{ slug: string }>;
}

export const generateStaticParams = () => []; // made when somebody asks for one, then kept

export async function generateMetadata({ params }: Props) {
  const item = itemBySlug((await params).slug);
  if (!item) notFound();
  const best = item.sources.filter((s) => s.chance).slice(0, 3).map(inWords).join(", ");
  return pageMetadata({
    title: `${item.name}${twin("items", item)}: where to get it`,
    description: `${item.name} in ${GAME}, rarity ${item.rarity}. ${best ? `Best from ${best}. ` : ""}Every source with its chance, and all gear it makes.`,
    path: `/items/${item.slug}/`,
  });
}

export default async function ItemPage({ params }: Props) {
  const item = itemBySlug((await params).slug);
  if (!item) notFound();
  const path = `/items/${item.slug}/`;
  return (
    <>
      <PageHead title={item.name + twin("items", item)} trail={[{ name: "Items", path: "/items/" }]} path={path}>
        <PlanButton goal={{ key: `item ${item.id}`, name: item.name, note: "Item", path, picture: null, needs: [{ id: item.id, count: 1 }] }} className="mt-2" />
      </PageHead>
      <div className="panel"><ItemView item={item} /></div>
    </>
  );
}
