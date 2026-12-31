import { KitchenTable } from "@/components/kitchen-table";
import { PageHead } from "@/components/page-head";
import { fact } from "@/lib/data/db";
import { GAME, pageMetadata } from "@/lib/site";
import type { Kitchen } from "@/lib/types";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.kitchen;

export const metadata = pageMetadata({
  title: texts.felyneKitchenMealsAndSkill,
  description: fillIn(texts.whatEveryMealInThe, { game: GAME }),
  path: "/kitchen/",
});

export default function KitchenPage() {
  return (
    <>
      <PageHead title={texts.felyneKitchen} path="/kitchen/">
        <p>{texts.pointAtAFoodTo}</p>
      </PageHead>
      <KitchenTable kitchen={fact<Kitchen>("kitchen")} />
    </>
  );
}
