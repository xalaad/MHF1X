"use client";

import Link from "next/link";
import { type Outfit, rarityOf, skillOf, stageOfAll } from "@/lib/armor";
import { ELEMENTS, money, PART_ORDER, PARTS, signed, STAGES, term } from "@/lib/labels";
import type { Cost, Gender, ItemName, Need, Piece, Tree } from "@/lib/types";
import { lookOf } from "./armor-builder";
import { Costs, NeedList } from "./costs";
import { ElementMark } from "./element-mark";
import { PlanButton } from "./plan-button";
import { RarityMark } from "./rarity";
import words from "#locale/armor.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.pieceCard;

export type Items = Map<number, ItemName>;

export const needsOf = (pieces: Piece[], items: Items): Need[] => {
  const total = new Map<number, number>();
  for (const [item, count] of pieces.flatMap((piece) => piece.needs)) total.set(item, (total.get(item) ?? 0) + count);
  return [...total].map(([item, count]) => [item, count, items.get(item)!.name]);
};
export const costsOf = (pieces: Piece[], items: Items): Cost[] =>
  needsOf(pieces, items).map(([item, count]) => ({ item: items.get(item)!, count })).sort((a, b) => b.item.rarity - a.item.rarity);

/** Who can wear it, and from when on the smith can make it. */
export function Facts({ pieces }: { pieces: Piece[] }) {
  const stage = stageOfAll(pieces);
  const both = pieces.every((p) => p.blademaster && p.gunner);
  return <>{both ? texts.blademasterAndGunner : pieces.every((p) => p.blademaster) ? texts.blademaster : texts.gunner}{stage === null ? texts.notAllFromTheSmith : fillIn(texts.materialsStages, { stages: STAGES[stage] })}</>;
}

/** The four resistances in their colours. */
export function Resistances({ of }: { of: number[] }) {
  return <>{ELEMENTS.map((name, i) => (
    <span key={name} className={`inline-flex items-center gap-0.5 ${of[i] ? "" : "opacity-50"}`} title={fillIn(texts.nameResistance, { name: term(name) })}><ElementMark name={name.toLowerCase()} /><span className="sr-only">{term(name)} </span>{of[i] ? signed(of[i]) : 0}</span>
  ))}</>;
}

/** What one piece needs, opened under its line in the list. */
export function PieceNeeds({ piece, gender, items }: { piece: Piece; gender: Gender; items: Items }) {
  return (
    <div id={`needs-${piece.id}`} className={`hook rarity-${piece.rarity} px-3 py-2`}>
      <p className="mb-2 text-base text-dust"><Facts pieces={[piece]} /></p>
      {piece.needs.length ? <Costs costs={costsOf([piece], items)} /> : <p className="text-dust">{texts.theSmithDoesntMakeIt}</p>}
      <div className="mt-2 flex flex-wrap items-center justify-between gap-2">
        <Link href={`/armor/${piece.slug}/`} className="link min-h-11 content-center">{texts.allAboutIt}</Link>
        {piece.needs.length > 0 && <PlanButton goal={{ key: `piece ${piece.id}`, name: piece.name, note: PARTS[piece.part], path: `/armor/${piece.slug}/`, picture: lookOf(piece, gender), needs: piece.needs.map(([id, count]) => ({ id, count })) }} />}
      </div>
    </div>
  );
}

/** For the mouse: what one piece, or a whole set, is made of. */
export function PiecesHint({ name, pieces, trees, items }: { name: string; pieces: Piece[]; trees: Tree[]; items: Items }) {
  const [piece, ...others] = pieces;
  const points = others.length ? [] : piece.skills;
  return (
    <>
      <p className={`rarity-${rarityOf(pieces)} worn-title flex items-center justify-between gap-3 text-lg font-bold`}>{name}<RarityMark rarity={rarityOf(pieces)} /></p>
      <p className="numbers flex flex-wrap gap-x-3 px-2 pt-1 text-base"><strong className="text-note">{fillIn(texts.defenseReduce, { reduce: pieces.reduce((sum, p) => sum + p.defense, 0) })}</strong><Resistances of={[0, 1, 2, 3].map((i) => pieces.reduce((sum, p) => sum + p.resistance[i], 0))} /></p>
      <p className="px-2 text-base text-dust"><Facts pieces={pieces} /></p>
      {points.length > 0 && <p className="numbers flex flex-wrap gap-x-3 px-2 text-base">{points.map(([id, n]) => {
        const tree = trees.find((t) => t.id === id)!;
        return <span key={id} className={n < 0 ? "text-most" : "text-jade"}>{skillOf(tree, n) ?? tree.name} {signed(n)}</span>;
      })}</p>}
      <p className="bar-title my-2 text-base">{others.length ? fillIn(texts.allNPiecesNeed, { n: pieces.length }) : texts.itNeeds}</p>
      <NeedList needs={needsOf(pieces, items)} price={pieces.reduce((sum, p) => sum + (p.needs.length ? p.forge : 0), 0)} />
    </>
  );
}

export const wornOf = (outfit: Outfit) => PART_ORDER.flatMap((part) => outfit[part] ?? []);

/** All that the outfit is made of, for those who want the whole of it. */
export function OutfitNeeds({ outfit, items }: { outfit: Outfit; items: Items }) {
  const pieces = wornOf(outfit).filter((piece) => piece.needs.length);
  if (!pieces.length) return null;
  return (
    <details className="mt-2" open>
      <summary className="bar-title">{fillIn(texts.materialsForAllPrice, { price: money(pieces.reduce((sum, p) => sum + p.forge, 0)) })}</summary>
      <Costs costs={costsOf(pieces, items)} className="px-2" />
    </details>
  );
}
