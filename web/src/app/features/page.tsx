import { FeatureTiles } from "@/components/feature-tiles";
import { PageHead } from "@/components/page-head";
import { FEATURES } from "@/data/features";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.features;

const count = FEATURES.reduce((sum, group) => sum + group.features.length, 0);

export const metadata = pageMetadata({
  title: texts.mhf1xFeaturesAllThatThe,
  description: fillIn(texts.allCountFeaturesOfThe, { count, game: GAME }),
  path: "/features/",
});

export default function FeaturesPage() {
  return <><PageHead title={texts.features} path="/features/"><p>{fillIn(texts.countFeaturesOfTheMod, { count })}</p></PageHead><FeatureTiles /></>;
}
