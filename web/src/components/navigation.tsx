"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { type FocusEvent, type KeyboardEvent, type MouseEvent, useEffect, useId, useRef, useState } from "react";
import { useHunter } from "@/lib/hunter";
import type { Menu, Way } from "@/lib/data/menu";
import { RANKS } from "@/lib/labels";
import { type Group, HUNTER, MENU, type Page } from "@/lib/pages";
import { usePlan } from "@/lib/plan";
import { asset } from "@/lib/site";
import { Icon } from "./icons";
import { ItemIcon } from "./item-icon";
import words from "#locale/site.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.navigation;

const CLOSE_AFTER = 160; // ms, so that a pointer may cut a corner
const TURN_AFTER = 90; // ms, so that a pointer may pass over a tab

const pagesOf = (entry: Page | Group) => ("pages" in entry ? entry.pages : [entry]);
const isHere = (entry: Page | Group, path: string) => pagesOf(entry).some((page) => path.startsWith(page.href));

/** The places in one line. Pointing at one opens what is behind it over the whole width. */
export function Navigation({ menu }: { menu: Menu }) {
  const path = usePathname();
  const [open, setOpen] = useState<string | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const nav = useRef<HTMLElement>(null);
  const later = (to: string | null) => { clearTimeout(timer.current); timer.current = setTimeout(() => setOpen(to), CLOSE_AFTER); };
  useEffect(() => { clearTimeout(timer.current); setOpen(null); }, [path]);
  useEffect(() => () => clearTimeout(timer.current), []);
  const leave = (event: FocusEvent) => { if (!event.currentTarget.contains(event.relatedTarget)) setOpen(null); };
  const shown = MENU.find(({ name }) => name === open);
  return (
    <nav ref={nav} aria-label={texts.main} className="hidden self-stretch lg:block" onBlur={leave} onPointerLeave={(event) => event.pointerType === "mouse" && later(null)}
      onKeyDown={(event) => { if (event.key !== "Escape" || !open) return; nav.current?.querySelector<HTMLElement>("[aria-expanded=true]")?.focus(); setOpen(null); }}>
      <ul className="flex h-full">
        {MENU.map((entry) => {
          const { name } = entry, here = isHere(entry, path), href = "href" in entry ? entry.href : null;
          return (
            <li key={name} className="flex" onPointerEnter={(event) => event.pointerType === "mouse" && (open ? (clearTimeout(timer.current), setOpen(name)) : later(name))}>
              {href && <Link href={href} aria-current={here ? "page" : undefined} className={`nav-tab pr-0.5 ${open === name ? "opened" : ""}`}>{name}</Link>}
              <button type="button" aria-expanded={open === name} aria-label={href ? fillIn(texts.moreOfName, { name }) : undefined} onClick={() => setOpen(open === name ? null : name)}
                className={`nav-tab ${href ? "pl-0.5" : ""} ${here ? "here" : ""} ${open === name ? "opened" : ""}`}>
                {!href && name}<Icon name="next" className={`size-3.5 opacity-70 transition-transform ${open === name ? "-rotate-90" : "rotate-90"}`} />
              </button>
            </li>
          );
        })}
      </ul>
      {shown && (
        <div className="mega leather" onPointerEnter={() => clearTimeout(timer.current)}>
          <div key={open} className="mx-auto max-w-7xl px-6 py-6"><Behind entry={shown} menu={menu} path={path} done={() => setOpen(null)} /></div>
        </div>
      )}
    </nav>
  );
}

interface Inside {
  menu: Menu;
  path: string;
  /** Somebody chose a way: the menu can close. */
  done: () => void;
}

function Behind({ entry, ...inside }: { entry: Page | Group } & Inside) {
  if ("pages" in entry && entry.turns) return <Turns group={entry} {...inside} />;
  return (
    <div className="grid gap-4 lg:gap-6 xl:grid-cols-[15rem_1fr]">
      <div className="flex items-center justify-between gap-4 xl:block">
        <div><p className="carved text-2xl leading-tight lg:text-3xl">{entry.name}</p><p className="mt-1 max-w-[40ch] leading-snug text-dust">{entry.about}</p></div>
        {"href" in entry && <Link href={entry.href} onClick={inside.done} className="button mt-4 shrink-0">{entry.all}</Link>}
      </div>
      {"pages" in entry ? <Pages group={entry} {...inside} /> : <Ways href={entry.href} {...inside} />}
    </div>
  );
}

/** One place for several big menus: its pages stand at the side like weapons on a rack, and the one taken shows its own. */
function Turns({ group, menu, path, done }: { group: Group } & Inside) {
  const [at, setAt] = useState(() => Math.max(0, group.pages.findIndex((page) => path.startsWith(page.href))));
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const rack = useRef<HTMLDivElement>(null);
  const prefix = useId();
  useEffect(() => () => clearTimeout(timer.current), []);
  const page = group.pages[at];
  const signs: Record<string, string | undefined> = { "/weapons/": menu.weapons[0]?.picture, "/armor/": menu.sets[0]?.picture };
  function move(event: KeyboardEvent) {
    const step = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[event.key];
    if (!step) return;
    event.preventDefault();
    const next = (at + step + group.pages.length) % group.pages.length;
    setAt(next);
    (rack.current?.children[next] as HTMLElement).focus();
  }
  return (
    <div className="grid gap-3 lg:grid-cols-[16rem_1fr] lg:gap-6">
      <div ref={rack} role="tablist" aria-label={group.name} onKeyDown={move} className="grid grid-cols-3 gap-1.5 self-start lg:grid-cols-1 lg:gap-2">
        {group.pages.map(({ href, name, about }, n) => (
          <button key={href} type="button" role="tab" id={`${prefix}${n}`} aria-selected={n === at} aria-controls={`${prefix}ways`} tabIndex={n === at ? 0 : -1} className="rack" onClick={() => setAt(n)}
            onPointerEnter={(event) => { if (event.pointerType === "mouse") { clearTimeout(timer.current); timer.current = setTimeout(() => setAt(n), TURN_AFTER); } }} onPointerLeave={() => clearTimeout(timer.current)}>
            <span className="grid h-12 w-12 shrink-0 place-items-center lg:h-14 lg:w-14">{signs[href] ? <img src={asset(signs[href])} alt="" className="h-12 w-12 object-contain lg:h-14 lg:w-14" /> : <ItemIcon item={menu.pages[href]} size={40} />}</span>
            <span className="leading-tight"><strong className="block text-lg lg:text-xl">{name}</strong><span className="text-base text-dust max-lg:hidden">{about}</span></span>
          </button>
        ))}
      </div>
      <div key={at} id={`${prefix}ways`} role="tabpanel" aria-labelledby={`${prefix}${at}`} className="turned min-w-0 lg:min-h-80">
        <Ways href={page.href} menu={menu} path={path} done={done} />
        <Link href={page.href} onClick={done} className="button mt-3 w-full lg:w-auto">{page.all}</Link>
      </div>
    </div>
  );
}

/** The pages of a place, each with what it is for. */
function Pages({ group, menu, path, done }: { group: Group } & Inside) {
  return (
    <ul className="grid gap-2 sm:grid-cols-2 lg:grid-cols-6">
      {group.pages.map(({ href, name, about }, n) => (
        <li key={href} className={group.pages.length === 5 && n < 3 ? "lg:col-span-2" : "lg:col-span-3"}>
          <Link href={href} onClick={done} aria-current={path.startsWith(href) ? "page" : undefined} className="mega-line lg:min-h-24!">
            <ItemIcon item={menu.pages[href]} size={44} /><span className="leading-snug"><strong className="block text-lg lg:text-xl">{name}</strong><span className="text-base text-dust lg:text-lg">{about}</span></span>
          </Link>
        </li>
      ))}
    </ul>
  );
}

/** The short ways into one page. */
function Ways({ href: of, menu, path, done }: { href: string } & Inside) {
  // A page that is open already reads its filters only when it is loaded
  const to = (href: string) => ({ href, prefetch: false, onClick: (event: MouseEvent) => {
    if (event.ctrlKey || event.metaKey || event.shiftKey) return;
    done();
    if (href.includes("?") && path === href.split("?")[0]) { event.preventDefault(); location.assign(asset(href)); }
  } });
  const tiles = (ways: Way[], columns: string) => (
    <ul className={`grid gap-1.5 lg:gap-2 ${columns}`}>
      {ways.map((way) => (
        <li key={way.href}>
          <Link {...to(way.href)} className="mega-tile group">
            {way.picture && <img src={asset(way.picture)} alt="" className="h-16 w-full object-contain transition-transform duration-200 group-hover:scale-112 lg:h-20" />}
            <strong className="block leading-tight">{way.name}</strong>{way.note && <span className="numbers block text-base leading-tight text-dust">{way.note}</span>}
          </Link>
        </li>
      ))}
    </ul>
  );
  if (of === "/monsters/") return tiles(menu.monsters, "grid-cols-3 sm:grid-cols-5 lg:grid-cols-7");
  if (of === "/weapons/") return tiles(menu.weapons, "grid-cols-3 sm:grid-cols-4 lg:grid-cols-7 lg:[&_img]:h-32");
  if (of === "/armor/") return tiles(menu.sets, "grid-cols-4 xl:grid-cols-8 [&_img]:h-24 lg:[&_img]:h-36");
  if (of === "/items/") return (
    <ul className="grid grid-cols-2 gap-1.5 sm:grid-cols-3 lg:gap-2 xl:grid-cols-4">
      {menu.items.map((way) => (
        <li key={way.href}><Link {...to(way.href)} className="mega-line max-sm:gap-2 max-sm:px-2"><ItemIcon item={way.item!} size={36} /><span className="leading-tight"><strong className="block">{way.name}</strong><span className="numbers text-base text-dust">{way.note}</span></span></Link></li>
      ))}
    </ul>
  );
  return (
    <ul className="grid grid-cols-12 gap-2">
      {menu.ranks.map(({ rank, count, stars, picture }, n) => (
        <li key={rank} className={n < 4 ? "col-span-3" : "col-span-4"}><div className={`mega-rank rank-${rank}`}>
          <img src={asset(picture)} alt="" />
          <Link {...to(`/quests/?rank=${rank}`)} className="flex min-h-9 items-center justify-between gap-2 text-lg font-bold text-(--rank) hover:text-white">{RANKS[rank]}<span className="numbers text-base font-normal text-dust">{countOf(texts.nQuests, count)}</span></Link>
          <span className="mt-1 flex flex-wrap gap-1">{stars.map((n) => <Link key={n} {...to(`/quests/?rank=${rank}&stars=${n}`)} aria-label={`${RANKS[rank]}, ${countOf(texts.nStars, n)}`} className="mega-star numbers">{n}★</Link>)}</span>
        </div></li>
      ))}
    </ul>
  );
}

/** The way to one's own hunter, with how much is on the wishlist. */
export function HunterButton() {
  const { goals } = usePlan();
  const hunter = useHunter();
  const here = usePathname().startsWith(HUNTER.href);
  return (
    <Link href={HUNTER.href} aria-current={here ? "page" : undefined} className="row min-h-11 w-auto gap-1.5 px-2.5">
      <Icon name={HUNTER.icon} className="size-5" />
      <span className="max-w-28 truncate max-sm:sr-only">{hunter?.name ?? HUNTER.name}</span>
      {goals.length > 0 && <span className="numbers bg-pick px-1.5 text-base leading-6 text-white" aria-label={fillIn(texts.nOnTheWishlist, { n: goals.length })}>{goals.length}</span>}
    </Link>
  );
}

/** The same menu at the thumb, on phones and tablets. A place with several pages opens above it. */
export function BottomNavigation({ menu }: { menu: Menu }) {
  const path = usePathname();
  const sheet = useRef<HTMLDialogElement>(null);
  const [open, setOpen] = useState<Group | null>(null);
  const close = () => sheet.current?.close();
  useEffect(close, [path]);
  const button = "row min-h-14 flex-col justify-center gap-0 px-0 text-sm";
  return (
    <>
      <nav aria-label={texts.main} className="fixed inset-x-0 bottom-0 z-20 border-t-2 border-jade bg-weave pb-[env(safe-area-inset-bottom)] lg:hidden">
        <ul className="grid grid-cols-5">
          {MENU.map((entry) => (
            <li key={entry.name}>
              {"href" in entry ? <Link href={entry.href} aria-current={isHere(entry, path) ? "page" : undefined} className={button}><Icon name={entry.icon} />{entry.name}</Link>
                : <button type="button" aria-haspopup="dialog" aria-current={isHere(entry, path) ? "true" : undefined} className={button} onClick={() => { setOpen(entry); sheet.current?.showModal(); }}><Icon name={entry.icon} />{entry.name}</button>}
            </li>
          ))}
        </ul>
      </nav>
      <dialog ref={sheet} aria-label={open?.name} className="sheet leather border-t-2 border-jade" onClose={() => setOpen(null)} onClick={(event) => event.target === event.currentTarget && close()}>
        {open && <div className="p-3 pb-[calc(.75rem+env(safe-area-inset-bottom))]"><Behind entry={open} menu={menu} path={path} done={close} /></div>}
      </dialog>
    </>
  );
}
