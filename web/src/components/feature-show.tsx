"use client";

import Link from "next/link";
import { type KeyboardEvent, useEffect, useRef, useState } from "react";
import { type Feature, FEATURES, TOP } from "@/data/features";
import { richText } from "@/lib/rich-text";
import { fillIn } from "@/lib/text";
import words from "#locale/features.json" with { type: "json" };
import { artSource, FeatureArt } from "./feature-art";
import { FeatureView, fly } from "./feature-view";
import { Icon } from "./icons";

const texts = words.view;

/** What is at the top of the page already is not here again. */
const GROUPS = FEATURES.filter(({ id }) => id !== "sos").map(({ id, name, features }) => ({
  id, name,
  // Real pictures first
  features: features.filter((feature) => !TOP.includes(feature)).sort((a, b) => worth(a.art) - worth(b.art)),
}));

function worth(art: Feature["art"]) {
  return "shots" in art ? 0 : 1;
}

const ALL = GROUPS.flatMap((g) => g.features);

/** The other features: a tab for each group, a whole picture, and the next one by itself until somebody chooses. */
export function FeatureShow() {
  const [[group, at], setShown] = useState([0, 0]);
  const [runs, setRuns] = useState(false);
  const box = useRef<HTMLDivElement>(null);
  const tabs = useRef<HTMLDivElement>(null);
  const stage = useRef<HTMLButtonElement>(null);
  const [open, setOpen] = useState<Feature | null>(null);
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
  const small = () => stage.current?.querySelector(".art");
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
  /** What is open in the big view is chosen here too. */
  function show(feature: Feature | null) {
    setOpen(feature);
    if (!feature) return;
    const group = GROUPS.findIndex((g) => g.features.includes(feature));
    choose(group, GROUPS[group].features.indexOf(feature));
  }

  return (
    <div ref={box} className="show" onPointerEnter={(e) => e.pointerType === "mouse" && setRuns(false)} onPointerLeave={() => setRuns(!chosen.current)}>
      <div ref={tabs} role="tablist" aria-label={texts.kinds} className="show-tabs scroll-row" onKeyDown={arrows}>
        {GROUPS.map((g, i) => (
          <button key={g.id} type="button" role="tab" id={`show-${i}`} aria-selected={i === group} aria-controls="show" tabIndex={i === group ? 0 : -1} onClick={() => choose(i)}>
            {g.name}<span>{g.features.length}</span>
          </button>
        ))}
      </div>
      <div id="show" role="tabpanel" aria-labelledby={`show-${group}`} className="grid lg:grid-cols-[minmax(0,2.3fr)_minmax(0,1fr)]">
        <div className="min-w-0">
          <button key={feature.id} ref={stage} type="button" className="show-stage" aria-label={fillIn(texts.open, { title: feature.title })} onClick={() => fly(() => show(feature), { from: small() })}>
            <FeatureArt of={feature} big />
            <span className="show-big"><Icon name="plus" className="size-5" /></span>
          </button>
          <div key={`${feature.id} text`} className="show-text">
            <h3 className="carved text-2xl">{feature.title}</h3>
            <p className="mt-1 max-w-[75ch]">{feature.text}</p>
            <p className="mt-2 flex flex-wrap items-center gap-x-6 text-base text-dust">
              {feature.href && <Link href={feature.href} className="link py-2 text-lg">{feature.link}</Link>}
              {feature.option && <span>{richText(texts.option, { strong: (inner) => <strong className="text-note">{inner}</strong>, option: feature.option })}</span>}
              <span>{artSource(feature)}</span>
            </p>
          </div>
        </div>
        <ul className="show-list">
          {features.map((f, i) => (
            <li key={f.id}>
              <button type="button" className="show-row gloss" aria-pressed={i === at} onClick={() => choose(group, i)}>
                <FeatureArt of={f} /><span><strong>{f.title}</strong><small>{f.short}</small></span>
              </button>
              {i === at && runs && <i key={`${group} ${i}`} className="show-time" onAnimationEnd={next} />}
            </li>
          ))}
        </ul>
      </div>
      <FeatureView features={ALL} shown={open} onShow={show} small={small} />
    </div>
  );
}
