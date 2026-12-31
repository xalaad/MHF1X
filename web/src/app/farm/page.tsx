import { FarmMenu } from "@/components/farm-menu";
import { ItemIcon } from "@/components/item-icon";
import { ItemLink } from "@/components/item-link";
import { PageHead } from "@/components/page-head";
import { Section } from "@/components/section";
import { itemLines } from "@/lib/data/items";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.farm;

export const metadata = pageMetadata({
  title: texts.kokotoFarmInOneMenu,
  description: fillIn(texts.theFarmMenuThatThe, { game: GAME }),
  path: "/farm/",
});

const SEEDS = [71, 131, 132, 135, 150, 151, 152, 155, 157, 158];
const FERTILIZER = [54, 55];
const BOMBS = [[67, 2], [69, 4], [68, 6], [70, 8]];

export default function FarmPage() {
  const items = new Map(itemLines().map((item) => [item.id, item]));
  const named = (ids: number[]) => ids.map((id) => items.get(id)!);
  return (
    <>
      <PageHead title={texts.kokotoFarm} path="/farm/">
        <p>{texts.theModRunsTheWhole}</p>
      </PageHead>
      <FarmMenu seeds={named(SEEDS)} dung={named(FERTILIZER).map((i) => i.name).join(" or ")} bombs={BOMBS.map(([id, gives]) => ({ ...items.get(id)!, gives })).reverse()} />
      <div className="grid gap-x-8 md:grid-cols-2">
        <Section title={texts.whatYouCanPlant}>
          <ul className="grid grid-cols-2 bg-weave/80">{named(SEEDS).map((item) => <li key={item.id}><ItemLink item={item} className="row"><ItemIcon item={item} />{item.name}</ItemLink></li>)}</ul>
        </Section>
        <Section title={texts.goodToKnow}>
          <ul className="list-disc space-y-2 pl-5 marker:text-jade">
            <li>{texts.seedsFertilizerNetsAndBombs}</li>
            <li>{texts.thereIsNoMeterTo}</li>
            <li>{texts.itNeeds12FreePlaces}</li>
            <li>{texts.whatYouHaventBuiltYet}</li>
          </ul>
        </Section>
      </div>
    </>
  );
}
