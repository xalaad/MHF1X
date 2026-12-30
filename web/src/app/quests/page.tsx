import { PageHead } from "@/components/page-head";
import { QuestBoard } from "@/components/quest-board";
import { questLines } from "@/lib/data/quests";
import { GAME, pageMetadata } from "@/lib/site";

export const metadata = pageMetadata({
  title: "All quests with their rewards",
  description: `All 265 quests of ${GAME}: village, Gathering Hall, treasure hunts, training and events, with rewards, carves and gathering points in percent.`,
  path: "/quests/",
});

export default function QuestsPage() {
  return (
    <>
      <PageHead title="Quest board" path="/quests/"><p>All quests in one list. Take a card to see all it gives.</p></PageHead>
      <QuestBoard quests={questLines()} />
    </>
  );
}
