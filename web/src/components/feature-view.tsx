"use client";

import Link from "next/link";
import { type KeyboardEvent, type PointerEvent, useEffect, useLayoutEffect, useRef, useState } from "react";
import { flushSync } from "react-dom";
import type { Feature } from "@/data/features";
import { richText } from "@/lib/rich-text";
import { fillIn } from "@/lib/text";
import words from "#locale/features.json" with { type: "json" };
import { artSource, FeatureArt } from "./feature-art";
import { Icon } from "./icons";

const texts = words.view;
const FAR = 56; // pixels a finger has to move for the next one

const still = () => matchMedia("(prefers-reduced-motion: reduce)").matches;

/** The picture flies from where it is small to where it is big, or back. Without that in the browser, it is only there. */
export function fly(change: () => void, { from, to }: { from?: Element | null; to?: Element | null }) {
  if (!document.startViewTransition || still()) return change();
  const name = (at: Element | null | undefined, name: string) => { if (at instanceof HTMLElement) at.style.viewTransitionName = name; };
  name(from, "feature");
  document.startViewTransition(() => {
    name(from, "");
    flushSync(change);
    name(to, "feature");
  }).finished.finally(() => name(to, ""));
}

interface Props {
  /** All to leaf through, in their order. */
  features: Feature[];
  shown: Feature | null;
  onShow: (feature: Feature | null) => void;
  /** The small picture of a feature on the page, to fly back into. */
  small?: (feature: Feature) => Element | null | undefined;
}

/** One feature with all there is to know: the picture, how it works, and the ones before and after it. It goes on by itself. */
export function FeatureView({ features, shown, onShow, small }: Props) {
  const dialog = useRef<HTMLDialogElement>(null);
  const page = useRef<HTMLDivElement>(null);
  const finger = useRef<{ id: number; x: number; y: number; moves: boolean } | null>(null);
  const [way, setWay] = useState<"" | "next" | "back">("");
  const [stopped, setStopped] = useState(false);
  const [held, setHeld] = useState(false);
  const [big, setBig] = useState(false);

  useLayoutEffect(() => {
    if (!shown) dialog.current!.close();
    else if (!dialog.current!.open) { setWay(""); setBig(false); dialog.current!.showModal(); }
  }, [shown]);

  // Nobody misses one while the page is hidden
  useEffect(() => {
    const look = () => setHeld(document.hidden);
    document.addEventListener("visibilitychange", look);
    return () => document.removeEventListener("visibilitychange", look);
  }, []);

  const at = shown ? features.indexOf(shown) : 0;
  const beside = (by: number) => features[(at + by + features.length) % features.length];
  const [before, after] = [beside(-1), beside(1)];

  function step(by: 1 | -1) {
    setWay(by > 0 ? "next" : "back");
    setBig(false);
    onShow(beside(by));
  }
  function close() {
    fly(() => onShow(null), { to: small?.(shown!) });
  }
  function keys(event: KeyboardEvent) {
    if (event.key === "ArrowRight") step(1);
    else if (event.key === "ArrowLeft") step(-1);
    else return;
    event.preventDefault();
  }

  // The page follows the finger, and leaves if that went far enough
  function touch(event: PointerEvent) {
    if (event.pointerType === "mouse" || big) return;
    finger.current = { id: event.pointerId, x: event.clientX, y: event.clientY, moves: false };
    setHeld(true);
  }
  function move(event: PointerEvent) {
    const start = finger.current;
    if (start?.id !== event.pointerId) return;
    const by = event.clientX - start.x;
    if (!start.moves && Math.abs(by) > 8 && Math.abs(by) > Math.abs(event.clientY - start.y)) { start.moves = true; page.current!.setPointerCapture(event.pointerId); }
    if (start.moves) page.current!.style.transform = `translateX(${by}px)`;
  }
  function leave(event: PointerEvent) {
    const start = finger.current;
    if (!start) return;
    finger.current = null;
    setHeld(false);
    page.current!.style.transform = "";
    const by = event.clientX - start.x;
    if (start.moves && event.type === "pointerup" && Math.abs(by) > FAR) step(by < 0 ? 1 : -1);
  }

  return (
    <dialog ref={dialog} className="view" aria-label={shown?.title} onKeyDown={keys} onClose={() => shown && onShow(null)}
      onCancel={(event) => { event.preventDefault(); if (big) setBig(false); else close(); }} onClick={(event) => event.target === event.currentTarget && close()}>
      {shown && (
        <>
          <div className="view-box">
            <header className="view-head">
              <h2 className="carved gold" aria-live={stopped ? "polite" : "off"}>{shown.title}</h2>
              <span className="numbers text-dust">{fillIn(texts.count, { n: at + 1, all: features.length })}</span>
              <button type="button" className="view-close" aria-label={texts.close} title={texts.close} onClick={close}><Icon name="close" className="size-6" /></button>
            </header>
            <div ref={page} className="view-page" onPointerDown={touch} onPointerMove={move} onPointerUp={leave} onPointerCancel={leave}>
              <div key={shown.id} className="view-both" data-way={way} data-big={big || undefined}>
                <button type="button" className="view-picture" aria-label={big ? texts.smaller : texts.bigger} aria-pressed={big} onClick={() => setBig(!big)}>
                  <FeatureArt of={shown} big />
                  <span className="show-big"><Icon name={big ? "minus" : "plus"} className="size-5" /></span>
                </button>
                <div className="view-text">
                  <p className="text-lg leading-snug">{shown.text}</p>
                  <ul>{shown.details.map((line) => <li key={line}>{line}</li>)}</ul>
                  {shown.option && <p className="view-option">{richText(texts.option, { strong: (inner) => <strong className="text-note">{inner}</strong>, option: shown.option })}</p>}
                  {shown.href && <Link className="button w-full" href={shown.href}>{shown.link}</Link>}
                  <p className="view-source">{artSource(shown)}</p>
                </div>
              </div>
            </div>
            <div className="view-time" aria-hidden="true">{!big && <i key={shown.id} data-held={stopped || held || undefined} onAnimationEnd={() => step(1)} />}</div>
            <footer className="view-foot">
              <button type="button" onClick={() => step(-1)}><small>{texts.back}</small><strong>{before.title}</strong></button>
              <button type="button" className="view-stop" aria-pressed={stopped} aria-label={stopped ? texts.goOn : texts.stop} title={stopped ? texts.goOn : texts.stop} onClick={() => setStopped(!stopped)}>
                <svg viewBox="0 0 24 24" fill="currentColor" className="size-6" aria-hidden="true"><path d={stopped ? "M7 4v16l13-8z" : "M6 4h4v16H6zM14 4h4v16h-4z"} /></svg>
              </button>
              <button type="button" className="text-end!" onClick={() => step(1)}><small>{texts.next}</small><strong>{after.title}</strong></button>
            </footer>
          </div>
          <button type="button" className="view-arrow start-0" aria-label={fillIn(texts.backTo, { title: before.title })} title={before.title} onClick={() => step(-1)}><Icon name="back" className="size-6 rtl:-scale-x-100" /></button>
          <button type="button" className="view-arrow end-0" aria-label={fillIn(texts.nextTo, { title: after.title })} title={after.title} onClick={() => step(1)}><Icon name="next" className="size-6 rtl:-scale-x-100" /></button>
        </>
      )}
    </dialog>
  );
}
