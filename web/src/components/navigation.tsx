"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { type FocusEvent, type MouseEvent, useEffect, useRef, useState } from "react";
import { useHunter } from "@/lib/hunter";
import type { Menu, Way } from "@/lib/data/menu";
import { RANKS } from "@/lib/labels";
import { ALL, HUNTER, MORE, PAGES } from "@/lib/pages";
import { usePlan } from "@/lib/plan";
import { asset, SOURCE } from "@/lib/site";
import { GitHub, Icon } from "./icons";
import { ItemIcon } from "./item-icon";
import words from "#locale/site.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.navigation;

const ON_PHONES = PAGES.slice(0, 4);

const CLOSE_AFTER = 160; // ms, so that a pointer may cut a corner

/** The pages in one line. Pointing at one, or its arrow, opens what is behind it over the whole width. */
export function Navigation({ menu }: { menu: Menu }) {
  const path = usePathname();
  const [open, setOpen] = useState<string | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const nav = useRef<HTMLElement>(null);
  const later = (to: string | null) => { clearTimeout(timer.current); timer.current = setTimeout(() => setOpen(to), CLOSE_AFTER); };
  useEffect(() => { clearTimeout(timer.current); setOpen(null); }, [path]);
  useEffect(() => () => clearTimeout(timer.current), []);
  const leave = (event: FocusEvent) => { if (!event.currentTarget.contains(event.relatedTarget)) setOpen(null); };
  const entries = [...PAGES.map((page) => ({ name: page.name, href: page.href as string | null, here: path.startsWith(page.href) })),
    ...MORE.map(({ name, pages }) => ({ name, href: null, here: pages.some((page) => path.startsWith(page.href)) }))];
  return (
    <nav ref={nav} aria-label={texts.main} className="hidden self-stretch lg:block" onBlur={leave} onPointerLeave={(event) => event.pointerType === "mouse" && later(null)}
      onKeyDown={(event) => { if (event.key !== "Escape" || !open) return; nav.current?.querySelector<HTMLElement>("[aria-expanded=true]")?.focus(); setOpen(null); }}>
      <ul className="flex h-full">
        {entries.map(({ name, href, here }) => (
          <li key={name} className="flex" onPointerEnter={(event) => event.pointerType === "mouse" && (open ? (clearTimeout(timer.current), setOpen(name)) : later(name))}>
            {href && <Link href={href} aria-current={here ? "page" : undefined} className={`nav-tab pr-0.5 ${open === name ? "opened" : ""}`}>{name}</Link>}
            <button type="button" aria-expanded={open === name} aria-label={href ? fillIn(texts.moreOfName, { name }) : undefined} onClick={() => setOpen(open === name ? null : name)}
              className={`nav-tab ${href ? "pl-0.5" : ""} ${here ? "here" : ""} ${open === name ? "opened" : ""}`}>
              {!href && name}<Icon name="next" className={`size-3.5 opacity-70 transition-transform ${open === name ? "-rotate-90" : "rotate-90"}`} />
            </button>
          </li>
        ))}
      </ul>
      {open && (
        <div className="mega leather" onPointerEnter={() => clearTimeout(timer.current)}>
          <div key={open} className="mx-auto grid max-w-7xl gap-6 px-6 py-6 xl:grid-cols-[15rem_1fr]"><Behind name={open} menu={menu} path={path} done={() => setOpen(null)} /></div>
        </div>
      )}
    </nav>
  );
}

function Behind({ name, menu, path, done }: { name: string; menu: Menu; path: string; done: () => void }) {
  const page = PAGES.find((p) => p.name === name);
  const group = MORE.find((g) => g.name === name);
  // A page that is open already reads its filters only when it is loaded
  const to = (href: string) => ({ href, onClick: (event: MouseEvent) => {
    if (event.ctrlKey || event.metaKey || event.shiftKey) return;
    done();
    if (href.includes("?") && path === href.split("?")[0]) { event.preventDefault(); location.assign(asset(href)); }
  } });
  const tiles = (ways: Way[], columns: string) => (
    <ul className={`grid gap-2 ${columns}`}>
      {ways.map((way) => (
        <li key={way.href}>
          <Link {...to(way.href)} prefetch={false} className="mega-tile group">
            {way.picture && <img src={asset(way.picture)} alt="" className="h-20 w-full object-contain transition-transform duration-200 group-hover:scale-112" />}
            <strong className="block leading-tight">{way.name}</strong>{way.note && <span className="numbers block text-base leading-tight text-dust">{way.note}</span>}
          </Link>
        </li>
      ))}
    </ul>
  );
  return (
    <>
      <div className="flex items-center justify-between gap-4 xl:block">
        <div><p className="carved text-3xl leading-tight">{name}</p><p className="mt-1 max-w-[40ch] leading-snug text-dust">{page?.about ?? group?.about}</p></div>
        {page && <Link {...to(page.href)} className="button mt-4 shrink-0">{page.all}</Link>}
      </div>
      {page?.href === "/monsters/" && tiles(menu.monsters, "grid-cols-7")}
      {page?.href === "/weapons/" && tiles(menu.weapons, "grid-cols-7")}
      {page?.href === "/armor/" && tiles(menu.sets, "grid-cols-8 [&_img]:h-36")}
      {page?.href === "/quests/" && (
        <ul className="grid grid-cols-12 gap-2">
          {menu.ranks.map(({ rank, count, stars, picture }, n) => (
            <li key={rank} className={n < 4 ? "col-span-3" : "col-span-4"}><div className={`mega-rank rank-${rank}`}>
              <img src={asset(picture)} alt="" />
              <Link {...to(`/quests/?rank=${rank}`)} prefetch={false} className="flex min-h-9 items-center justify-between gap-2 text-lg font-bold text-(--rank) hover:text-white">{RANKS[rank]}<span className="numbers text-base font-normal text-dust">{countOf(texts.nQuests, count)}</span></Link>
              <span className="mt-1 flex flex-wrap gap-1">{stars.map((n) => <Link key={n} {...to(`/quests/?rank=${rank}&stars=${n}`)} prefetch={false} aria-label={`${RANKS[rank]}, ${countOf(texts.nStars, n)}`} className="mega-star numbers">{n}★</Link>)}</span>
            </div></li>
          ))}
        </ul>
      )}
      {page?.href === "/items/" && (
        <ul className="grid grid-cols-4 gap-2">
          {menu.items.map((way) => (
            <li key={way.href}><Link {...to(way.href)} prefetch={false} className="mega-line"><ItemIcon item={way.item!} size={36} /><span className="leading-tight"><strong className="block">{way.name}</strong><span className="numbers text-base text-dust">{way.note}</span></span></Link></li>
          ))}
        </ul>
      )}
      {group && (
        <ul className={`grid gap-2 ${group.pages.length === 3 ? "grid-cols-3" : "grid-cols-2"}`}>
          {group.pages.map(({ href, name, about }) => (
            <li key={href}><Link {...to(href)} aria-current={path.startsWith(href) ? "page" : undefined} className="mega-line min-h-24!"><ItemIcon item={menu.pages[href]} size={48} /><span className="leading-snug"><strong className="block text-xl">{name}</strong><span className="text-dust">{about}</span></span></Link></li>
          ))}
        </ul>
      )}
    </>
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

/** The menu at the thumb, on phones and tablets. */
export function BottomNavigation({ signs }: { signs: Menu["pages"] }) {
  const path = usePathname();
  const all = useRef<HTMLDialogElement>(null);
  useEffect(() => all.current?.close(), [path]);
  const button = "row min-h-14 flex-col justify-center gap-0 px-0 text-sm";
  return (
    <>
      <nav aria-label={texts.main} className="fixed inset-x-0 bottom-0 z-20 border-t-2 border-jade bg-weave pb-[env(safe-area-inset-bottom)] lg:hidden">
        <ul className="grid grid-cols-5">
          {ON_PHONES.map(({ href, name, icon }) => (
            <li key={href}><Link href={href} aria-current={path.startsWith(href) ? "page" : undefined} className={button}><Icon name={icon} />{name}</Link></li>
          ))}
          <li><button type="button" className={button} onClick={() => all.current?.showModal()}><Icon name="menu" />{texts.more}</button></li>
        </ul>
      </nav>
      <dialog ref={all} aria-label={texts.allPages} className="sheet leather border-t-2 border-jade" onClick={(event) => event.target === event.currentTarget && event.currentTarget.close()}>
        <ul className="grid gap-2 p-3 pb-[calc(.75rem+env(safe-area-inset-bottom))]">
          {ALL.filter((page) => !ON_PHONES.includes(page)).map(({ href, name, about, icon }) => (
            <li key={href}><Link href={href} aria-current={path.startsWith(href) ? "page" : undefined} className="mega-line" onClick={() => all.current?.close()}>{signs[href] ? <ItemIcon item={signs[href]} size={36} /> : <Icon name={icon} className="mx-2 size-7 text-note" />}<span className="leading-tight"><strong className="block">{name}</strong><span className="text-base text-dust">{about}</span></span></Link></li>
          ))}
          <li><a href={SOURCE} className="mega-line"><GitHub className="mx-2 size-7" />{texts.github}</a></li>
        </ul>
      </dialog>
    </>
  );
}
