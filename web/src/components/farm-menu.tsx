"use client";

import { useState } from "react";
import { Pick } from "./pick";
import words from "#locale/town.json" with { type: "json" };
import { fillIn } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.farmMenu;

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
  const names = { tree: texts.bugTree, net: texts.castingMachine, bomb: texts.miningBomb };
  const costs = { tree: `${TREE}z`, net: `${NETS} Nets`, bomb: `1 ${bombs[bomb].name}` };

  const open = (row: string) => { setAt(row); setNote(""); setReport(null); };
  const set = (index: number, change: Partial<Field>) => setFields(fields.map((field, i) => (i === index ? { ...field, ...change } : field)));

  function harvest() {
    const on = (Object.keys(machines) as (keyof typeof machines)[]).filter((name) => machines[name]);
    setReport([
      texts.oreInsectsMushroomsAndHoney, ...fields.flatMap((field, i) => (field.planted ? [fillIn(texts.cropsOfFieldNIf, { n: i + 1 })] : [])),
      texts.aFishForEveryCast, ...on.map((name) => fillIn(texts.namesMoreForCosts, { names: names[name], more: name === "bomb" ? fillIn(texts.givesItems, { gives: bombs[bomb].gives }) : texts.itsBestResult, costs: costs[name] })),
    ]);
  }

  const index = FIELDS.findIndex((n) => at === `field ${n}`);
  const field = fields[index];
  const machine = (["tree", "net", "bomb"] as const).find((name) => name === at);
  return (
    <div className="grid gap-3 md:grid-cols-[18rem_1fr] md:items-start">
      <div className="panel">
        <h2 className="bar-title">{texts.kokotoFarm}</h2>
        <button type="button" className="row" aria-pressed={at === "harvest"} onClick={() => open("harvest")}>{texts.harvestAll}</button>
        {FIELDS.map((n, i) => (
          <button key={n} type="button" className="row" aria-pressed={at === `field ${n}`} onClick={() => open(fillIn(texts.fieldN2, { n }))}>
            {fillIn(texts.fieldN, { n })}<span className="ml-auto text-base text-dust">{fields[i].planted ? fillIn(texts.nameGrowing, { name: seeds[fields[i].seed].name }) : texts.empty}</span>
          </button>
        ))}
        {(["tree", "net", "bomb"] as const).map((name) => (
          <button key={name} type="button" className="row" aria-pressed={at === name} onClick={() => open(name)}>
            {names[name]}<span className={`ml-auto ${machines[name] ? "text-jade" : "text-dust"}`}>{machines[name] ? texts.on : texts.off}</span>
          </button>
        ))}
      </div>
      <div className="panel min-h-72">
        {at === "harvest" && (
          <>
            <h2 className="bar-title">{report ? texts.farmHarvest : texts.harvestAll}</h2>
            <div className="p-3">
              {report ? (
                <><p className="text-note">{texts.intoYourItemBoxWith}</p><ul className="mt-2 list-disc pl-5">{report.map((line) => <li key={line}>{line}</li>)}</ul>
                  <p className="mt-3 text-dust">{texts.inTheGameTheReport}</p></>
              ) : <p>{texts.everythingGoesStraightIntoYour}</p>}
              <button type="button" className="button mt-4" onClick={() => (report ? setReport(null) : harvest())}>{report ? texts.back : texts.harvest}</button>
            </div>
          </>
        )}
        {field && (
          <>
            <h2 className="bar-title">{fillIn(texts.fieldN, { n: index + 1 })}</h2>
            <div className="p-3">
              {field.planted ? <p>{richText(texts.nameGrowingItIsReady, { strong: (inner) => <strong>{inner}</strong>, name: seeds[field.seed].name })}</p> : (
                <Pick label={texts.seed} className="w-full" value={String(field.seed)} onChange={(i) => set(index, { seed: Number(i) })} options={seeds.map((seed, i) => ({ value: String(i), label: seed.name }))} />
              )}
              <p className="mt-2 text-dust">{fillIn(texts.fertilizerFedFed2WithDung, { fed: field.fed, fed2: FED, dung })}</p>
              <div className="mt-4 flex flex-wrap gap-2">
                <button type="button" className="button" disabled={field.planted} onClick={() => { set(index, { planted: true }); setNote(texts.plantedItGrowsDuringYour); }}>{texts.plant}</button>
                <button type="button" className="button quiet" disabled={field.fed === FED} onClick={() => { set(index, { fed: field.fed + 1 }); setNote(texts.fertilized); }}>{texts.fertilize}</button>
                <button type="button" className="button quiet" onClick={() => { setFields(fields.map((f) => ({ ...f, planted: true, fed: FED }))); setNote(texts.allFieldsAreDone); }}>{texts.bothAllFields}</button>
              </div>
              <p className="mt-3 min-h-7 text-note" role="status">{note}</p>
            </div>
          </>
        )}
        {machine && (
          <>
            <h2 className="bar-title">{names[machine]}</h2>
            <div className="p-3">
              <p>{fillIn(texts.costsCostsPartOfHarvest, { costs: costs[machine] })}</p>
              {machine === "bomb" && (
                <div className="mt-3">
                  <p className="text-dust">{texts.theModTakesTheBest}</p>
                  <div className="mt-1 flex flex-wrap gap-y-px">{bombs.map(({ id, name, gives }, i) => <button key={id} type="button" className="choice" aria-pressed={i === bomb} onClick={() => setBomb(i)}>{fillIn(texts.nameGivesItems, { name, gives })}</button>)}</div>
                </div>
              )}
              <button type="button" className="button mt-4" onClick={() => setMachines({ ...machines, [machine]: !machines[machine] })}>{machines[machine] ? texts.switchOff : texts.switchOn}</button>
            </div>
          </>
        )}
      </div>
    </div>
  );
}
