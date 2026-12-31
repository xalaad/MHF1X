"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { type KeyboardEvent, useDeferredValue, useEffect, useRef, useState } from "react";
import { ALL } from "@/lib/pages";
import type { Found } from "@/lib/types";
import { useAnswer } from "@/lib/use-answer";
import { Icon, type IconName } from "./icons";
import { ItemIcon } from "./item-icon";
import { GearPicture } from "./picture";
import { Failed, ListShimmer } from "./states";
import words from "#locale/site.json" with { type: "json" };
import { fillIn } from "@/lib/text";
import { term } from "@/lib/labels";

const texts = words.search;

const OPEN = "open-search";
const ICONS: Record<Found["kind"], IconName> = { Monster: "hunt", Quest: "plan", Weapon: "sword", Armor: "chest", Skill: "mod", Item: "gear" };
const KINDS = ["", ...Object.keys(ICONS)];
const PLACES: Found[] = ALL.map((p) => ({ name: p.name, kind: "Item" as const, note: p.about, path: p.href, picture: "" }));

/** Items have no picture of their own but the place of their icon. */
const iconOf = (place: string) => { const [icon, tint] = place.split(" ").map(Number); return { icon, tint }; };

export const openSearch = () => dispatchEvent(new Event(OPEN));

export function SearchButton() {
  return (
    <button type="button" onClick={openSearch} aria-keyshortcuts="Control+K"
      className="tool xl:flex xl:w-44 xl:items-center xl:gap-2 xl:border xl:border-slate xl:bg-[#07120f] xl:px-3">
      <Icon name="search" className="size-5" />
      <span className="sr-only xl:not-sr-only">{texts.search}</span>
      <kbd className="ml-auto hidden font-body text-sm xl:inline">{texts.ctrlK}</kbd>
    </button>
  );
}

/** A name with the letters that were typed lit up. */
function Lit({ name, words }: { name: string; words: string }) {
  const letters = words.split(/[\s-]+/).filter(Boolean).map((word) => word.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"));
  return name.split(new RegExp(`(${letters.join("|")})`, "i")).map((part, i) => (i % 2 ? <span key={i} className="text-note">{part}</span> : part));
}

/** Finds everything on the site by name. The arrow keys choose, Enter opens. */
export function Search() {
  const dialog = useRef<HTMLDialogElement>(null);
  const [open, setOpen] = useState(false);
  const [text, setText] = useState("");
  const [kind, setKind] = useState("");
  const [chosen, choose] = useState(0);
  const asked = useDeferredValue(text.trim());
  const { data, failed, slow, again } = useAnswer<Found[]>(open && asked ? `/api/search/?q=${encodeURIComponent(asked)}${kind && `&kind=${kind}`}` : null);
  const router = useRouter();
  const found = asked ? data : PLACES;

  useEffect(() => {
    const show = () => {
      setOpen(true);
      dialog.current?.showModal();
    };
    const key = (event: globalThis.KeyboardEvent) => {
      const typing = (event.target as Element).matches?.("input, select, textarea");
      if (!((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === "k") && !(event.key === "/" && !typing)) return;
      event.preventDefault();
      show();
    };
    addEventListener(OPEN, show);
    addEventListener("keydown", key);
    return () => {
      removeEventListener(OPEN, show);
      removeEventListener("keydown", key);
    };
  }, []);

  useEffect(() => choose(0), [data]);

  function key(event: KeyboardEvent) {
    const step = { ArrowDown: 1, ArrowUp: -1 }[event.key];
    if (step && found?.length) {
      event.preventDefault();
      const next = (chosen + step + found.length) % found.length;
      choose(next);
      document.getElementById(`found-${next}`)?.scrollIntoView({ block: "nearest" });
    } else if (event.key === "Enter" && found?.[chosen]) {
      event.preventDefault();
      router.push(found[chosen].path);
      dialog.current?.close();
    }
  }

  return (
    <dialog ref={dialog} aria-label={texts.search} onClose={() => { setOpen(false); setText(""); }}
      onClick={(event) => event.target === event.currentTarget && event.currentTarget.close()}
      className="panel m-auto mt-[max(1rem,8dvh)] w-[min(44rem,calc(100%-1rem))] p-0 text-bone backdrop:bg-[#060302c8]">
      <div className="flex items-center border-b border-slate">
        <Icon name="search" className="ml-3 size-6 shrink-0 text-jade" />
        <input type="text" inputMode="search" role="combobox" aria-expanded={Boolean(found?.length)} aria-controls="found" aria-autocomplete="list" aria-label={texts.searchEverything}
          aria-activedescendant={found?.length ? `found-${chosen}` : undefined} value={text} onChange={(e) => setText(e.target.value)} onKeyDown={key}
          placeholder={texts.monsterQuestItemWeaponArmor} autoFocus autoComplete="off" spellCheck={false}
          className="min-h-14 w-full min-w-0 bg-transparent px-3 text-xl outline-none placeholder:text-base placeholder:text-dust" />
        <button type="button" className="tool" aria-label={texts.close} onClick={() => dialog.current?.close()}><Icon name="close" /></button>
      </div>
      <div className="scroll-row border-b border-slate" role="group" aria-label={texts.lookFor}>
        {KINDS.map((name) => <button key={name} type="button" className="row w-auto shrink-0 grow justify-center px-2.5" aria-pressed={kind === name} onClick={() => setKind(name)}>{name ? term(name) : texts.all}</button>)}
      </div>
      <div className="h-[min(30rem,60dvh)] overflow-y-auto overscroll-contain">
        {failed ? <Failed again={again} /> : slow && !data ? <ListShimmer picture /> : asked && data?.length === 0 ? (
          <p className="p-5">{fillIn(texts.nothingIsCalledAskedTry, { asked })}</p>
        ) : (
          <ul id="found" role="listbox" aria-label={texts.results}>
            {found?.map((entry, i) => (
              <li key={entry.path} id={`found-${i}`} role="option" aria-selected={i === chosen}>
                <Link href={entry.path} tabIndex={-1} onMouseMove={() => choose(i)} onClick={() => dialog.current?.close()}
                  className={`row min-h-14 border-b border-weave-light ${i === chosen ? "lit" : ""}`}>
                  {asked && (entry.kind === "Item" && entry.picture ? <ItemIcon item={iconOf(entry.picture)} size={36} /> : <GearPicture src={entry.picture || null} icon={ICONS[entry.kind]} size={44} />)}
                  <span className="min-w-0">
                    <span className="block truncate font-bold">{asked ? <Lit name={entry.name} words={asked} /> : entry.name}</span>
                    <span className="block truncate text-base text-dust">{asked ? `${term(entry.kind)}, ${entry.note}` : entry.note}</span>
                  </span>
                </Link>
              </li>
            ))}
          </ul>
        )}
      </div>
    </dialog>
  );
}
