"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { type FocusEvent, useEffect, useRef, useState } from "react";
import { useHunter } from "@/lib/hunter";
import { ALL, HUNTER, MORE, type Page, PAGES } from "@/lib/pages";
import { usePlan } from "@/lib/plan";
import { SOURCE } from "@/lib/site";
import { GitHub, Icon } from "./icons";

const ON_PHONES = PAGES.slice(0, 4);

/** All pages in one line. Town and Mod open below their name. */
export function Navigation() {
  const path = usePathname();
  return (
    <nav aria-label="Main" className="hidden lg:block">
      <ul className="flex">
        {PAGES.map(({ href, name }) => (
          <li key={href}><Link href={href} aria-current={path.startsWith(href) ? "page" : undefined} className="row min-h-14 px-3.5">{name}</Link></li>
        ))}
        {MORE.map((group) => <Menu key={group.name} {...group} path={path} />)}
      </ul>
    </nav>
  );
}

function Menu({ name, pages, path }: { name: string; pages: Page[]; path: string }) {
  const [open, setOpen] = useState(false);
  const button = useRef<HTMLButtonElement>(null);
  useEffect(() => setOpen(false), [path]);
  const leave = (event: FocusEvent) => { if (!event.currentTarget.contains(event.relatedTarget)) setOpen(false); };
  return (
    <li className="relative" onBlur={leave} onPointerLeave={(event) => event.pointerType === "mouse" && setOpen(false)}
      onKeyDown={(event) => { if (event.key === "Escape") { setOpen(false); button.current?.focus(); } }}>
      <button ref={button} type="button" aria-expanded={open} onClick={() => setOpen(!open)} onPointerEnter={(event) => event.pointerType === "mouse" && setOpen(true)}
        className={`row min-h-14 gap-1 px-3.5 ${pages.some((page) => path.startsWith(page.href)) ? "lit" : ""}`}>
        {name}<Icon name="next" className="size-3.5 rotate-90" />
      </button>
      {open && (
        <ul className="absolute top-full right-0 w-72 border-2 border-jade bg-weave">
          {pages.map((page) => (
            <li key={page.href}>
              <Link href={page.href} aria-current={path.startsWith(page.href) ? "page" : undefined} className="row min-h-14">
                <span className="leading-tight"><strong className="block">{page.name}</strong><span className="text-base text-dust">{page.about}</span></span>
              </Link>
            </li>
          ))}
        </ul>
      )}
    </li>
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
      {goals.length > 0 && <span className="numbers bg-pick px-1.5 text-base leading-6 text-white" aria-label={`${goals.length} on the wishlist`}>{goals.length}</span>}
    </Link>
  );
}

/** The menu at the thumb, on phones and tablets. */
export function BottomNavigation() {
  const path = usePathname();
  const all = useRef<HTMLDialogElement>(null);
  useEffect(() => all.current?.close(), [path]);
  const button = "row min-h-14 flex-col justify-center gap-0 px-0 text-sm";
  return (
    <>
      <nav aria-label="Main" className="fixed inset-x-0 bottom-0 z-20 border-t-2 border-jade bg-weave pb-[env(safe-area-inset-bottom)] lg:hidden">
        <ul className="grid grid-cols-5">
          {ON_PHONES.map(({ href, name, icon }) => (
            <li key={href}><Link href={href} aria-current={path.startsWith(href) ? "page" : undefined} className={button}><Icon name={icon} />{name}</Link></li>
          ))}
          <li><button type="button" className={button} onClick={() => all.current?.showModal()}><Icon name="menu" />More</button></li>
        </ul>
      </nav>
      <dialog ref={all} aria-label="All pages" className="sheet border-t-2 border-jade" onClick={(event) => event.target === event.currentTarget && event.currentTarget.close()}>
        <ul className="grid grid-cols-2 pb-[env(safe-area-inset-bottom)]">
          {ALL.filter((page) => !ON_PHONES.includes(page)).map(({ href, name, icon }) => (
            <li key={href}><Link href={href} aria-current={path.startsWith(href) ? "page" : undefined} className="row min-h-14 border-b border-weave-light" onClick={() => all.current?.close()}><Icon name={icon} className="size-5" />{name}</Link></li>
          ))}
          <li><a href={SOURCE} className="row min-h-14 border-b border-weave-light"><GitHub className="size-5" />GitHub</a></li>
        </ul>
      </dialog>
    </>
  );
}
