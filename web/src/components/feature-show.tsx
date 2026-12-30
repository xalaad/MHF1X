"use client";

import Link from "next/link";
import { type KeyboardEvent, useEffect, useRef, useState } from "react";
import { FEATURES } from "@/data/features";
import { FeatureArt } from "./feature-art";

const MOST = 5;
const GROUPS = FEATURES.map(({ name, features }) => ({
  name, count: features.length,
  // Captures say more than drawings
  features: [...features].sort((a, b) => Number("shot" in b.art) - Number("shot" in a.art)).slice(0, MOST),
}));

/** The best of every group of features: a tab for each, a big picture, and the next one by itself until somebody chooses. */
export function FeatureShow() {
  const [[group, at], setShown] = useState([0, 0]);
  const [runs, setRuns] = useState(false);
  const box = useRef<HTMLDivElement>(null);
  const tabs = useRef<HTMLDivElement>(null);
  const chosen = useRef(false);
  const { features, count, name } = GROUPS[group];
  const feature = features[at];

  // It goes on only while it is seen
  useEffect(() => {
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const seen = new IntersectionObserver(([e]) => setRuns(e.isIntersecting && !chosen.current), { threshold: 0.6 });
    seen.observe(box.current!);
    return () => seen.disconnect();
  }, []);

  function choose(group: number, at = 0) {
    chosen.current = true;
    setRuns(false);
    setShown([group, at]);
  }
  function next() {
    setShown(([g, i]) => (i + 1 < GROUPS[g].features.length ? [g, i + 1] : [(g + 1) % GROUPS.length, 0]));
  }
  function arrows(e: KeyboardEvent) {
    const by = e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0;
    if (!by) return;
    e.preventDefault();
    const to = (group + by + GROUPS.length) % GROUPS.length;
    choose(to);
    (tabs.current!.children[to] as HTMLElement).focus();
  }

  return (
    <div ref={box} className="show" onPointerEnter={(e) => e.pointerType === "mouse" && setRuns(false)} onPointerLeave={() => setRuns(!chosen.current)}>
      <div ref={tabs} role="tablist" aria-label="Kinds of features" className="show-tabs scroll-row" onKeyDown={arrows}>
        {GROUPS.map((g, i) => (
          <button key={g.name} type="button" role="tab" id={`show-${i}`} aria-selected={i === group} aria-controls="show" tabIndex={i === group ? 0 : -1} onClick={() => choose(i)}>
            {g.name}<span>{g.count}</span>
          </button>
        ))}
      </div>
      <div id="show" role="tabpanel" aria-labelledby={`show-${group}`} className="grid lg:grid-cols-[1.7fr_1fr]">
        <div key={feature.title} className="show-stage"><FeatureArt art={feature.art} /></div>
        <ul className="flex flex-col">
          {features.map((f, i) => (
            <li key={f.title} className={i === at ? "grow" : ""}>
              <button type="button" className="show-row" aria-expanded={i === at} onClick={() => choose(group, i)}>
                <strong>{f.title}</strong>{i !== at && <span className="truncate text-base text-dust max-sm:hidden">{f.short}</span>}
              </button>
              {i === at && (
                <div className="show-text">
                  <p>{f.text}</p>
                  {f.link && <Link href={f.link.href} className="link mt-1 inline-block py-2">{f.link.name}</Link>}
                </div>
              )}
              {i === at && runs && <i key={`${name} ${i}`} className="show-time" onAnimationEnd={next} />}
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
}
