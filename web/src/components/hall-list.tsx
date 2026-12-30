"use client";

import { useState } from "react";
import { plural } from "@/lib/labels";

const HALLS = "ABCDEFGHIJ".split("");
const MOST = 10;
const EXAMPLE: Record<string, string[]> = { B: ["Hunter 1", "Hunter 2", "Hunter 3", "Hunter 4"], D: ["Hunter 5"], G: Array.from({ length: MOST }, (_, i) => `Hunter ${i + 6}`) };

/** The mod's list of online halls, with made-up hunters. */
export function HallList() {
  const [hall, setHall] = useState("B");
  const inside = EXAMPLE[hall] ?? [];
  return (
    <div className="panel max-w-3xl">
      <h2 className="bar-title flex justify-between"><span>Online Gathering Hall</span><span className="font-normal">Example, with made-up hunters</span></h2>
      <div className="grid sm:grid-cols-2">
        <div role="group" aria-label="Halls" className="sm:border-r sm:border-slate">
          {HALLS.map((name) => {
            const count = EXAMPLE[name]?.length ?? 0;
            return (
              <button key={name} type="button" className="row" aria-pressed={name === hall} onClick={() => setHall(name)}>
                Gathering Hall {name}<span className={`numbers ml-auto ${count === MOST ? "text-most" : count ? "text-note" : "text-dust"}`}>{count === MOST ? "Full" : plural(count, "hunter")}</span>
              </button>
            );
          })}
        </div>
        <div className="p-3" aria-live="polite">
          <h3 className="font-bold text-note">Gathering Hall {hall}</h3>
          {inside.length ? <ul>{inside.map((name) => <li key={name} className="border-b border-weave-light py-1">{name}</li>)}</ul> : <p className="text-dust">Empty</p>}
          <p className="mt-3 text-base text-dust">{inside.length === MOST ? "A hall takes 10 hunters. Choose another." : "Cross joins, triangle searches again."}</p>
        </div>
      </div>
    </div>
  );
}
