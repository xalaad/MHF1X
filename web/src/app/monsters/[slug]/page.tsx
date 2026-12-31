import Link from "next/link";
import { notFound } from "next/navigation";
import { MonsterStage } from "@/components/monster-stage";
import { PageHead } from "@/components/page-head";
import { RankMark } from "@/components/rank-mark";
import type { Tab } from "@/components/tabs";
import { monsterBySlug, type MonsterDetails, monsterLines } from "@/lib/data/monsters";
import { capital, dropsLike, rankOf, term } from "@/lib/labels";
import { monsterPicture } from "@/lib/paths";
import { GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.monstersSlug;

interface Props {
  params: Promise<{ slug: string }>;
}

const FEW = 12;
const TIMES = ["1st", "2nd", "3rd", "4th"];

export const generateStaticParams = () => monsterLines().map(({ slug }) => ({ slug }));

export async function generateMetadata({ params }: Props) {
  const monster = monsterBySlug((await params).slug);
  if (!monster) notFound();
  const best = monster.zones[0]?.best.map(term).join(" and ");
  return pageMetadata({
    title: monster.large ? fillIn(texts.nameWeaknessHitzonesAndDrops, { name: monster.name }) : fillIn(texts.nameDropsAndQuests, { name: monster.name }),
    description: fillIn(texts.nameInGameMoreMore2, { name: monster.name, game: GAME, more: best ? fillIn(texts.weakToBest, { best }) : "", more2: monster.large ? texts.damageToEveryPartAilments : "" }) +
      fillIn(texts.allCarvesAndQuestRewards, { quests: countOf(texts.nQuests, monster.quests.length) }),
    path: `/monsters/${monster.slug}/`,
    image: monsterPicture(monster.slug, "share"),
  });
}

export default async function MonsterPage({ params }: Props) {
  const monster = monsterBySlug((await params).slug);
  if (!monster) notFound();
  const size = fillIn(texts.longMLongHighM, { long: monster.long.toFixed(1), high: monster.high.toFixed(1) });
  const more: Tab[] = [];
  if (monster.ailments.length) more.push({ id: "ailments", label: texts.ailments, content: <Ailments monster={monster} /> });
  more.push({ id: "quests", label: countOf(texts.nQuests, monster.quests.length), content: <Quests monster={monster} /> });
  return (
    <>
      <PageHead title={monster.name} trail={[{ name: texts.monsters, path: "/monsters/" }]} path={`/monsters/${monster.slug}/`} />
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
          if (!stats) return <li key={name}><strong>{capital(name)}</strong><p className="text-dust">{texts.hasNoEffect}</p></li>;
          // What the first four times take, up to the most it can become
          const takes = [0, 1, 2, 3].map((time) => Math.min(stats.most, stats.needs + time * stats.rise));
          return (
            <li key={name}>
              <p className="flex flex-wrap justify-between gap-x-3"><strong>{capital(name)}</strong><span className="text-dust">{countOf(texts.nSeconds, stats.seconds)}{stats.damage ? fillIn(texts.damageDamage, { damage: stats.damage }) : ""}</span></p>
              <ol className="numbers mt-1 grid grid-cols-4 gap-1 text-center leading-tight">
                {takes.map((n, i) => (
                  <li key={i}>
                    <span className="flex h-16 items-end bg-[#07120f]"><span className="w-full bg-pick" style={{ height: `${(100 * n) / stats.most}%` }} /></span>
                    <strong className="block text-xl">{n}</strong><span className="text-base text-dust">{fillIn(texts.timesTime, { times: TIMES[i] })}</span>
                  </li>
                ))}
              </ol>
              <p className="mt-1 text-base text-dust">{fillIn(texts.neverMoreThanMost, { most: stats.most })}</p>
            </li>
          );
        })}
      </ul>
      <p className="mt-4 border-t border-slate pt-3"><strong>{monster.capture ? texts.itCanBeCaptured : texts.itCantBeCaptured}</strong></p>
    </>
  );
}

function Quests({ monster }: { monster: MonsterDetails }) {
  return (
    <ul className="max-h-[70dvh] overflow-y-auto overscroll-contain">
      {monster.quests.map((quest) => (
        <li key={quest.id} className="border-b border-weave-light">
          <Link href={`/quests/${quest.slug}/`} prefetch={false} className="row min-h-14">
            <span className="leading-tight">
              <span className="block font-bold">{quest.name}</span>
              <span className="text-base text-dust"><RankMark rank={rankOf(quest)} stars={quest.stars} /> {[quest.place, dropsLike(quest)].filter(Boolean).join(", ")}</span>
            </span>
          </Link>
        </li>
      ))}
    </ul>
  );
}
