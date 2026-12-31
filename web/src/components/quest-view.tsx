"use client";

import Link from "next/link";
import type { QuestDetails } from "@/lib/data/quests";
import { areaName, capital, carveCount, dropsLike, money, rankOf, RANKS, SPOTS, term } from "@/lib/labels";
import type { Haul } from "@/lib/odds";
import { monsterPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import { Choices } from "./choices";
import { DropList } from "./drop-list";
import { ItemIcon } from "./item-icon";
import { ItemLink } from "./item-link";
import { RankMark } from "./rank-mark";
import { Roller } from "./roller";
import { type Tab, Tabs } from "./tabs";
import words from "#locale/quests.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.questView;

/** The card of a quest as it hangs on its own page. */
export function QuestCard({ quest }: { quest: QuestDetails }) {
  return (
    <section className="quest-card p-6 lg:sticky lg:top-18" aria-label={texts.questCard}>
      <QuestRank quest={quest} className="justify-center" />
      <div className="mt-3"><QuestFacts quest={quest} /></div>
      <Request quest={quest} />
    </section>
  );
}

/** The same at the side of the quest board: the monsters first, then all it gives. */
export function QuestSide({ quest, onOpen }: { quest: QuestDetails; onOpen: (slug: string) => void }) {
  const prey = quest.monsters.filter((m) => m.count !== null);
  const named = quest.monsters.filter((m) => m.count === null && quest.goal.includes(m.name)).sort((a, b) => b.name.length - a.name.length).slice(0, 1);
  const about = [...named, ...prey];
  const shown = about.length ? about : quest.monsters.slice(0, 3);
  return (
    <>
      <div className="quest-card px-4 py-3">
        <QuestRank quest={quest} />
        <h2 className="carved text-2xl leading-tight">{quest.name}</h2>
        {shown.length > 0 && (
          <ul className="flex justify-center gap-2 py-1">
            {shown.map((m) => (
              <li key={m.slug} className="min-w-0 max-w-44 flex-1">
                <Link href={`/monsters/${m.slug}/`} prefetch={false} className="group block text-center leading-tight">
                  <img src={asset(monsterPicture(m.slug, "small"))} alt="" width={320} height={207} className={`mx-auto h-20 w-full object-contain drop-shadow-[0_4px_4px_#0009] transition-transform duration-200 group-hover:scale-108 ${about.length ? "" : "opacity-70"}`} />
                  <span className="underline decoration-ember/60 underline-offset-4">{(m.count ?? 1) > 1 && `${m.count} × `}{m.name}</span>
                </Link>
              </li>
            ))}
          </ul>
        )}
        <QuestFacts quest={quest} onOpen={onOpen} />
      </div>
      <QuestTabs quest={quest} className="mt-2" />
      <div className="px-3 pb-2"><Request quest={quest} /></div>
      <Link href={`/quests/${quest.slug}/`} prefetch={false} className="button quiet mx-3 mb-3 flex">{texts.itsOwnPageWithThe}</Link>
    </>
  );
}

const QuestRank = ({ quest, className = "" }: { quest: QuestDetails; className?: string }) => (
  <p className={`flex flex-wrap items-center gap-2 font-bold text-note ${className}`}>
    <RankMark rank={rankOf(quest)} stars={quest.stars} />
    {dropsLike(quest) && <span className="text-base font-normal text-ember">{fillIn(texts.givesDropslike, { dropsLike: dropsLike(quest) })}</span>}
  </p>
);

function QuestFacts({ quest, onOpen }: { quest: QuestDetails; onOpen?: (slug: string) => void }) {
  const { twin } = quest;
  const long: [string, string][] = [[texts.goal, quest.goal], [texts.location, term(quest.place)], [texts.failsIf, quest.failure]];
  const short: [string, string][] = [[texts.reward, money(quest.reward)], [texts.time, fillIn(texts.minutesMin, { minutes: quest.minutes })], [texts.fee, money(quest.fee)], [texts.perFaint, quest.faint ? `−${money(quest.faint)}` : money(0)]];
  return (
    <dl className="grid grid-cols-[auto_1fr_auto_1fr] gap-x-3 gap-y-0.5 leading-snug">
      {long.map(([name, value]) => <div key={name} className="contents"><dt className="text-ember">{name}</dt><dd className="col-span-3">{value}</dd></div>)}
      {short.map(([name, value]) => <div key={name} className="contents"><dt className="text-ember">{name}</dt><dd className="numbers">{value}</dd></div>)}
      {twin && (
        <div className="contents">
          <dt className="text-ember">{texts.alsoIn}</dt>
          <dd className="col-span-3"><RankMark rank={rankOf(twin)} stars={twin.stars} />{" "}{richText(texts.asName, { link: (inner) => <Link href={`/quests/${twin.slug}/`} prefetch={false} className="link" onClick={(e) => {
            if (!onOpen || e.ctrlKey || e.metaKey || e.shiftKey) return;
            e.preventDefault();
            onOpen(twin.slug);
          }}>{inner}</Link>, name: twin.name })}</dd>
        </div>
      )}
    </dl>
  );
}

const Request = ({ quest }: { quest: QuestDetails }) => (
  <figure className="mt-3 border-t border-ember/40 pt-2">
    <blockquote>{quest.text}</blockquote>
    <figcaption className="mt-1 text-right text-ember">{quest.client}</figcaption>
  </figure>
);

/** All it gives, and a try at it. */
export function QuestTabs({ quest, className = "panel" }: { quest: QuestDetails; className?: string }) {
  const tabs: Tab[] = [{ id: "rewards", label: texts.rewards, content: <Rewards quest={quest} /> }];
  if (quest.carves.length) tabs.push({ id: "carves", label: texts.carves, content: <CarveList quest={quest} /> });
  if (quest.areas.length) tabs.push({ id: "gathering", label: texts.gathering, content: <Gathering quest={quest} /> });
  if (quest.supplies.length) tabs.push({ id: "supplies", label: texts.supplies, content: <Supplies quest={quest} /> });
  tabs.push({ id: "roll", label: texts.tryYourLuck, content: (
    <>
      <p className="mb-3 text-dust">{texts.chooseWhatYouDoIn}</p>
      <Roller hauls={haulsOf(quest)} once={texts.finishItOnce} many={texts.finishIt100Times} />
    </>
  ) });
  return <Tabs key={quest.slug} label={texts.whatThisQuestGives} tabs={tabs} className={className} />;
}

/** What the roller can roll: the rewards, broken parts and the carves of the large monsters. Counts and points are for the visitor to choose. */
function haulsOf(quest: QuestDetails): Haul[] {
  const alone = quest.monsters.filter((m) => m.large && m.count).length < 2;
  return [
    ...quest.rewards.map((r): Haul => ({
      id: `reward ${r.id}`, title: r.monster && !alone ? `${r.monster}: ${r.condition}` : capital(r.condition), how: r.condition === "Quest completed" ? "quest" : "one", times: 1,
      drops: r.drops, always: r.always, on: r.condition === "Quest completed" || r.condition.includes("broken"),
    })),
    ...quest.carves.filter((c) => c.large).flatMap((c) => {
      const times = quest.monsters.find((m) => m.slug === c.slug)?.count ?? 0;
      return c.parts.filter((part) => part.carves && times).map((part): Haul => ({
        id: `carve ${c.slug} ${part.part}`, title: fillIn(alone ? texts.carveThePart : texts.monsterCarveThePart, { monster: c.monster, part: part.part.toLowerCase() }), how: "carve", times: part.carves! * times,
        drops: part.drops, always: null, on: true,
      }));
    }),
  ];
}

function Rewards({ quest }: { quest: QuestDetails }) {
  const alone = new Set(quest.rewards.flatMap((r) => r.monster ?? [])).size < 2;
  const choices = quest.rewards.map((reward) => ({
    id: String(reward.id), label: reward.monster && !alone ? `${reward.monster} ${reward.condition}` : capital(reward.condition), content: (
      <>
        <p className="text-base text-dust">
          {reward.condition === "Quest completed" ? texts.threeOfTheseAndWith : texts.oneOfTheseBesidesThe}
        </p>
        <DropList drops={reward.drops} always={reward.always} perQuest={reward.condition === "Quest completed"} />
      </>
    ),
  }));
  if (quest.gift) choices.push({ id: "gift", label: texts.giftOfTheVillageChief, content: <><p className="text-base text-dust">{texts.onceWhenYouTalkTo}</p><DropList drops={[quest.gift]} /></> });
  return choices.length ? <Choices label={texts.whatTheRewardIsFor} choices={choices} /> : <p>{texts.itPaysOnlyMoney}</p>;
}

function CarveList({ quest }: { quest: QuestDetails }) {
  return (
    <Choices label={texts.monster} choices={quest.carves.map(({ slug, monster, parts }) => ({
      id: slug, label: <><img src={asset(monsterPicture(slug, "small"))} alt="" width={320} height={207} loading="lazy" className="h-7 w-auto" />{monster}</>, content: (
        <>
          <div className="grid gap-x-8 gap-y-4 sm:grid-cols-[repeat(auto-fit,minmax(17rem,1fr))]">
            {parts.map((part) => (
              <section key={part.part}>
                <h2 className="flex flex-wrap items-baseline justify-between gap-x-3"><strong className="text-note">{part.part}</strong><span className="text-base text-dust">{carveCount(part.carves)}</span></h2>
                <DropList drops={part.drops} />
              </section>
            ))}
          </div>
          <Link href={`/monsters/${slug}/`} className="link mt-2 inline-flex min-h-11 items-center">{fillIn(texts.monsterInEveryRank, { monster })}</Link>
        </>
      ),
    }))} />
  );
}

function Gathering({ quest }: { quest: QuestDetails }) {
  return (
    <Choices label={texts.area} choices={quest.areas.map(({ area, spots }) => ({
      id: String(area), label: areaName(area), content: (
        <div className="grid gap-x-8 gap-y-4 sm:grid-cols-[repeat(auto-fit,minmax(17rem,1fr))]">
          {spots.map(({ kind, uses, drops }, at) => (
            <section key={at}>
              <h2 className="flex flex-wrap items-baseline justify-between gap-x-3"><strong className="text-note">{SPOTS[kind]}</strong>
                <span className="text-base text-dust">{countOf(texts.nPlaces, uses.length)}, {uses.map((n) => (n === null ? texts.noLimit : countOf(texts.nTimes, n))).join(" and ")}</span></h2>
              <DropList drops={drops} />
            </section>
          ))}
        </div>
      ),
    }))} />
  );
}

function Supplies({ quest }: { quest: QuestDetails }) {
  return (
    <ul className="grid gap-x-8 sm:grid-cols-2">
      {quest.supplies.map(({ count, ...item }, i) => (
        <li key={i} className="flex min-h-11 items-center justify-between border-b border-weave-light">
          <span className="flex items-center gap-2.5"><ItemIcon item={item} /><ItemLink item={item} className="hover:text-note hover:underline" /></span>
          <span className="numbers font-bold">×{count}</span>
        </li>
      ))}
    </ul>
  );
}
