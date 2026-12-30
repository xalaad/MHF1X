import { HunterProfile } from "@/components/hunter-profile";
import { PageHead } from "@/components/page-head";
import { GAME, pageMetadata } from "@/lib/site";

export const metadata = pageMetadata({
  title: "Your hunter: save file, wishlist and best quests",
  description: `Load your ${GAME} save in the browser: see your hunter, what the smith can make from your box, the quests you still have to do, and the best quests for your wishlist.`,
  path: "/hunter/",
});

export default function HunterPage() {
  return <><PageHead title="Your hunter" path="/hunter/" /><HunterProfile /></>;
}
