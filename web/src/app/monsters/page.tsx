import { MonsterHall } from "@/components/monster-hall";
import { PageHead } from "@/components/page-head";
import { monsterLines } from "@/lib/data/monsters";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.monsters;

export const metadata = pageMetadata({
  title: texts.allMonstersWeaknessesHitzonesAnd,
  description: fillIn(texts.all45MonstersOfGame, { game: GAME }),
  path: "/monsters/",
});

export default function MonstersPage() {
  const monsters = monsterLines();
  return (
    <>
      <PageHead title={texts.monsters} path="/monsters/"><p>{texts.byTheirKindOrSide}</p></PageHead>
      <MonsterHall monsters={monsters} />
    </>
  );
}
