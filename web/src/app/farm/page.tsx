import { FarmMenu } from "@/components/farm-menu";
import { ItemIcon } from "@/components/item-icon";
import { ItemLink } from "@/components/item-link";
import { PageHead } from "@/components/page-head";
import { Section } from "@/components/section";
import { itemLines } from "@/lib/data/items";
import { GAME, pageMetadata } from "@/lib/site";

export const metadata = pageMetadata({
  title: "Kokoto Farm in one menu, with the MHF1X mod",
  description: `The farm menu that the MHF1X mod adds to ${GAME}: one press harvests everything into the item box, plants the fields and runs the machines.`,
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
      <PageHead title="Kokoto Farm" path="/farm/">
        <p>The mod runs the whole farm from one box: at the farm's entrance, and in the Gathering Hall between the tables and the quest board. Try its menu here.</p>
      </PageHead>
      <FarmMenu seeds={named(SEEDS)} dung={named(FERTILIZER).map((i) => i.name).join(" or ")} bombs={BOMBS.map(([id, gives]) => ({ ...items.get(id)!, gives })).reverse()} />
      <div className="grid gap-x-8 md:grid-cols-2">
        <Section title="What you can plant">
          <ul className="grid grid-cols-2 bg-weave/80">{named(SEEDS).map((item) => <li key={item.id}><ItemLink item={item} className="row"><ItemIcon item={item} />{item.name}</ItemLink></li>)}</ul>
        </Section>
        <Section title="Good to know">
          <ul className="list-disc space-y-2 pl-5 marker:text-jade">
            <li>Seeds, fertilizer, Nets and bombs come from the item box first, then from your pouch.</li>
            <li>There is no meter to stop: the machines give their best result, and every cast catches a fish.</li>
            <li>It needs 12 free places in the item box to start, and doesn't plant by itself.</li>
            <li>What you haven't built yet is shown as “Not built yet”.</li>
          </ul>
        </Section>
      </div>
    </>
  );
}
