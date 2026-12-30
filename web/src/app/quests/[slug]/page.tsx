import Link from "next/link";
import { notFound } from "next/navigation";
import { Icon } from "@/components/icons";
import { PageHead } from "@/components/page-head";
import { PreyStage } from "@/components/prey-stage";
import { QuestCard, QuestTabs } from "@/components/quest-view";
import { questBySlug, type QuestDetails, questLines } from "@/lib/data/quests";
import { money, rankOf, RANKS } from "@/lib/labels";
import { monsterPicture } from "@/lib/paths";
import { GAME, pageMetadata } from "@/lib/site";

interface Props {
  params: Promise<{ slug: string }>;
}

export const generateStaticParams = () => questLines().map(({ slug }) => ({ slug }));

const preyOf = (quest: QuestDetails) => quest.monsters.filter((m) => m.count !== null);

export async function generateMetadata({ params }: Props) {
  const quest = questBySlug((await params).slug);
  if (!quest) notFound();
  const prey = preyOf(quest);
  return pageMetadata({
    title: `${quest.name}, ${RANKS[rankOf(quest)]} ${quest.stars}★ quest`,
    description: `${quest.name}: ${quest.place}${prey.length ? ` with ${prey.map((m) => m.name).join(" and ")}` : ""}, ${money(quest.reward)}. Goal: ${quest.goal.replace(/[.?!]$/, "")}. ` +
      "All rewards, carves and gathering points with their chances.",
    path: `/quests/${quest.slug}/`,
    image: prey.length ? monsterPicture(prey[0].slug, "share") : undefined,
  });
}

export default async function QuestPage({ params }: Props) {
  const quest = questBySlug((await params).slug);
  if (!quest) notFound();
  const prey = preyOf(quest);
  const big = prey.filter((m) => m.large);
  return (
    <>
      <PageHead title={quest.name} trail={[{ name: "Quest board", path: "/quests/" }]} path={`/quests/${quest.slug}/`} />
      <div className="grid grid-cols-1 gap-5 lg:grid-cols-[20rem_1fr] lg:items-start">
        <QuestCard quest={quest} />
        <div className="grid min-w-0 grid-cols-1 gap-4">
          {(big.length ? big : prey).length > 0 && <PreyStage key={quest.slug} prey={big.length ? big : prey} />}
          <QuestTabs quest={quest} />
        </div>
      </div>
      <nav aria-label="Other quests" className="mt-5 flex flex-wrap justify-between gap-3">
        {quest.before && <Link className="button quiet" href={`/quests/${quest.before.slug}/`} rel="prev"><Icon name="back" className="size-4" />{quest.before.name}</Link>}
        {quest.after && <Link className="button quiet ml-auto" href={`/quests/${quest.after.slug}/`} rel="next">{quest.after.name}<Icon name="next" className="size-4" /></Link>}
      </nav>
    </>
  );
}
