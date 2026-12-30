"use client";

import Link from "next/link";
import type { QuestDetails } from "@/lib/data/quests";
import { areaName, capital, carveCount, dropsLike, money, plural, rankOf, RANKS, SPOTS } from "@/lib/labels";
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

/** The card of a quest as it hangs on its own page. */
export function QuestCard({ quest }: { quest: QuestDetails }) {
  return (
    <section className="quest-card p-6 lg:sticky lg:top-18" aria-label="Quest card">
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
      <Link href={`/quests/${quest.slug}/`} prefetch={false} className="button quiet mx-3 mb-3 flex">Its own page, with the monsters in 3D</Link>
    </>
  );
}

const QuestRank = ({ quest, className = "" }: { quest: QuestDetails; className?: string }) => (
  <p className={`flex flex-wrap items-center gap-2 font-bold text-note ${className}`}>
    <RankMark rank={rankOf(quest)} stars={quest.stars} />
    {dropsLike(quest) && <span className="text-base font-normal text-ember">Gives {dropsLike(quest)}</span>}
  </p>
);

function QuestFacts({ quest, onOpen }: { quest: QuestDetails; onOpen?: (slug: string) => void }) {
  const { twin } = quest;
  const long: [string, string][] = [["Goal", quest.goal], ["Location", quest.place], ["Fails if", quest.failure]];
  const short: [string, string][] = [["Reward", money(quest.reward)], ["Time", `${quest.minutes} min`], ["Fee", money(quest.fee)], ["Per faint", quest.faint ? `−${money(quest.faint)}` : money(0)]];
  return (
    <dl className="grid grid-cols-[auto_1fr_auto_1fr] gap-x-3 gap-y-0.5 leading-snug">
      {long.map(([name, value]) => <div key={name} className="contents"><dt className="text-ember">{name}</dt><dd className="col-span-3">{value}</dd></div>)}
      {short.map(([name, value]) => <div key={name} className="contents"><dt className="text-ember">{name}</dt><dd className="numbers">{value}</dd></div>)}
      {twin && (
        <div className="contents">
          <dt className="text-ember">Also in</dt>
          <dd className="col-span-3"><RankMark rank={rankOf(twin)} stars={twin.stars} /> as <Link href={`/quests/${twin.slug}/`} prefetch={false} className="link" onClick={(e) => {
            if (!onOpen || e.ctrlKey || e.metaKey || e.shiftKey) return;
            e.preventDefault();
            onOpen(twin.slug);
          }}>{twin.name}</Link></dd>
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
  const tabs: Tab[] = [{ id: "rewards", label: "Rewards", content: <Rewards quest={quest} /> }];
  if (quest.carves.length) tabs.push({ id: "carves", label: "Carves", content: <CarveList quest={quest} /> });
  if (quest.areas.length) tabs.push({ id: "gathering", label: "Gathering", content: <Gathering quest={quest} /> });
  if (quest.supplies.length) tabs.push({ id: "supplies", label: "Supplies", content: <Supplies quest={quest} /> });
  tabs.push({ id: "roll", label: "Try your luck", content: (
    <>
      <p className="mb-3 text-dust">Choose what you do in the hunt, then finish it with the game's own chances.</p>
      <Roller hauls={haulsOf(quest)} once="Finish it once" many="Finish it 100 times" />
    </>
  ) });
  return <Tabs key={quest.slug} label="What this quest gives" tabs={tabs} className={className} />;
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
        id: `carve ${c.slug} ${part.part}`, title: `${alone ? "C" : `${c.monster}: c`}arve the ${part.part.toLowerCase()}`, how: "carve", times: part.carves! * times,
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
          {reward.condition === "Quest completed" ? "Three of these, and with luck up to six more. First the chance to get it in one quest, then for each reward." : "One of these, besides the quest reward."}
        </p>
        <DropList drops={reward.drops} always={reward.always} perQuest={reward.condition === "Quest completed"} />
      </>
    ),
  }));
  if (quest.gift) choices.push({ id: "gift", label: "Gift of the Village Chief", content: <><p className="text-base text-dust">Once, when you talk to them after the quest.</p><DropList drops={[quest.gift]} /></> });
  return choices.length ? <Choices label="What the reward is for" choices={choices} /> : <p>It pays only money.</p>;
}

function CarveList({ quest }: { quest: QuestDetails }) {
  return (
    <Choices label="Monster" choices={quest.carves.map(({ slug, monster, parts }) => ({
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
          <Link href={`/monsters/${slug}/`} className="link mt-2 inline-flex min-h-11 items-center">{monster} in every rank</Link>
        </>
      ),
    }))} />
  );
}

function Gathering({ quest }: { quest: QuestDetails }) {
  return (
    <Choices label="Area" choices={quest.areas.map(({ area, spots }) => ({
      id: String(area), label: areaName(area), content: (
        <div className="grid gap-x-8 gap-y-4 sm:grid-cols-[repeat(auto-fit,minmax(17rem,1fr))]">
          {spots.map(({ kind, uses, drops }, at) => (
            <section key={at}>
              <h2 className="flex flex-wrap items-baseline justify-between gap-x-3"><strong className="text-note">{SPOTS[kind]}</strong>
                <span className="text-base text-dust">{plural(uses.length, "place")}, {uses.map((n) => (n === null ? "no limit" : plural(n, "time"))).join(" and ")}</span></h2>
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
