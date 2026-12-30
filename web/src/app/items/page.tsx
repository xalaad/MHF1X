import { ItemList } from "@/components/item-list";
import { PageHead } from "@/components/page-head";
import { itemLines } from "@/lib/data/items";
import { GAME, pageMetadata } from "@/lib/site";

export const metadata = pageMetadata({
  title: "All items and where to get them",
  description: `All 667 items of ${GAME}: every monster, quest and gathering point that gives them, with the chance, and the gear they make.`,
  path: "/items/",
});

export default function ItemsPage() {
  return (
    <>
      <PageHead title="Items" path="/items/"><p>Where each one comes from, the best chance first, and what it makes.</p></PageHead>
      <ItemList items={itemLines()} />
    </>
  );
}
