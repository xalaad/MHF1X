"use client";

import Link from "next/link";
import { type KeyboardEvent, type MouseEvent, useDeferredValue, useEffect, useMemo, useRef, useState } from "react";
import type { QuestDetails } from "@/lib/data/quests";
import { useHunter } from "@/lib/hunter";
import { dropsLike, money, plural, RANK_ORDER, RANK_TEXT, rankOf, RANKS } from "@/lib/labels";
import { monsterPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import type { QuestLine } from "@/lib/types";
import { useAnswer } from "@/lib/use-answer";
import { Find } from "./find";
import { Icon } from "./icons";
import { Pick } from "./pick";
import { QuestSide } from "./quest-view";
import { Failed, ListShimmer } from "./states";

/** All empty: every quest there is. */
const NONE = { rank: "", stars: "", monster: "", place: "", text: "" };
type Filters = typeof NONE;
const STARS = [1, 2, 3, 4, 5, 6, 7, 8];
const FACES = 2; // pictures on one card
const WIDE = "(width >= 64rem)"; // room for the quest beside the list

/** The quest counter: every quest in one list, narrowed by rank, stars, monster and place, and the chosen one at the side. The address keeps it all. */
export function QuestBoard({ quests }: { quests: QuestLine[] }) {
  const [filters, setFilters] = useState(NONE);
  const [chosen, setChosen] = useState<string | null>(null);
  const [wide, setWide] = useState<boolean | null>(null);
  const pushed = useRef(false); // the sheet of a phone has its own step in the history, so Back closes it
  const list = useRef<HTMLDivElement>(null);
  const { rank, stars, monster, place } = filters;
  const words = useDeferredValue(filters.text);
  const done = new Set(useHunter()?.done);

  useEffect(() => {
    const read = () => {
      const kept = new URLSearchParams(location.search);
      setFilters(Object.fromEntries(Object.keys(NONE).map((key) => [key, kept.get(key) ?? ""])) as Filters);
      setChosen(kept.get("quest"));
      if (!kept.has("quest")) pushed.current = false;
    };
    const room = matchMedia(WIDE);
    const look = () => setWide(room.matches);
    read();
    look();
    addEventListener("popstate", read);
    room.addEventListener("change", look);
    return () => {
      removeEventListener("popstate", read);
      room.removeEventListener("change", look);
    };
  }, []);

  const addressOf = (next: Filters, quest: string | null) => {
    const kept = new URLSearchParams(Object.entries(next).filter(([, value]) => value));
    if (quest) kept.set("quest", quest);
    return `${location.pathname}${kept.size ? `?${kept}` : ""}`;
  };
  function change(some: Partial<Filters>) {
    const next = { ...filters, ...some };
    setFilters(next);
    setChosen(null); // the first of the new list takes its place
    history.replaceState(null, "", addressOf(next, null));
    list.current?.scrollTo(0, 0);
  }
  function open(slug: string) {
    setChosen(slug);
    if (wide || chosen) history.replaceState(null, "", addressOf(filters, slug));
    else {
      history.pushState(null, "", addressOf(filters, slug));
      pushed.current = true;
    }
  }
  function close() {
    if (!chosen) return;
    if (pushed.current) return history.back();
    setChosen(null);
    history.replaceState(null, "", addressOf(filters, null));
  }

  const { monsters, places } = useMemo(() => ({
    monsters: [...new Map(quests.flatMap((q) => q.prey.map((slug, i) => [slug, q.monsters[i]]))).entries()].sort((a, b) => a[1].localeCompare(b[1])),
    places: [...new Set(quests.map((q) => q.place))].sort(),
  }), [quests]);
  const { shelves, byRank, byStars, count } = useMemo(() => {
    const parts = words.toLowerCase().split(/\s+/).filter(Boolean);
    const found = quests.filter((q) => (!monster || q.prey.includes(monster)) && (!place || q.place === place) &&
      parts.every((word) => `${q.name} ${q.goal} ${q.place} ${q.monsters.join(" ")}`.toLowerCase().includes(word)));
    const ofRank = (q: QuestLine) => !rank || rankOf(q) === rank;
    const ofStars = (q: QuestLine) => !stars || q.stars === Number(stars);
    const both = found.filter((q) => ofRank(q) && ofStars(q));
    return {
      // The numbers on the buttons: what each would show with the other filters as they are
      byRank: Map.groupBy(found.filter(ofStars), rankOf), byStars: Map.groupBy(found.filter(ofRank), (q) => q.stars), count: both.length,
      shelves: RANK_ORDER.flatMap((name) => [...Map.groupBy(both.filter((q) => rankOf(q) === name), (q) => q.stars)].map(([level, all]) => ({ rank: name, level, all }))),
    };
  }, [quests, rank, stars, monster, place, words]);
  const filtered = Object.values(filters).some(Boolean);
  const folded = wide === false && !filtered; // everything at once is too long for a phone
  const twins = useMemo(() => new Map(quests.map((q) => [q.id, q])), [quests]);
  const total = (groups: Map<unknown, QuestLine[]>) => [...groups.values()].reduce((sum, some) => sum + some.length, 0);

  const shown = chosen ?? (wide ? shelves[0]?.all[0].slug ?? null : null);
  const answer = useAnswer<QuestDetails>(shown && `/api/quests/${shown}/`);

  // From a link to one quest: bring its card into view
  useEffect(() => {
    const box = list.current;
    const card = wide && new URLSearchParams(location.search).has("quest") && box?.querySelector("[aria-current=true]");
    if (box && card) box.scrollTop += card.getBoundingClientRect().top - box.getBoundingClientRect().top - box.clientHeight / 2; // only the list, not the page
  }, [wide]);

  function move(event: KeyboardEvent) {
    const step = { ArrowDown: 1, ArrowUp: -1 }[event.key];
    const cards = [...list.current!.querySelectorAll<HTMLAnchorElement>("a.quest-card")];
    const next = step && cards[cards.indexOf(document.activeElement as HTMLAnchorElement) + step];
    if (!next) return;
    event.preventDefault();
    next.focus();
    if (wide) open(next.pathname.split("/").at(-2)!);
  }

  return (
    <>
      <div className="grid grid-cols-2 gap-2 sm:grid-cols-[1.4fr_1fr_1fr_auto]">
        <Find label="Find a quest" value={filters.text} onChange={(text) => change({ text })} placeholder="Quest, monster or place" className="max-sm:col-span-2" />
        <Pick label="Monster" tiles value={monster} onChange={(slug) => change({ monster: slug })} options={[{ value: "", label: "Any monster" },
          ...monsters.map(([slug, name]) => ({ value: slug, label: name, mark: <img src={asset(monsterPicture(slug, "small"))} alt="" width={320} height={207} loading="lazy" className="h-8 w-auto" /> }))]} />
        <Pick label="Place" value={place} onChange={(name) => change({ place: name })} options={[{ value: "", label: "Any place" }, ...places.map((name) => ({ value: name, label: name }))]} />
        <button type="button" className={`choice max-sm:col-span-2 ${filtered ? "" : "max-sm:hidden"}`} disabled={!filtered} onClick={() => change(NONE)}>Show all {quests.length}</button>
      </div>
      <div className="mt-2 grid gap-2 xl:grid-cols-[1.35fr_1fr]">
        <div className="grid grid-cols-4 gap-1 sm:grid-cols-8" role="group" aria-label="Rank">
          <button type="button" className="rank-head rank-all" aria-pressed={!rank} onClick={() => change({ rank: "" })}>All ranks <span className="numbers font-normal">{total(byRank)}</span></button>
          {RANK_ORDER.map((name) => (
            <button key={name} type="button" disabled={!byRank.has(name) && rank !== name} aria-pressed={name === rank} title={RANK_TEXT[name]} onClick={() => change({ rank: name === rank ? "" : name })} className={`rank-head rank-${name}`}>
              {RANKS[name]} <span className="numbers font-normal">{byRank.get(name)?.length ?? 0}</span>
            </button>
          ))}
        </div>
        <div className="grid grid-cols-5 gap-1 sm:grid-cols-9" role="group" aria-label="Stars">
          <button type="button" className="rank-head rank-stars max-sm:row-span-2" aria-pressed={!stars} onClick={() => change({ stars: "" })}>All stars</button>
          {STARS.map((n) => (
            <button key={n} type="button" disabled={!byStars.has(n) && stars !== String(n)} aria-pressed={stars === String(n)} aria-label={`${plural(n, "star")}, ${plural(byStars.get(n)?.length ?? 0, "quest")}`}
              onClick={() => change({ stars: stars === String(n) ? "" : String(n) })} className="rank-head rank-stars numbers"><span className="text-lg">{n}★</span> <span className="font-normal opacity-80">{byStars.get(n)?.length ?? 0}</span></button>
          ))}
        </div>
      </div>
      <p className="sr-only" role="status">{plural(count, "quest")}</p>

      <div className="mt-2 grid gap-3 lg:h-[calc(100dvh-17.9rem)] lg:min-h-[26rem] lg:grid-cols-[minmax(0,1fr)_27rem] xl:h-[calc(100dvh-14.6rem)] xl:grid-cols-[minmax(0,1fr)_30rem]">
        <div ref={list} className="min-w-0 lg:overflow-y-auto lg:overscroll-contain lg:pr-2" onKeyDown={move}>
          {shelves.map(({ rank: name, level, all }) => (
            <details key={`${name} ${level} ${folded}`} open={!folded}>
              <summary className={`shelf rank-${name}`}><h2 className="contents">{RANKS[name]}<span aria-label={plural(level, "star")}>{"★".repeat(level)}</span><span className="numbers ml-auto text-base font-normal text-dust">{plural(all.length, "quest")}</span></h2></summary>
              <ul className="grid gap-1.5 pt-1.5 pb-3 sm:grid-cols-2">
                {all.map((quest) => <Card key={quest.id} quest={quest} twin={quest.twin ? twins.get(quest.twin) : undefined} done={done.has(quest.id)} open={quest.slug === shown} onOpen={open} />)}
              </ul>
            </details>
          ))}
          {!count && <p className="py-8">No quest has all of that. <button type="button" className="link min-h-11" onClick={() => change(NONE)}>Show all quests</button></p>}
        </div>
        {wide !== false && (
          <aside key={answer.data?.slug} aria-label="The chosen quest" className="panel overflow-y-auto overscroll-contain max-lg:hidden">
            <Chosen answer={answer} slug={shown} onOpen={open} />
          </aside>
        )}
      </div>
      {wide === false && <Sheet open={Boolean(chosen)} onClose={close}><Chosen answer={answer} slug={shown} onOpen={open} /></Sheet>}
    </>
  );
}

function Chosen({ answer: { data, failed, slow, again }, slug, onOpen }: { answer: ReturnType<typeof useAnswer<QuestDetails>>; slug: string | null; onOpen: (slug: string) => void }) {
  if (failed) return <Failed again={again} />;
  // The last one stays until the next has come, unless that takes long
  if (data && (data.slug === slug || !slow)) return <QuestSide key={data.slug} quest={data} onOpen={onOpen} />;
  return slow ? <ListShimmer lines={9} /> : null;
}

function Sheet({ open, onClose, children }: { open: boolean; onClose: () => void; children: React.ReactNode }) {
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    if (open && !dialog.current?.open) dialog.current?.showModal();
    if (!open) dialog.current?.close();
  }, [open]);
  return (
    <dialog ref={dialog} className="sheet from-side panel" aria-label="The chosen quest" onClose={onClose} onClick={(event) => event.target === event.currentTarget && onClose()}>
      <div className="sticky top-0 z-10 flex items-center justify-between bg-weave pl-3">
        <strong className="text-note">Quest</strong>
        <button type="button" className="tool" aria-label="Close" onClick={onClose}><Icon name="close" /></button>
      </div>
      {children}
    </dialog>
  );
}

interface CardProps {
  quest: QuestLine;
  twin?: QuestLine;
  done: boolean;
  open: boolean;
  onOpen: (slug: string) => void;
}

function Card({ quest, twin, done, open, onOpen }: CardProps) {
  const about = [...(quest.named ? [quest.named] : []), ...quest.prey];
  const faces = about.length ? about.slice(0, FACES) : quest.met.slice(0, 1);
  function choose(event: MouseEvent) {
    if (event.button || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    onOpen(quest.slug);
  }
  return (
    <li className="[contain-intrinsic-size:auto_5.5rem] [content-visibility:auto]">
      <Link href={`/quests/${quest.slug}/`} prefetch={false} onClick={choose} aria-current={open} className="quest-card group flex h-full items-center gap-2.5 px-2.5 py-1.5 leading-tight">
        <span className="flex w-18 shrink-0 flex-col items-center" aria-hidden="true">
          {faces.map((slug) => (
            <img key={slug} src={asset(monsterPicture(slug, "small"))} alt="" width={320} height={207} loading="lazy"
              className={`h-auto drop-shadow-[0_4px_4px_#0009] transition-transform duration-200 group-hover:scale-112 ${faces.length > 1 ? "-my-1 w-13" : "w-full"} ${about.length ? "" : "opacity-70"}`} />
          ))}
          {!faces.length && <Icon name="plan" className="size-9 text-ember/70" />}
        </span>
        <span className="min-w-0 flex-1">
          <strong className="flex justify-between gap-2">{quest.name}{done && <span role="img" aria-label="Done" title="Done" className="text-jade"><Icon name="check" className="size-5" /></span>}</strong>
          <span className="line-clamp-2 text-base">{quest.goal}</span>
          <span className="flex flex-wrap justify-between gap-x-3 text-base text-[#e4cdb0]"><span>{[quest.place, dropsLike(quest)].filter(Boolean).join(", ")}</span><span className="numbers">{money(quest.reward)}</span></span>
          {twin && <span className="block text-base text-note">Also {RANKS[rankOf(twin)]} {twin.stars}★</span>}
        </span>
      </Link>
    </li>
  );
}
