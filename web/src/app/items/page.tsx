import { ItemList } from "@/components/item-list";
import { PageHead } from "@/components/page-head";
import { itemLines } from "@/lib/data/items";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.items;

export const metadata = pageMetadata({
  title: texts.allItemsAndWhereTo,
  description: fillIn(texts.all667ItemsOfGame, { game: GAME }),
  path: "/items/",
});

export default function ItemsPage() {
  return (
    <>
      <PageHead title={texts.items} path="/items/"><p>{texts.whereEachOneComesFrom}</p></PageHead>
      <ItemList items={itemLines()} />
    </>
  );
}
