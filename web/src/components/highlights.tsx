"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { MORE, TOP } from "@/data/features";
import { fillIn } from "@/lib/text";
import words from "#locale/features.json" with { type: "json" };
import { FeatureArt } from "./feature-art";
import { Icon } from "./icons";

const texts = words.highlights;

/** The best of the mod, one after the other: by finger, arrows or names, and by itself until somebody chooses. */
export function Highlights() {
  const [at, setAt] = useState(0);
  const [runs, setRuns] = useState(false);
  const box = useRef<HTMLDivElement>(null);
  const track = useRef<HTMLUListElement>(null);
  const chosen = useRef(false);

  // It goes on only while it is seen
  useEffect(() => {
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const seen = new IntersectionObserver(([e]) => setRuns(e.isIntersecting && !chosen.current), { threshold: 0.5 });
    seen.observe(box.current!);
    return () => seen.disconnect();
  }, []);

  function go(to: number) {
    (track.current!.children[(to + TOP.length) % TOP.length] as HTMLElement).scrollIntoView({
      behavior: matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth", block: "nearest", inline: "start",
    });
  }
  function choose(to: number) {
    stop();
    go(to);
  }
  function stop() {
    chosen.current = true;
    setRuns(false);
  }
  function moved() {
    const { scrollLeft, clientWidth } = track.current!;
    setAt(Math.round(Math.abs(scrollLeft) / clientWidth));
  }

  return (
    <div className="min-w-0">
      <section ref={box} className="best" aria-label={texts.top} onPointerDown={stop} onFocus={stop}
        onPointerEnter={(e) => e.pointerType === "mouse" && setRuns(false)} onPointerLeave={(e) => e.pointerType === "mouse" && setRuns(!chosen.current)}>
        <div className="best-stage @container">
          <ul ref={track} className="best-track" onScroll={moved}>
            {TOP.map((feature, i) => (
              <li key={feature.id} className="best-slide" inert={i !== at}>
                <FeatureArt of={feature} big />
                <div className="best-text">
                  <h2 className="carved gold text-3xl sm:text-4xl">{feature.title}</h2>
                  <p className="mt-1 max-w-[65ch] text-lg leading-snug">{feature.text}</p>
                  <Link href={`/features/#${feature.id}`} className="link inline-block min-h-11 py-2" aria-label={`${feature.title}: ${texts.about}`}>{texts.about}</Link>
                </div>
              </li>
            ))}
          </ul>
          <button type="button" className="best-arrow" aria-label={fillIn(words.view.backTo, { title: TOP[(at + TOP.length - 1) % TOP.length].title })} onClick={() => choose(at - 1)}><Icon name="back" className="size-6 rtl:-scale-x-100" /></button>
          <button type="button" className="best-arrow" aria-label={fillIn(words.view.nextTo, { title: TOP[(at + 1) % TOP.length].title })} onClick={() => choose(at + 1)}><Icon name="next" className="size-6 rtl:-scale-x-100" /></button>
        </div>
        <ul className="best-tabs">
          {TOP.map((feature, i) => (
            <li key={feature.id} className="relative">
              <button type="button" aria-label={feature.title} aria-current={i === at || undefined} onClick={() => choose(i)}><span>{feature.title}</span></button>
              {i === at && runs && <i key={feature.id} className="show-time" onAnimationEnd={() => go(at + 1)} />}
            </li>
          ))}
        </ul>
      </section>
      <h2 className="carved mt-4 mb-2 text-xl">{texts.more}</h2>
      <ul className="flex flex-wrap gap-2">
        {MORE.map(({ id, title }) => <li key={id}><Link href={`/features/#${id}`} className="choice">{title}</Link></li>)}
      </ul>
    </div>
  );
}
