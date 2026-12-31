import { HunterProfile } from "@/components/hunter-profile";
import { PageHead } from "@/components/page-head";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.hunter;

export const metadata = pageMetadata({
  title: texts.yourHunterSaveFileWishlist,
  description: fillIn(texts.loadYourGameSaveIn, { game: GAME }),
  path: "/hunter/",
});

export default function HunterPage() {
  return <><PageHead title={texts.yourHunter} path="/hunter/" /><HunterProfile /></>;
}
