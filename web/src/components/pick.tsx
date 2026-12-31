"use client";

import { type KeyboardEvent, type ReactNode, type ToggleEvent, useEffect, useId, useRef, useState } from "react";
import { Icon } from "./icons";
import words from "#locale/site.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.pick;

export interface Option {
  value: string;
  label: string;
  note?: string;
  /** A heading over the options that share it. */
  group?: string;
  /** A picture or sign before the name. */
  mark?: ReactNode;
}

interface Props {
  label: string;
  value: string;
  options: Option[];
  onChange: (value: string) => void;
  /** Pictures side by side instead of a list. */
  tiles?: boolean;
  className?: string;
}

const MANY = 12; // from here on it can be searched
const [LEAST, MOST, MARGIN] = [240, 440, 8]; // px, of the open menu

/** A menu like the game's: it opens over everything, the cursor moves with the arrow keys, and typing finds. */
export function Pick({ label, value, options, onChange, tiles = false, className = "" }: Props) {
  const id = useId();
  const button = useRef<HTMLButtonElement>(null);
  const menu = useRef<HTMLDivElement>(null);
  const [open, setOpen] = useState(false);
  const [text, setText] = useState("");
  const [at, setAt] = useState(0);
  const chosen = options.find((option) => option.value === value) ?? options[0];
  const words = text.toLowerCase().trim();
  const found = words ? options.filter((o) => `${o.label} ${o.note ?? ""} ${o.group ?? ""}`.toLowerCase().includes(words)) : options;
  const searched = options.length > MANY;

  function place(event: ToggleEvent) {
    if (event.newState !== "open") return setOpen(false);
    const box = button.current!.getBoundingClientRect();
    const { style } = menu.current!;
    const [below, above] = [innerHeight - box.bottom - MARGIN, box.top - MARGIN];
    const up = below < LEAST && above > below;
    const width = Math.min(Math.max(box.width, tiles ? 420 : 224), document.documentElement.clientWidth - 2 * MARGIN);
    style.setProperty("--left", `${Math.min(box.left, document.documentElement.clientWidth - width - MARGIN)}px`);
    style.setProperty("--width", `${width}px`);
    style.setProperty("--top", up ? "auto" : `${box.bottom + 2}px`);
    style.setProperty("--bottom", up ? `${innerHeight - box.top + 2}px` : "auto");
    style.setProperty("--most", `${Math.min(MOST, up ? above : below)}px`);
    setText("");
    setAt(Math.max(0, options.indexOf(chosen)));
    setOpen(true);
  }

  /** It can take the keyboard only once it shows. */
  function shown(event: ToggleEvent) {
    if (event.newState !== "open") return;
    const typing = menu.current!.querySelector("input");
    (typing && matchMedia("(pointer: fine)").matches ? typing : menu.current!.querySelector<HTMLElement>("[role=listbox]"))!.focus({ preventScroll: true });
    menu.current!.querySelector("[aria-selected=true]")?.scrollIntoView({ block: "center", behavior: "instant" });
  }

  useEffect(() => {
    if (!open) return;
    // It stands still over the page, so it closes when that moves
    const moved = (event: Event) => { if (!menu.current?.contains(event.target as Node)) menu.current?.hidePopover(); };
    addEventListener("scroll", moved, true);
    return () => removeEventListener("scroll", moved, true);
  }, [open]);

  function take(option: Option | undefined) {
    if (!option) return;
    menu.current!.hidePopover();
    button.current!.focus({ preventScroll: true });
    if (option.value !== value) onChange(option.value);
  }

  function key(event: KeyboardEvent) {
    const list = menu.current!.querySelector("[role=listbox]")!;
    const across = tiles ? getComputedStyle(list).gridTemplateColumns.split(" ").length : 1;
    const inText = (event.target as HTMLElement).tagName === "INPUT";
    const step = { ArrowDown: across, ArrowUp: -across, ...(tiles && !inText ? { ArrowRight: 1, ArrowLeft: -1 } : {}), Home: inText ? 0 : -found.length, End: inText ? 0 : found.length }[event.key];
    if (step && found.length) {
      event.preventDefault();
      const next = Math.max(0, Math.min(found.length - 1, at + step));
      setAt(next);
      list.querySelectorAll("[role=option]")[next].scrollIntoView({ block: "nearest", behavior: "instant" });
    } else if (event.key === "Enter" || (event.key === " " && !inText)) {
      event.preventDefault();
      take(found[at]);
    } else if (event.key === "Tab") menu.current!.hidePopover();
    else if (!searched && event.key.length === 1) {
      const hit = found.findIndex((o, i) => i > at && o.label.toLowerCase().startsWith(event.key.toLowerCase()));
      setAt(hit >= 0 ? hit : Math.max(0, found.findIndex((o) => o.label.toLowerCase().startsWith(event.key.toLowerCase()))));
    }
  }

  return (
    <>
      <button ref={button} type="button" popoverTarget={`${id}menu`} aria-haspopup="listbox" aria-expanded={open} aria-label={`${label}: ${chosen?.label}`} className={`pick ${className}`}
        onKeyDown={(event) => { if (!open && (event.key === "ArrowDown" || event.key === "ArrowUp")) { event.preventDefault(); menu.current!.showPopover(); } }}>
        {chosen?.mark}<span className="min-w-0 flex-1 truncate text-left">{chosen?.label}</span><span className="pick-arrow" aria-hidden="true" />
      </button>
      <div ref={menu} id={`${id}menu`} popover="auto" onBeforeToggle={place} onToggle={shown} onKeyDown={key} className="pick-menu">
        {open && (
          <>
            <p className="bar-title flex justify-between gap-3 text-base"><span>{label}</span>{searched && <span className="numbers font-normal">{found.length}</span>}</p>
            {searched && (
              <label className="flex items-center gap-2 border-b border-slate bg-[#07120f] px-2.5">
                <Icon name="search" className="size-5 shrink-0 text-jade" />
                <input value={text} onChange={(e) => { setText(e.target.value); setAt(0); }} placeholder={texts.typeToFind} aria-label={fillIn(texts.findInLabel, { label })} aria-controls={`${id}list`}
                  aria-activedescendant={found.length ? `${id}${at}` : undefined} autoComplete="off" spellCheck={false} className="min-h-11 w-full min-w-0 bg-transparent outline-none placeholder:text-dust" />
              </label>
            )}
            <div id={`${id}list`} role="listbox" tabIndex={-1} aria-label={label} aria-activedescendant={found.length ? `${id}${at}` : undefined}
              className={`min-h-0 flex-1 overflow-y-auto overscroll-contain outline-none ${tiles ? "grid auto-rows-max grid-cols-3 content-start gap-1 p-1 sm:grid-cols-4" : ""}`}>
              {found.map((option, i) => (
                <div key={option.value} className="contents">
                  {option.group && option.group !== found[i - 1]?.group && <p className={`carved px-2.5 pt-2 text-base text-note ${tiles ? "col-span-full" : ""}`}>{option.group}</p>}
                  <div id={`${id}${i}`} role="option" aria-selected={option.value === value} data-at={i === at || undefined} onPointerMove={() => i !== at && setAt(i)} onClick={() => take(option)}
                    className={`pick-option ${tiles ? "min-h-17! flex-col justify-center gap-0.5 p-1! text-center text-sm leading-[1.1]" : ""}`}>
                    {option.mark}
                    <span className="min-w-0 leading-tight">{option.label}{option.note && <span className="block text-base text-dust">{option.note}</span>}</span>
                    {option.value === value && !tiles && <Icon name="check" className="ml-auto size-5 shrink-0 text-note" />}
                  </div>
                </div>
              ))}
              {!found.length && <p className="col-span-full p-3 text-dust">{texts.nothingIsCalledThat}</p>}
            </div>
          </>
        )}
      </div>
    </>
  );
}
