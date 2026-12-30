"use client";

import { useState } from "react";
import { Pick } from "./pick";

const TREE = 300;
const NETS = 3;
const FED = 2; // a field takes that many
const FIELDS = [1, 2, 3];

interface Named {
  id: number;
  name: string;
}

interface Props {
  seeds: Named[];
  /** gives: how many items this bomb brings out of the rock. */
  bombs: (Named & { gives: number })[];
  dung: string;
}

type Field = { seed: number; planted: boolean; fed: number };

/** The mod's farm menu to try out. What it costs is as in the game; the harvest itself is luck there, so it isn't made up here. */
export function FarmMenu({ seeds, bombs, dung }: Props) {
  const [at, setAt] = useState("harvest");
  const [fields, setFields] = useState<Field[]>(FIELDS.map((_, i) => ({ seed: i, planted: i === 0, fed: 0 })));
  const [machines, setMachines] = useState({ tree: true, net: true, bomb: true });
  const [bomb, setBomb] = useState(0);
  const [report, setReport] = useState<string[] | null>(null);
  const [note, setNote] = useState("");
  const names = { tree: "Bug Tree", net: "Casting Machine", bomb: "Mining Bomb" };
  const costs = { tree: `${TREE}z`, net: `${NETS} Nets`, bomb: `1 ${bombs[bomb].name}` };

  const open = (row: string) => { setAt(row); setNote(""); setReport(null); };
  const set = (index: number, change: Partial<Field>) => setFields(fields.map((field, i) => (i === index ? { ...field, ...change } : field)));

  function harvest() {
    const on = (Object.keys(machines) as (keyof typeof machines)[]).filter((name) => machines[name]);
    setReport([
      "Ore, insects, mushrooms and honey that are ready", ...fields.flatMap((field, i) => (field.planted ? [`Crops of field ${i + 1}, if they have grown`] : [])),
      "A fish for every cast you have left", ...on.map((name) => `${names[name]}: ${name === "bomb" ? `${bombs[bomb].gives} items` : "its best result"}, for ${costs[name]}`),
    ]);
  }

  const index = FIELDS.findIndex((n) => at === `field ${n}`);
  const field = fields[index];
  const machine = (["tree", "net", "bomb"] as const).find((name) => name === at);
  return (
    <div className="grid gap-3 md:grid-cols-[18rem_1fr] md:items-start">
      <div className="panel">
        <h2 className="bar-title">Kokoto Farm</h2>
        <button type="button" className="row" aria-pressed={at === "harvest"} onClick={() => open("harvest")}>Harvest All</button>
        {FIELDS.map((n, i) => (
          <button key={n} type="button" className="row" aria-pressed={at === `field ${n}`} onClick={() => open(`field ${n}`)}>
            Field {n}<span className="ml-auto text-base text-dust">{fields[i].planted ? `${seeds[fields[i].seed].name}, growing` : "Empty"}</span>
          </button>
        ))}
        {(["tree", "net", "bomb"] as const).map((name) => (
          <button key={name} type="button" className="row" aria-pressed={at === name} onClick={() => open(name)}>
            {names[name]}<span className={`ml-auto ${machines[name] ? "text-jade" : "text-dust"}`}>{machines[name] ? "On" : "Off"}</span>
          </button>
        ))}
      </div>
      <div className="panel min-h-72">
        {at === "harvest" && (
          <>
            <h2 className="bar-title">{report ? "Farm Harvest" : "Harvest All"}</h2>
            <div className="p-3">
              {report ? (
                <><p className="text-note">Into your item box, with one press:</p><ul className="mt-2 list-disc pl-5">{report.map((line) => <li key={line}>{line}</li>)}</ul>
                  <p className="mt-3 text-dust">In the game, the report names every item, how many, and what you paid.</p></>
              ) : <p>Everything goes straight into your item box: ore, insects, mushrooms, honey, crops, fish, and the machines that are on.</p>}
              <button type="button" className="button mt-4" onClick={() => (report ? setReport(null) : harvest())}>{report ? "Back" : "Harvest"}</button>
            </div>
          </>
        )}
        {field && (
          <>
            <h2 className="bar-title">Field {index + 1}</h2>
            <div className="p-3">
              {field.planted ? <p><strong>{seeds[field.seed].name}</strong>: growing. It is ready after your next quest.</p> : (
                <Pick label="Seed" className="w-full" value={String(field.seed)} onChange={(i) => set(index, { seed: Number(i) })} options={seeds.map((seed, i) => ({ value: String(i), label: seed.name }))} />
              )}
              <p className="mt-2 text-dust">Fertilizer {field.fed}/{FED}, with {dung}</p>
              <div className="mt-4 flex flex-wrap gap-2">
                <button type="button" className="button" disabled={field.planted} onClick={() => { set(index, { planted: true }); setNote("Planted. It grows during your next quest."); }}>Plant</button>
                <button type="button" className="button quiet" disabled={field.fed === FED} onClick={() => { set(index, { fed: field.fed + 1 }); setNote("Fertilized."); }}>Fertilize</button>
                <button type="button" className="button quiet" onClick={() => { setFields(fields.map((f) => ({ ...f, planted: true, fed: FED }))); setNote("All fields are done."); }}>Both, all fields</button>
              </div>
              <p className="mt-3 min-h-7 text-note" role="status">{note}</p>
            </div>
          </>
        )}
        {machine && (
          <>
            <h2 className="bar-title">{names[machine]}</h2>
            <div className="p-3">
              <p>Costs {costs[machine]}. Part of Harvest All while it is on, and works once after each quest. If you can't pay, it is left out.</p>
              {machine === "bomb" && (
                <div className="mt-3">
                  <p className="text-dust">The mod takes the best bomb you have. If yours is:</p>
                  <div className="mt-1 flex flex-wrap gap-y-px">{bombs.map(({ id, name, gives }, i) => <button key={id} type="button" className="choice" aria-pressed={i === bomb} onClick={() => setBomb(i)}>{name}, {gives} items</button>)}</div>
                </div>
              )}
              <button type="button" className="button mt-4" onClick={() => setMachines({ ...machines, [machine]: !machines[machine] })}>{machines[machine] ? "Switch off" : "Switch on"}</button>
            </div>
          </>
        )}
      </div>
    </div>
  );
}
