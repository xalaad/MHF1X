"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import type { QuestDetails } from "@/lib/data/quests";
import { rankOf } from "@/lib/labels";
import { monsterPicture } from "@/lib/paths";
import { HALLS, WORLDS } from "@/lib/servers";
import { asset } from "@/lib/site";
import { comeTo, type Flare, type Hunt, joinable, minutesLeft, useFlares, useFlareStats, whereIs } from "@/lib/sos";
import { countOf, fillIn, LOCALE, number } from "@/lib/text";
import type { QuestLine } from "@/lib/types";
import { useAnswer } from "@/lib/use-answer";
import { Icon } from "./icons";
import { Chosen, Sheet } from "./quest-sheet";
import { RankMark } from "./rank-mark";
import { Section } from "./section";
import { ListShimmer } from "./states";
import words from "#locale/sos.json" with { type: "json" };

const texts = words.board;
const WIDE = "(width >= 64rem)"; // room for the flare beside the list
const ago = new Intl.RelativeTimeFormat(LOCALE.code, { numeric: "always" });

function timeOf(since: number, now: number) {
  const minutes = Math.floor((now - since) / 60_000);
  return minutes < 1 ? texts.justNow : ago.format(-minutes, "minute");
}
/** Either a call for help or a quest that is simply there. */
type Spot = Flare | Hunt;
const isFlare = (spot: Spot): spot is Flare => "free" in spot;
function huntState(hunt: Hunt, now: number) {
  const left = minutesLeft(hunt, now), state = joinable(hunt, now);
  if (state === "full") return texts.full;
  if (state === "late") return texts.late;
  return left === null ? texts.waiting : countOf(texts.nMinutes, left);
}

function placeOf(flare: Spot) {
  const { world, hall } = whereIs(flare);
  return fillIn(texts.where, { world: WORLDS[world]?.name ?? "", letter: HALLS[hall] });
}

/** Every SOS flare that burns now, with its quest and the way to its hall. */
export function FlareBoard({ quests }: { quests: QuestLine[] }) {
  const { flares, hunts, live, refresh } = useFlares();
  const [chosen, setChosen] = useState<string | null>(null);
  const [wide, setWide] = useState<boolean | null>(null);
  const [now, setNow] = useState(0);
  const [last, setLast] = useState<Spot | null>(null); // it stays in view when it goes out
  const byId = new Map(quests.map((quest) => [quest.id, quest]));

  useEffect(() => {
    const room = matchMedia(WIDE), look = () => setWide(room.matches);
    look();
    setNow(Date.now());
    room.addEventListener("change", look);
    const clock = setInterval(() => setNow(Date.now()), 15_000);
    return () => { room.removeEventListener("change", look); clearInterval(clock); };
  }, []);

  // Beside the list the first flare is open. It stays when newer ones come above it
  // A quest with a flare is in the list above already
  const others = hunts?.filter((hunt) => !flares?.some((flare) => flare.server === hunt.server && flare.hall === hunt.hall && flare.quest === hunt.quest)) ?? [];
  const first = wide && !chosen ? flares?.[0] ?? others[0] : undefined;
  useEffect(() => {
    if (!first) return;
    setChosen(first.id);
    setLast(first);
  }, [first]);

  const burning = flares?.find(({ id }) => id === chosen) ?? hunts?.find(({ id }) => id === chosen);
  const shown = chosen ? burning ?? (last?.id === chosen ? last : undefined) : undefined;
  const open = (flare: Spot) => { setChosen(flare.id); setLast(flare); };
  const side = shown && <FlareSide key={shown.id} flare={shown} quest={shown.quest === null ? undefined : byId.get(shown.quest)} names={hunts?.find(({ id }) => id === shown.id)?.names} out={!burning} now={now} />;

  return (
    <>
      <div className="flex flex-wrap items-center justify-between gap-x-5">
        <p className="numbers" role="status">{flares ? countOf(texts.nFlares, flares.length) : texts.connecting}</p>
        <p className={`flex items-center gap-2 text-base ${live ? "text-jade" : "text-dust"}`}><span aria-hidden="true" className={`size-2.5 rounded-full ${live ? "bg-jade motion-safe:animate-pulse" : "bg-slate"}`} />{live ? texts.live : flares ? texts.lost : texts.connecting}
          <button type="button" className="link ml-3 min-h-11" onClick={refresh}>{texts.refresh}</button></p>
      </div>
      <div className="mt-2 grid gap-3 lg:grid-cols-[minmax(0,1fr)_27rem] xl:grid-cols-[minmax(0,1fr)_30rem]">
        <div className="min-h-[22rem] min-w-0">
          {!flares && <div className="panel"><ListShimmer lines={6} /></div>}
          {flares?.length === 0 && (
            <div className={`panel flex flex-col items-center justify-center gap-2 p-6 text-center ${others.length ? "" : "min-h-[22rem]"}`}>
              <Burning className="size-14 text-slate" />
              <h2 className="carved text-2xl">{texts.none}</h2>
              <p className="max-w-[45ch] text-dust">{texts.noneAbout}</p>
            </div>
          )}
          <ul className="grid gap-2" aria-label={texts.flares}>
            {flares?.map((flare) => <Card key={flare.id} flare={flare} quest={flare.quest === null ? undefined : byId.get(flare.quest)} now={now} open={flare.id === shown?.id} onOpen={() => open(flare)} />)}
          </ul>
          {others.length > 0 && (
            <>
              <h2 className="carved mt-5 text-2xl">{texts.hunts}</h2>
              <p className="mb-2 text-base text-dust">{texts.huntsAbout}</p>
              <ul className="grid gap-2" aria-label={texts.hunts}>
                {others.map((hunt) => <Card key={hunt.id} flare={hunt} quest={byId.get(hunt.quest)} now={now} open={hunt.id === shown?.id} onOpen={() => open(hunt)} />)}
              </ul>
            </>
          )}
        </div>
        {wide !== false && side && <aside aria-label={texts.chosen} className="panel overflow-y-auto overscroll-contain max-lg:hidden lg:sticky lg:top-18 lg:max-h-[calc(100dvh-6rem)]">{side}</aside>}
      </div>
      {wide === false && <Sheet open={Boolean(shown)} label={texts.chosen} title={texts.flares} onClose={() => setChosen(null)}>{side}</Sheet>}
      <Stats quests={byId} />
    </>
  );
}

/** A flare in the sky. */
const Burning = ({ className }: { className: string }) => (
  <svg viewBox="0 0 24 24" className={className} fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" aria-hidden="true">
    <circle cx="12" cy="8" r="2.4" fill="currentColor" /><path d="M12 2v1M6.6 4.4l.8.7M17.4 4.4l-.8.7M5 9.6l1-.2M19 9.6l-1-.2M12 13c1 3-1.5 4.5-.5 9" />
  </svg>
);

interface CardProps { flare: Spot; quest?: QuestLine; now: number; open: boolean; onOpen: () => void }

function Card({ flare, quest, now, open, onOpen }: CardProps) {
  const face = quest && ([...(quest.named ? [quest.named] : []), ...quest.prey, ...quest.met][0]);
  return (
    <li>
      <button type="button" onClick={onOpen} aria-current={open} className="quest-card group flex w-full cursor-pointer items-center gap-3 px-3 py-2 text-left leading-tight">
        <span className="flex w-18 shrink-0 justify-center" aria-hidden="true">
          {face ? <img src={asset(monsterPicture(face, "small"))} alt="" width={320} height={207} className="h-auto w-full drop-shadow-[0_4px_4px_#0009] transition-transform duration-200 group-hover:scale-112" /> : <Burning className="size-10 text-ember" />}
        </span>
        <span className="min-w-0 flex-1">
          <strong className="block">{quest?.name ?? texts.anyQuest}</strong>
          <span className="mt-0.5 flex flex-wrap items-center gap-x-2 gap-y-1">
            {quest ? <RankMark rank={rankOf(quest)} stars={quest.stars} /> : isFlare(flare) && flare.rank && <RankMark rank={flare.rank} />}
            <span className="text-base">{isFlare(flare) ? fillIn(texts.by, { name: flare.name, time: timeOf(flare.since, now) }) : <span className={joinable(flare, now) === "open" ? "text-jade" : "text-ember"}>{huntState(flare, now)}</span>}</span>
          </span>
          <span className="mt-0.5 block truncate text-base text-[#e4cdb0]">{placeOf(flare)}, {flare.server}</span>
          {!isFlare(flare) && Boolean(flare.names?.length) && <span className="block truncate text-base">{flare.names?.join(", ")}</span>}
        </span>
        <span className="shrink-0 text-right">
          <span className="flex justify-end gap-1" aria-hidden="true">{Array.from({ length: isFlare(flare) ? 3 : flare.size }, (_, n) => <span key={n} className={`h-4 w-2.5 ${(isFlare(flare) ? n >= flare.free : n < flare.hunters) ? "bg-ember" : "border border-note"}`} />)}</span>
          <span className="numbers mt-1 block text-base text-note">{isFlare(flare) ? countOf(texts.nPlaces, flare.free) : fillIn(texts.hunters, { hunters: flare.hunters, size: flare.size })}</span>
          {isFlare(flare) && flare.coming > 0 && <span className="numbers block text-base text-jade">{countOf(texts.nComing, flare.coming)}</span>}
          {flare.stage === "quest" && <span className="block text-base text-ember">{texts.inQuest}</span>}
        </span>
      </button>
    </li>
  );
}

/** How to get there first, then all about the quest. */
function FlareSide({ flare, quest, names = [], out, now }: { flare: Spot; quest?: QuestLine; names?: string[]; out: boolean; now: number }) {
  const [slug, setSlug] = useState(quest?.slug ?? null);
  const [answer, setAnswer] = useState<Awaited<ReturnType<typeof comeTo>> | "asking" | null>(null);
  const [copied, setCopied] = useState(false);
  const closed = !isFlare(flare) && joinable(flare, now) !== "open";
  const details = useAnswer<QuestDetails>(slug && `/api/quests/${slug}/`);
  useEffect(() => {
    if (!copied) return;
    const timer = setTimeout(() => setCopied(false), 2500);
    return () => clearTimeout(timer);
  }, [copied]);

  return (
    <>
      {out ? <p className="px-4 py-3 text-ember" role="status">{isFlare(flare) ? texts.gone : texts.over}</p> : (
        <section className="border-b border-slate px-4 py-3">
          <h2 className="carved text-2xl leading-tight">{isFlare(flare) ? fillIn(texts.join, { name: flare.name }) : texts.joinHunt}</h2>
          <p className={closed ? "text-ember" : "text-jade"}>{closed ? huntState(flare, now) : flare.stage === "quest" ? texts.inQuestAbout : texts.waiting}</p>
          {names.length > 0 && <p><span className="text-dust">{texts.party}</span> {names.map((name, n) => (n ? name : fillIn(texts.host, { name }))).join(", ")}</p>}
          <ol className="mt-2 list-decimal space-y-3 pl-6 marker:text-note">
            <li>
              {texts.stepServer}
              <span className="mt-1 flex items-stretch">
                <code className="min-w-0 flex-1 truncate border border-slate bg-hide px-3 py-2">{flare.server}</code>
                <button type="button" className="choice" onClick={() => navigator.clipboard.writeText(flare.server).then(() => setCopied(true), () => {})}><span aria-live="polite">{copied ? texts.copied : texts.copy}</span></button>
              </span>
              <span className="text-base text-dust">{texts.stepEasy} <Link href="/mhx/" className="link">{texts.getMhx}</Link></span>
            </li>
            <li>
              {texts.stepHall} <strong className="text-note">{placeOf(flare)}</strong>
              {whereIs(flare).world > 0 && <span className="block text-base text-dust">{texts.needsMod} <Link href="/patcher/" className="link">{texts.getMod}</Link></span>}
            </li>
          </ol>
          {isFlare(flare) && <div className="mt-3 flex flex-wrap items-center gap-3" aria-live="polite">
            {answer === "told" ? <p className="flex min-h-11 items-center gap-2 text-jade"><Icon name="check" />{texts.told}</p>
              : <button type="button" className="button" disabled={answer === "asking"} onClick={() => { setAnswer("asking"); comeTo(flare.id).then(setAnswer); }}>{texts.coming}</button>}
            {(answer === "tooLate" || answer === "notTold") && <p className="text-ember">{texts[answer]}</p>}
          </div>}
        </section>
      )}
      {slug ? <Chosen answer={details} slug={slug} onOpen={setSlug} /> : <p className="p-4 text-dust">{texts.anyQuestAbout}</p>}
    </>
  );
}

function Stats({ quests }: { quests: Map<number, QuestLine> }) {
  const stats = useFlareStats();
  if (!stats?.calls) return null;
  const wanted = stats.quests.flatMap(({ quest, calls }) => { const line = quests.get(quest); return line ? [{ line, calls }] : []; }).slice(0, 5);
  return (
    <Section title={words.stats.title}>
      <div className="grid gap-3 sm:grid-cols-2">
        <dl className="panel grid min-w-0 grid-cols-2 content-start gap-3 p-4">
          {([[words.stats.flares, stats.calls], [words.stats.answers, stats.answers]] as const).map(([name, n]) => <div key={name}><dt className="text-dust">{name}</dt><dd className="numbers text-3xl text-note">{number(n)}</dd></div>)}
        </dl>
        {wanted.length > 0 && (
          <div className="panel min-w-0">
            <h3 className="bar-title">{words.stats.wanted}</h3>
            <ol>{wanted.map(({ line, calls }) => <li key={line.id}><Link href={`/quests/${line.slug}/`} prefetch={false} className="row"><span className="min-w-0 flex-1 truncate">{line.name}</span><RankMark rank={rankOf(line)} stars={line.stars} /><span className="numbers text-note">{countOf(words.stats.nFlares, calls)}</span></Link></li>)}</ol>
          </div>
        )}
      </div>
      <p className="mt-2 max-w-[70ch] text-base text-dust">{words.stats.about}</p>
    </Section>
  );
}
