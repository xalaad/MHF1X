import Link from "next/link";
import { notFound } from "next/navigation";
import { MonsterStage } from "@/components/monster-stage";
import { PageHead } from "@/components/page-head";
import { RankMark } from "@/components/rank-mark";
import type { Tab } from "@/components/tabs";
import { monsterBySlug, type MonsterDetails, monsterLines } from "@/lib/data/monsters";
import { capital, dropsLike, plural, rankOf } from "@/lib/labels";
import { monsterPicture } from "@/lib/paths";
import { GAME, pageMetadata } from "@/lib/site";

interface Props {
  params: Promise<{ slug: string }>;
}

const FEW = 12;
const TIMES = ["1st", "2nd", "3rd", "4th"];

export const generateStaticParams = () => monsterLines().map(({ slug }) => ({ slug }));

export async function generateMetadata({ params }: Props) {
  const monster = monsterBySlug((await params).slug);
  if (!monster) notFound();
  const best = monster.zones[0]?.best.join(" and ");
  return pageMetadata({
    title: monster.large ? `${monster.name} weakness, hitzones and drops` : `${monster.name} drops and quests`,
    description: `${monster.name} in ${GAME}: ${best ? `weak to ${best}, ` : ""}${monster.large ? "damage to every part, ailments, " : ""}` +
      `all carves and quest rewards with their chances, and the ${plural(monster.quests.length, "quest")} where you meet it.`,
    path: `/monsters/${monster.slug}/`,
    image: monsterPicture(monster.slug, "share"),
  });
}

export default async function MonsterPage({ params }: Props) {
  const monster = monsterBySlug((await params).slug);
  if (!monster) notFound();
  const size = `${monster.long.toFixed(1)} m long, ${monster.high.toFixed(1)} m high`;
  const more: Tab[] = [];
  if (monster.ailments.length) more.push({ id: "ailments", label: "Ailments", content: <Ailments monster={monster} /> });
  more.push({ id: "quests", label: plural(monster.quests.length, "quest"), content: <Quests monster={monster} /> });
  return (
    <>
      <PageHead title={monster.name} trail={[{ name: "Monsters", path: "/monsters/" }]} path={`/monsters/${monster.slug}/`} />
      <MonsterStage key={monster.slug} slug={monster.slug} name={monster.name} size={size} zones={monster.zones} loot={monster.loot} more={more} />
    </>
  );
}

function Ailments({ monster }: { monster: MonsterDetails }) {
  return (
    <>
      <ul className="grid gap-4">
        {["poison", "paralysis", "sleep"].map((name) => {
          const stats = monster.ailments.find((a) => a.name === name);
          if (!stats) return <li key={name}><strong>{capital(name)}</strong><p className="text-dust">Has no effect</p></li>;
          // What the first four times take, up to the most it can become
          const takes = [0, 1, 2, 3].map((time) => Math.min(stats.most, stats.needs + time * stats.rise));
          return (
            <li key={name}>
              <p className="flex flex-wrap justify-between gap-x-3"><strong>{capital(name)}</strong><span className="text-dust">{plural(stats.seconds, "second")}{stats.damage ? `, ${stats.damage} damage` : ""}</span></p>
              <ol className="numbers mt-1 grid grid-cols-4 gap-1 text-center leading-tight">
                {takes.map((n, i) => (
                  <li key={i}>
                    <span className="flex h-16 items-end bg-[#07120f]"><span className="w-full bg-pick" style={{ height: `${(100 * n) / stats.most}%` }} /></span>
                    <strong className="block text-xl">{n}</strong><span className="text-base text-dust">{TIMES[i]} time</span>
                  </li>
                ))}
              </ol>
              <p className="mt-1 text-base text-dust">Never more than {stats.most}</p>
            </li>
          );
        })}
      </ul>
      <p className="mt-4 border-t border-slate pt-3"><strong>{monster.capture ? "It can be captured." : "It can't be captured."}</strong></p>
    </>
  );
}

function Quests({ monster }: { monster: MonsterDetails }) {
  return (
    <ul className="max-h-[70dvh] overflow-y-auto overscroll-contain">
      {monster.quests.map((quest) => (
        <li key={quest.id} className="border-b border-weave-light">
          <Link href={`/quests/${quest.slug}/`} prefetch={false} className="row min-h-14">
            <span className="numbers w-9 shrink-0 text-center font-bold text-note">{quest.stars}★</span>
            <span className="leading-tight">
              <span className="block font-bold">{quest.name}</span>
              <span className="text-base text-dust"><RankMark rank={rankOf(quest)} /> {[quest.place, dropsLike(quest)].filter(Boolean).join(", ")}</span>
            </span>
          </Link>
        </li>
      ))}
    </ul>
  );
}
