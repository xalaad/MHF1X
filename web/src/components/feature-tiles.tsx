"use client";

import { useEffect, useState } from "react";
import { type Feature, FEATURES } from "@/data/features";
import { fillIn } from "@/lib/text";
import words from "#locale/features.json" with { type: "json" };
import { FeatureArt } from "./feature-art";
import { FeatureView, fly } from "./feature-view";

const texts = words.view;
const ALL = FEATURES.flatMap((g) => g.features);

const picture = ({ id }: Feature) => document.getElementById(id)?.querySelector(".art");

/** Every feature as a tile with its picture, by their kind. A tap opens it with all there is to know. */
export function FeatureTiles() {
  const [group, setGroup] = useState<string | null>(null);
  const [shown, setShown] = useState<Feature | null>(null);
  const groups = FEATURES.filter((g) => !group || g.id === group);

  // An address with a feature in it, as in the changelog, opens that feature
  useEffect(() => {
    const go = () => {
      const feature = ALL.find(({ id }) => `#${id}` === location.hash);
      if (!feature) return;
      setGroup(null);
      setShown(feature);
    };
    go();
    addEventListener("hashchange", go);
    return () => removeEventListener("hashchange", go);
  }, []);

  /** The address names what is open, so it can be shared. */
  function show(feature: Feature | null) {
    setShown(feature);
    history.replaceState(null, "", feature ? `#${feature.id}` : location.pathname);
  }

  return (
    <>
      <div className="scroll-row mb-4" role="group" aria-label={texts.kinds}>
        {[{ id: null, name: texts.all, features: ALL }, ...FEATURES].map(({ id, name, features }) => (
          <button key={name} type="button" className="choice shrink-0" aria-pressed={group === id} onClick={() => setGroup(id)}>{name} <span className="numbers font-normal opacity-75">{features.length}</span></button>
        ))}
      </div>
      {groups.map(({ id, name, features }) => (
        <section key={id} className="mb-6">
          <h2 className="carved mb-2 text-2xl">{name}</h2>
          <ul className="grid grid-cols-2 gap-2 sm:grid-cols-3 sm:gap-3 lg:grid-cols-4">
            {features.map((feature) => (
              <li key={feature.id} id={feature.id} className="scroll-mt-20">
                <button type="button" className="feature-tile" aria-label={fillIn(texts.open, { title: feature.title })} onClick={() => fly(() => show(feature), { from: picture(feature) })}>
                  <FeatureArt of={feature} />
                  <span className="block px-3 py-2 leading-tight"><strong className="block text-lg leading-tight">{feature.title}</strong><span className="text-base text-dust">{feature.short}</span></span>
                </button>
              </li>
            ))}
          </ul>
        </section>
      ))}
      <FeatureView features={groups.flatMap((g) => g.features)} shown={shown} onShow={show} small={picture} />
    </>
  );
}
