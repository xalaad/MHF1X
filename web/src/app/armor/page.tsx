import { ArmorBuilder } from "@/components/armor-builder";
import { PageHead } from "@/components/page-head";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.armor;

export const metadata = pageMetadata({
  title: texts.armorSetBuilderAndSkill,
  description: fillIn(texts.dressAHunterIn3d, { game: GAME }),
  path: "/armor/",
});

export default function ArmorPage() {
  return (
    <>
      <PageHead title={texts.dressTheHunter} path="/armor/"><p>{texts.takeASetThenSwap}</p></PageHead>
      <ArmorBuilder />
    </>
  );
}
