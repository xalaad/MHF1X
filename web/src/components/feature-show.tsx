"use client";

import Link from "next/link";
import { type KeyboardEvent, useEffect, useRef, useState } from "react";
import { FEATURES } from "@/data/features";
import { artSource, FeatureArt } from "./feature-art";
import { Icon } from "./icons";

const GROUPS = FEATURES.map(({ name, features }) => ({
  name,
  // Real pictures first
  features: [...features].sort((a, b) => worth(a.art) - worth(b.art)),
}));

function worth(art: (typeof FEATURES)[number]["features"][number]["art"]) {
  return "shots" in art ? 0 : 1;
}

/** All features: a tab for each group, a whole picture, and the next one by itself until somebody chooses. */
export function FeatureShow() {
  const [[group, at], setShown] = useState([0, 0]);
  const [runs, setRuns] = useState(false);
  const box = useRef<HTMLDivElement>(null);
  const tabs = useRef<HTMLDivElement>(null);
  const full = useRef<HTMLDialogElement>(null);
  const chosen = useRef(false);
  const { features } = GROUPS[group];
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
  function enlarge() {
    choose(group, at);
    full.current!.showModal();
  }

  return (
    <div ref={box} className="show" onPointerEnter={(e) => e.pointerType === "mouse" && setRuns(false)} onPointerLeave={() => setRuns(!chosen.current)}>
      <div ref={tabs} role="tablist" aria-label="Kinds of features" className="show-tabs scroll-row" onKeyDown={arrows}>
        {GROUPS.map((g, i) => (
          <button key={g.name} type="button" role="tab" id={`show-${i}`} aria-selected={i === group} aria-controls="show" tabIndex={i === group ? 0 : -1} onClick={() => choose(i)}>
            {g.name}<span>{g.features.length}</span>
          </button>
        ))}
      </div>
      <div id="show" role="tabpanel" aria-labelledby={`show-${group}`} className="grid lg:grid-cols-[minmax(0,2.3fr)_minmax(0,1fr)]">
        <div className="min-w-0">
          <button key={feature.title} type="button" className="show-stage" aria-label={`${feature.title}: show the picture bigger`} onClick={enlarge}>
            <FeatureArt art={feature.art} big />
            <span className="show-big"><Icon name="plus" className="size-5" /></span>
          </button>
          <div key={`${feature.title} text`} className="show-text">
            <h3 className="carved text-2xl">{feature.title}</h3>
            <p className="mt-1 max-w-[75ch]">{feature.text}</p>
            <p className="mt-2 flex flex-wrap items-center gap-x-6 text-base text-dust">
              {feature.link && <Link href={feature.link.href} className="link py-2 text-lg">{feature.link.name}</Link>}
              {feature.option && <span>In the options: <strong className="text-note">{feature.option}</strong></span>}
              <span>{artSource(feature.art)}</span>
            </p>
          </div>
        </div>
        <ul className="show-list">
          {features.map((f, i) => (
            <li key={f.title}>
              <button type="button" className="show-row" aria-pressed={i === at} onClick={() => choose(group, i)}>
                <strong>{f.title}</strong><span>{f.short}</span>
              </button>
              {i === at && runs && <i key={`${group} ${i}`} className="show-time" onAnimationEnd={next} />}
            </li>
          ))}
        </ul>
      </div>
      <dialog ref={full} className="show-full" aria-label={feature.title} onClick={() => full.current!.close()}>
        <FeatureArt art={feature.art} big />
        <button type="button" className="shut">Close<Icon name="close" className="size-4" /></button>
      </dialog>
    </div>
  );
}
