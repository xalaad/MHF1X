import { MonsterHall } from "@/components/monster-hall";
import { PageHead } from "@/components/page-head";
import { monsterLines } from "@/lib/data/monsters";
import { GAME, pageMetadata } from "@/lib/site";

export const metadata = pageMetadata({
  title: "All monsters: weaknesses, hitzones and drops",
  description: `All 45 monsters of ${GAME} in 3D and side by side in size, with the damage each part takes, their ailments, every drop with its chance, and their quests.`,
  path: "/monsters/",
});

export default function MonstersPage() {
  const monsters = monsterLines();
  return (
    <>
      <PageHead title="Monsters" path="/monsters/"><p>By their kind, or side by side in size.</p></PageHead>
      <MonsterHall monsters={monsters} />
    </>
  );
}
