"use client";

import Link from "next/link";
import { type CSSProperties, useEffect, useRef, useState } from "react";
import { TOP } from "@/data/features";
import { richText } from "@/lib/rich-text";
import { WHETSTONE } from "@/lib/site";
import { fillIn } from "@/lib/text";
import words from "#locale/features.json" with { type: "json" };
import { FeatureArt } from "./feature-art";
import { Icon } from "./icons";

const texts = words.highlights, view = words.view;
const SAID = texts.slides as Record<string, { title: string; text: string }>;
const SLIDES = TOP.map((feature, i) => ({ feature, ...SAID[feature.id], href: i ? `/features/#${feature.id}` : "/features/", more: i ? texts.about : texts.all }));
const FAR = 40; // pixels a finger has to move for the next one

/** The best of the mod, in pictures of the game. It goes on by itself, as the big view of a feature does, until somebody stops it. */
export function Highlights() {
  const [at, setAt] = useState(0);
  const [stopped, setStopped] = useState(false);
  const [held, setHeld] = useState(false);
  const [seen, setSeen] = useState(false);
  const box = useRef<HTMLElement>(null);
  const strip = useRef<HTMLUListElement>(null);
  const finger = useRef(0);

  // It goes on only while it is seen
  useEffect(() => {
    const look = new IntersectionObserver(([e]) => setSeen(e.isIntersecting), { threshold: 0.4 });
    look.observe(box.current!);
    return () => look.disconnect();
  }, []);

  // On a phone the strip is wider than the screen: what is shown stays in sight
  useEffect(() => {
    const row = strip.current!, one = row.children[at] as HTMLElement;
    row.scrollTo({ left: one.offsetLeft - (row.clientWidth - one.offsetWidth) / 2, behavior: "smooth" });
  }, [at]);

  const step = (by: number) => setAt((now) => (now + by + SLIDES.length) % SLIDES.length);
  const beside = (by: number) => SLIDES[(at + by + SLIDES.length) % SLIDES.length].title;
  function leave(x: number) {
    setHeld(false);
    const by = (x - finger.current) * (document.dir === "rtl" ? -1 : 1);
    if (Math.abs(by) > FAR) step(by < 0 ? 1 : -1);
  }

  return (
    <section ref={box} className="best" aria-label={texts.top} aria-roledescription="carousel"
      onPointerEnter={(e) => e.pointerType === "mouse" && setHeld(true)} onPointerLeave={(e) => e.pointerType === "mouse" && setHeld(false)}>
      <div className="best-stage" onTouchStart={(e) => { finger.current = e.touches[0].clientX; setHeld(true); }} onTouchEnd={(e) => leave(e.changedTouches[0].clientX)} onTouchCancel={() => setHeld(false)}>
        <ul className="best-pictures">
          {SLIDES.map(({ feature }, i) => <li key={feature.id} data-on={i === at || undefined}><FeatureArt of={feature} big /></li>)}
        </ul>
        <div className="best-side">
          <ul className="best-texts" aria-live={stopped ? "polite" : "off"}>
            {SLIDES.map(({ feature, title, text, href, more }, i) => {
              const Title = i ? "h2" : "h1";
              return (
                <li key={feature.id} data-on={i === at || undefined} inert={i !== at}>
                  <Title className={`carved gold best-title ${i ? "" : "best-name"}`}>{title}</Title>
                  <p className="best-text">{text}</p>
                  {!i && <p className="mt-2 text-dust">{richText(texts.inspired, { link: (inner) => <a href={WHETSTONE} className="link">{inner}</a> })}</p>}
                  <Link href={href} className="link inline-flex min-h-11 items-center text-lg">{more}</Link>
                </li>
              );
            })}
          </ul>
          <div className="best-keys">
            <button type="button" aria-label={fillIn(view.backTo, { title: beside(-1) })} onClick={() => step(-1)}><Icon name="back" className="size-6 rtl:-scale-x-100" /></button>
            <button type="button" aria-pressed={stopped} aria-label={stopped ? view.goOn : view.stop} title={stopped ? view.goOn : view.stop} onClick={() => setStopped(!stopped)}>
              <svg viewBox="0 0 24 24" fill="currentColor" className="size-6" aria-hidden="true"><path d={stopped ? "M7 4v16l13-8z" : "M6 4h4v16H6zM14 4h4v16h-4z"} /></svg>
            </button>
            <button type="button" aria-label={fillIn(view.nextTo, { title: beside(1) })} onClick={() => step(1)}><Icon name="next" className="size-6 rtl:-scale-x-100" /></button>
          </div>
        </div>
      </div>
      <div className="view-time" style={{ "--time": "8s" } as CSSProperties} aria-hidden="true"><i key={at} data-held={stopped || held || !seen || undefined} onAnimationEnd={() => step(1)} /></div>
      <ul ref={strip} className="best-strip">
        {SLIDES.map(({ feature, title }, i) => (
          <li key={feature.id}>
            <button type="button" className="gloss" aria-current={i === at || undefined} onClick={() => setAt(i)}><FeatureArt of={feature} /><span>{title}</span></button>
          </li>
        ))}
      </ul>
    </section>
  );
}
