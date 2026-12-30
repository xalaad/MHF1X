import { FeatureTiles } from "@/components/feature-tiles";
import { PageHead } from "@/components/page-head";
import { FEATURES } from "@/data/features";
import { GAME, pageMetadata } from "@/lib/site";

const count = FEATURES.reduce((sum, group) => sum + group.features.length, 0);

export const metadata = pageMetadata({
  title: "MHF1X features: all that the mod changes",
  description: `All ${count} features of the free MHF1X mod for ${GAME}: monster health, damage numbers, drop chances, farm menu, meal forecast, online halls, 60 FPS and more.`,
  path: "/features/",
});

export default function FeaturesPage() {
  return <><PageHead title="Features" path="/features/"><p>{count} features of the mod and of MHX Connect, its app for Android and Windows. Almost everything in the game can be switched. Tap one to see more.</p></PageHead><FeatureTiles /></>;
}
