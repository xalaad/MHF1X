import { FlareBoard } from "@/components/flare-board";
import { PageHead } from "@/components/page-head";
import { onlineQuests } from "@/lib/data/quests";
import { GAME, pageMetadata } from "@/lib/site";
import { fillIn } from "@/lib/text";
import words from "#locale/sos.json" with { type: "json" };

const texts = words.page;

export const metadata = pageMetadata({ title: texts.title, description: fillIn(texts.description, { game: GAME }), path: "/sos/" });

export default function SosPage() {
  return (
    <>
      <PageHead title={texts.heading} path="/sos/"><p>{texts.intro}</p></PageHead>
      <FlareBoard quests={onlineQuests()} />
    </>
  );
}
