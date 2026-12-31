"use client";

import Link from "next/link";
import { useParams } from "next/navigation";
import { type ReactNode, useEffect, useMemo, useRef, useState } from "react";
import type { WeaponLine } from "@/lib/data/gear";
import { capital, CLASSES, term } from "@/lib/labels";
import { weaponPath, weaponPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import { families, layTree, wayBack } from "@/lib/tree";
import { useDrag } from "@/lib/use-drag";
import { Pick } from "./pick";
import { ElementMark } from "./element-mark";
import { Find } from "./find";
import { NeedList } from "./costs";
import { hint } from "./hint";
import { SHARPNESS, SharpnessBar, Special } from "./weapon-parts";
import words from "#locale/weapons.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.weaponHall;

const SORTS = { tree: texts.upgrades, attack: texts.attack, sharp: texts.sharpness, rarity: texts.rarity };
const [STEP_X, STEP_Y, WIDE, HIGH] = [78, 74, 64, 66]; // px, of the board

/** Best colour first, then how much of it there is. */
const sharpnessOf = ({ sharpness }: WeaponLine) => {
  const best = sharpness?.findLastIndex((n) => n > 0) ?? -1;
  return best * 1000 + (sharpness?.[best] ?? 0);
};

/** What there is to know about a weapon at a glance. */
export function WeaponHint({ weapon }: { weapon: WeaponLine }) {
  return (
    <>
      <p className={`rarity-${weapon.rarity} px-2 pt-1 text-lg font-bold text-(--rarity)`}>{weapon.name}</p>
      <p className="numbers flex flex-wrap gap-x-3 px-2"><span>{fillIn(texts.attackShownAttack, { shown_attack: weapon.shown_attack })}</span><Special values={weapon.special} /></p>
      {weapon.sharpness && <div className="px-2 pt-1"><SharpnessBar values={weapon.sharpness} plus={weapon.sharpness_plus} className="h-3" /></div>}
      <p className="bar-title my-2 text-base">{weapon.forged ? texts.toForgeIt : texts.toUpgradeToIt}</p>
      <NeedList needs={weapon.needs} price={weapon.price} />
    </>
  );
}

/**
 * All weapons of a class on one board: small pictures, joined by their upgrades. The mouse shows what each is and needs.
 * Beside a chosen weapon they are a belt, in the order of the board.
 */
export function WeaponHall({ weapons, name, children }: { weapons: WeaponLine[]; name: string; children: ReactNode }) {
  const chosen = useParams<{ weapon?: string }>().weapon;
  const grows = weapons.some((w) => w.into.length);
  const [sort, setSort] = useState<keyof typeof SORTS>("tree");
  const [kind, setKind] = useState("");
  const [text, setText] = useState("");
  const kinds = [...new Set(weapons.flatMap((w) => Object.keys(w.special)))].sort();
  const fits = (w: WeaponLine) => (!kind || (kind === "none" ? !Object.keys(w.special).length : kind in w.special)) && w.name.toLowerCase().includes(text.trim().toLowerCase());
  const found = weapons.filter(fits);
  if (sort === "attack") found.sort((a, b) => b.shown_attack - a.shown_attack);
  if (sort === "rarity") found.sort((a, b) => b.rarity - a.rarity || b.shown_attack - a.shown_attack);
  if (sort === "sharp") found.sort((a, b) => sharpnessOf(b) - sharpnessOf(a));

  if (chosen) return <><Belt weapons={found.some((w) => w.slug === chosen) ? found : weapons} chosen={chosen} />{children}</>;
  return (
    <>
      {children}
      <div className="mb-3 flex flex-wrap items-center gap-2">
        <div className="flex" role="group" aria-label={texts.order}>
          {Object.entries(SORTS).filter(([key]) => (key !== "sharp" || weapons[0].sharpness) && (key !== "tree" || grows)).map(([key, label], i) => (
            <button key={key} type="button" className="choice px-3!" aria-pressed={sort === key || (!grows && sort === "tree" && !i)} onClick={() => setSort(key as keyof typeof SORTS)}>{label}</button>
          ))}
        </div>
        <Find label={texts.findAWeapon} value={text} onChange={setText} placeholder={texts.name} className="min-w-32 max-w-52 flex-1" />
        {kinds.length > 0 && (
          <Pick label={texts.elementOrAilment} className="w-44" value={kind} onChange={setKind} options={[{ value: "", label: texts.anyElement }, ...kinds.map((k) => ({ value: k, label: capital(term(k)), mark: <ElementMark name={k} /> })), { value: "none", label: texts.noElement }]} />
        )}
        <p className="text-base text-dust" role="status">{countOf(texts.nWeapons, found.length)}</p>
      </div>
      <Legend sharp={!!weapons[0].sharpness} />
      {sort === "tree" && grows ? <Board weapons={weapons} fits={fits} /> : (
        <ul className="flex flex-wrap gap-2">
          {found.map((w) => <li key={w.id} style={{ width: WIDE + 8, height: HIGH + 6 }}><Knot weapon={w} /></li>)}
        </ul>
      )}
      {!found.length && <p className="py-4">{fillIn(texts.noNameFits, { name: name.toLowerCase() })}{" "}<button type="button" className="link min-h-11" onClick={() => { setKind(""); setText(""); }}>{texts.showAll}</button></p>}
    </>
  );
}

/** What the signs on a weapon's tile mean. */
const Legend = ({ sharp }: { sharp: boolean }) => (
  <ul className="mb-3 flex flex-wrap items-center gap-x-4 gap-y-1 text-base text-dust">
    <li className="flex items-center gap-1">{texts.rarity}{" "}{[2, 3, 4, 5, 6, 7].map((n) => <span key={n} className={`rarity-${n} numbers grid size-6 place-items-center bg-(--rarity) text-sm font-bold text-[#1c1208]`}>{n}</span>)}</li>
    <li className="flex items-center gap-1.5"><span className="relative size-4 bg-leather"><span className="knot-forge" /></span>{texts.canBeForged}</li>
    {sharp && <li className="flex items-center gap-1.5"><span className="h-1 w-6" style={{ background: SHARPNESS[3] }} />{texts.bestSharpness}</li>}
  </ul>
);

function Knot({ weapon, className = "", onOver }: { weapon: WeaponLine; className?: string; onOver?: (id: number | null) => void }) {
  const card = hint(() => <WeaponHint weapon={weapon} />);
  const mark = Object.keys(weapon.special)[0];
  const edge = weapon.sharpness?.findLastIndex((n) => n > 0) ?? -1;
  return (
    <Link href={weaponPath(weapon)} prefetch={false} aria-label={weapon.name} className={`knot rarity-${weapon.rarity} relative h-full ${className}`} {...card}
      onPointerEnter={(event) => { card.onPointerEnter(event); onOver?.(weapon.id); }} onPointerLeave={() => { card.onPointerLeave(); onOver?.(null); }}>
      <img src={asset(weaponPicture(weapon.model))} alt="" width={144} height={144} loading="lazy" draggable={false} className="size-11 self-center" />
      {weapon.forged && <span className="knot-forge" />}
      {mark && <span className="knot-mark"><ElementMark name={mark} /></span>}
      <span className="w-full">
        {edge >= 0 && <span className="knot-edge" style={{ background: SHARPNESS[edge] }} />}
        <span className="knot-line"><span className="numbers text-sm leading-none font-bold">{weapon.shown_attack}</span><span className="numbers text-xs leading-none text-(--rarity)">R{weapon.rarity}</span></span>
      </span>
    </Link>
  );
}

function Board({ weapons, fits }: { weapons: WeaponLine[]; fits: (weapon: WeaponLine) => boolean }) {
  const [over, setOver] = useState<number | null>(null);
  const trees = useMemo(() => families(weapons).map((list) => ({ list, ...layTree(list) })).sort((a, b) => b.rows * b.columns - a.rows * a.columns), [weapons]);
  return (
    // Floats, so that small families fill the room beside the big ones
    <div className="flow-root">
      {trees.map(({ list, places, edges, columns, rows }) => {
        const way = over !== null && places.has(over) ? wayBack(over, edges) : new Set<number>();
        const line = ([from, to]: [number, number]) => {
          const [a, b] = [places.get(from)!, places.get(to)!];
          return `M${a.column * STEP_X + WIDE} ${a.row * STEP_Y + HIGH / 2}H${b.column * STEP_X - (STEP_X - WIDE) / 2}V${b.row * STEP_Y + HIGH / 2}H${b.column * STEP_X}`;
        };
        const [width, height] = [(columns - 1) * STEP_X + WIDE, (rows - 1) * STEP_Y + HIGH];
        return (
          <div key={list[0].id} className="float-left mr-3 mb-2 max-w-full overflow-x-auto p-0.5">
            <div className="relative" style={{ width, height }}>
              <svg width={width} height={height} className="absolute inset-0" fill="none" aria-hidden="true">
                {[...edges].sort((a, b) => Number(way.has(a[1])) - Number(way.has(b[1]))).map((edge) => {
                  const bright = way.has(edge[0]) && way.has(edge[1]);
                  return <path key={edge.join()} d={line(edge)} stroke={bright ? "var(--color-note)" : "#6d8c7d"} strokeWidth={bright ? 3 : 2} />;
                })}
              </svg>
              <ul>
                {list.map((w) => {
                  const { column, row } = places.get(w.id)!;
                  return (
                    <li key={w.id} className="absolute" style={{ left: column * STEP_X, top: row * STEP_Y, width: WIDE, height: HIGH }}>
                      <Knot weapon={w} onOver={setOver} className={`${way.has(w.id) ? "lit-way" : ""} ${fits(w) ? "" : "off"}`} />
                    </li>
                  );
                })}
              </ul>
            </div>
          </div>
        );
      })}
    </div>
  );
}

/** The weapons in one line, the chosen one in the middle. */
function Belt({ weapons, chosen }: { weapons: WeaponLine[]; chosen: string }) {
  const box = useRef<HTMLElement>(null);
  const first = useRef(true);
  const drag = useDrag(box);
  useEffect(() => {
    const here = box.current?.querySelector<HTMLElement>("[aria-current]");
    if (here) box.current!.scrollTo({ left: here.offsetLeft - (box.current!.clientWidth - here.offsetWidth) / 2, behavior: first.current ? "instant" : "smooth" });
    first.current = false;
  }, [chosen]);
  return (
    <nav ref={box} {...drag} aria-label={texts.otherWeaponsOfTheClass} className="scroll-row relative mt-2 select-none [scrollbar-width:none]">
      {weapons.map((w) => (
        <Link key={w.id} href={weaponPath(w)} prefetch={false} draggable={false} aria-label={w.name} aria-current={w.slug === chosen ? "page" : undefined} {...hint(() => <WeaponHint weapon={w} />)}
          className={`rarity-${w.rarity} hook group w-12 shrink-0 opacity-70 hover:opacity-100 aria-[current]:opacity-100`}>
          <img src={asset(weaponPicture(w.model))} alt="" width={144} height={144} draggable={false} loading="lazy" className="w-full" />
        </Link>
      ))}
    </nav>
  );
}

export function ClassMenu({ chosen }: { chosen: string }) {
  return (
    <nav aria-label={texts.weaponClass} className="scroll-row pt-2">
      {CLASSES.map(({ name, slug }) => (
        <Link key={slug} href={`/weapons/${slug}/`} aria-current={slug === chosen ? "page" : undefined} className="choice flex shrink-0 items-center">{term(name)}</Link>
      ))}
    </nav>
  );
}
