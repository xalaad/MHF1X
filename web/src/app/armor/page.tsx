import { ArmorBuilder } from "@/components/armor-builder";
import { PageHead } from "@/components/page-head";
import { GAME, pageMetadata } from "@/lib/site";

export const metadata = pageMetadata({
  title: "Armor set builder and skill search",
  description: `Dress a hunter in 3D with all 1,357 armor pieces of ${GAME}, see defense, resistances and skills add up, and find sets by skill.`,
  path: "/armor/",
});

export default function ArmorPage() {
  return (
    <>
      <PageHead title="Dress the hunter" path="/armor/"><p>Take a set, then swap pieces. Click what you wear for its materials.</p></PageHead>
      <ArmorBuilder />
    </>
  );
}
