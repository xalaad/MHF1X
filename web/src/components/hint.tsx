"use client";

import { usePathname } from "next/navigation";
import { type FocusEvent, type PointerEvent, type ReactNode, useEffect, useLayoutEffect, useRef, useState } from "react";

interface Shown {
  content: ReactNode;
  box: DOMRect;
}

const GAP = 10;
const AFTER = 280; // ms the mouse has to rest, so that nothing pops up on the way
let show: (hint: Shown | null) => void = () => {};
let waiting: ReturnType<typeof setTimeout>;

/** A card beside what the mouse or the keyboard is on. Spread the result on it. Fingers get the same facts after a tap. */
export const hint = (content: () => ReactNode) => ({
  onPointerEnter: (event: PointerEvent) => { if (event.pointerType !== "mouse") return; const on = event.currentTarget; clearTimeout(waiting); waiting = setTimeout(() => on.isConnected && show({ content: content(), box: on.getBoundingClientRect() }), AFTER); },
  onPointerLeave: () => show(null),
  onPointerDown: () => show(null),
  onFocus: (event: FocusEvent) => { if (event.currentTarget.matches(":focus-visible")) show({ content: content(), box: event.currentTarget.getBoundingClientRect() }); },
  onBlur: () => show(null),
});

/** Where the hints appear. Once in the page. */
export function HintLayer() {
  const [shown, setShown] = useState<Shown | null>(null);
  const card = useRef<HTMLDivElement>(null);
  const path = usePathname();

  useEffect(() => {
    show = (hint) => { clearTimeout(waiting); setShown(hint); };
    const hide = () => show(null);
    const key = (event: KeyboardEvent) => event.key === "Escape" && hide();
    addEventListener("scroll", hide, true);
    addEventListener("keydown", key);
    addEventListener("pointerdown", hide, true);
    return () => {
      removeEventListener("scroll", hide, true);
      removeEventListener("keydown", key);
      removeEventListener("pointerdown", hide, true);
    };
  }, []);
  useEffect(() => setShown(null), [path]);

  useLayoutEffect(() => {
    if (!shown) return;
    const { box } = shown;
    const { offsetWidth: wide, offsetHeight: high } = card.current!;
    const [w, h] = [document.documentElement.clientWidth, innerHeight];
    const beside = box.right + GAP + wide <= w ? box.right + GAP : box.left - GAP - wide;
    const fits = beside >= 0;
    const left = fits ? beside : Math.min(Math.max(GAP, box.left), w - wide - GAP);
    const top = fits ? box.top + box.height / 2 - high / 2 : box.bottom + GAP + high <= h ? box.bottom + GAP : box.top - GAP - high;
    card.current!.style.translate = `${left}px ${Math.max(GAP, Math.min(top, h - high - GAP))}px`;
  }, [shown]);

  return shown && <div ref={card} role="tooltip" className="panel pointer-events-none fixed top-0 left-0 z-40 w-68 leading-tight shadow-[0_.75rem_2rem_#000c]">{shown.content}</div>;
}
