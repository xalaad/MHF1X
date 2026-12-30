"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { type Feature, FEATURES } from "@/data/features";
import { FeatureArt } from "./feature-art";
import { Icon } from "./icons";

const slug = (title: string) => title.toLowerCase().replaceAll(/[^a-z0-9]+/g, "-").replaceAll(/^-|-$/g, "");

/** Every feature as a small tile with its picture. A tap shows it bigger, with all there is to know. */
export function FeatureTiles() {
  const [group, setGroup] = useState<string | null>(null);
  const [shown, setShown] = useState<Feature | null>(null);
  const dialog = useRef<HTMLDialogElement>(null);
  const features = FEATURES.filter((g) => !group || g.name === group).flatMap((g) => g.features);

  // An address with a feature in it, as in the changelog, opens that feature
  useEffect(() => {
    const go = () => {
      const feature = FEATURES.flatMap((g) => g.features).find(({ title }) => `#${slug(title)}` === location.hash);
      if (!feature) return;
      setGroup(null);
      setShown(feature);
      if (!dialog.current?.open) dialog.current?.showModal();
    };
    go();
    addEventListener("hashchange", go);
    return () => removeEventListener("hashchange", go);
  }, []);

  function step(by: number) {
    setShown(features[(features.indexOf(shown!) + by + features.length) % features.length]);
  }

  return (
    <>
      <div className="scroll-row mb-4" role="group" aria-label="Kind of feature">
        {[null, ...FEATURES.map((g) => g.name)].map((name) => (
          <button key={name ?? "all"} type="button" className="choice shrink-0" aria-pressed={group === name} onClick={() => setGroup(name)}>{name ?? "All"}</button>
        ))}
      </div>
      <ul className="grid grid-cols-2 gap-2 sm:grid-cols-3 lg:grid-cols-5">
        {features.map((feature) => (
          <li key={feature.title} id={slug(feature.title)} className="scroll-mt-20">
            <button type="button" className="block size-full border border-slate bg-weave text-left hover:border-note" onClick={() => { setShown(feature); dialog.current?.showModal(); }}>
              <FeatureArt art={feature.art} />
              <span className="block px-2 py-1.5 leading-tight"><strong className="block">{feature.title}</strong><span className="text-base text-dust">{feature.short}</span></span>
            </button>
          </li>
        ))}
      </ul>
      <dialog ref={dialog} aria-label={shown?.title} onClick={(e) => e.target === e.currentTarget && e.currentTarget.close()}
        className="sheet panel lg:m-auto! lg:inset-0! lg:h-fit! lg:w-[40rem]!">
        {shown && (
          <>
            <div className="flex items-center justify-between pl-3"><h2 className="carved text-2xl">{shown.title}</h2><button type="button" className="shut" onClick={() => dialog.current?.close()}>Close<Icon name="close" className="size-4" /></button></div>
            <FeatureArt art={shown.art} />
            <div className="p-3">
              <p className="text-base text-dust">{!("shot" in shown.art) ? "Drawn after the game, not a capture" : shown.art.shot.file.startsWith("mhx") ? "MHX, with made-up hunters" : "Captured in the game"}</p>
              <p className="mt-1 text-lg">{shown.text}</p>
              {shown.option && <p className="mt-2">In the MHF1X options: <strong className="text-note">{shown.option}</strong></p>}
              <div className="mt-4 flex gap-2">
                <button type="button" className="button quiet px-4!" aria-label="Previous feature" onClick={() => step(-1)}><Icon name="back" className="size-5" /></button>
                {shown.link && <Link className="button flex-1" href={shown.link.href}>{shown.link.name}</Link>}
                <button type="button" className="button quiet ml-auto px-4!" aria-label="Next feature" onClick={() => step(1)}><Icon name="next" className="size-5" /></button>
              </div>
            </div>
          </>
        )}
      </dialog>
    </>
  );
}
