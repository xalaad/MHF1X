import { notFound } from "next/navigation";
import { ItemView } from "@/components/item-view";
import { PageHead } from "@/components/page-head";
import { PlanButton } from "@/components/plan-button";
import { twin } from "@/lib/data/db";
import { inWords, itemBySlug } from "@/lib/data/items";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";
import { term } from "@/lib/labels";

const texts = words.itemsSlug;

interface Props {
  params: Promise<{ slug: string }>;
}

export const generateStaticParams = () => []; // made when somebody asks for one, then kept

export async function generateMetadata({ params }: Props) {
  const item = itemBySlug((await params).slug);
  if (!item) notFound();
  const best = item.sources.filter((s) => s.chance).slice(0, 3).map(inWords).join(", ");
  return pageMetadata({
    title: fillIn(texts.nameTwinWhereToGet, { name: item.name, twin: twin("items", item) }),
    description: fillIn(texts.nameInGameRarityRarity, { name: item.name, game: GAME, rarity: item.rarity, more: best ? fillIn(texts.bestFromBest, { best }) : "" }),
    path: `/items/${item.slug}/`,
  });
}

export default async function ItemPage({ params }: Props) {
  const item = itemBySlug((await params).slug);
  if (!item) notFound();
  const path = `/items/${item.slug}/`;
  return (
    <>
      <PageHead title={item.name + twin("items", item)} trail={[{ name: texts.items, path: "/items/" }]} path={path}>
        <PlanButton goal={{ key: `item ${item.id}`, name: item.name, note: term("Item"), path, picture: null, needs: [{ id: item.id, count: 1 }] }} className="mt-2" />
      </PageHead>
      <div className="panel"><ItemView item={item} /></div>
    </>
  );
}
