import { PageHead } from "@/components/page-head";
import { QuestBoard } from "@/components/quest-board";
import { questLines } from "@/lib/data/quests";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.quests;

export const metadata = pageMetadata({
  title: texts.allQuestsWithTheirRewards,
  description: fillIn(texts.all265QuestsOfGame, { game: GAME }),
  path: "/quests/",
});

export default function QuestsPage() {
  return (
    <>
      <PageHead title={texts.questBoard} path="/quests/"><p>{texts.allQuestsInOneList}</p></PageHead>
      <QuestBoard quests={questLines()} />
    </>
  );
}
