"use client";

import Link from "next/link";
import { type Outfit, skillOf } from "@/lib/armor";
import { money, PART_ORDER, PARTS, signed } from "@/lib/labels";
import type { Cost, Gender, ItemName, Need, Piece, Tree } from "@/lib/types";
import { lookOf } from "./armor-builder";
import { Costs, NeedList } from "./costs";
import { GearPicture } from "./picture";
import { PlanButton } from "./plan-button";

export type Items = Map<number, ItemName>;

export const needsOf = (pieces: Piece[], items: Items): Need[] => {
  const total = new Map<number, number>();
  for (const [item, count] of pieces.flatMap((piece) => piece.needs)) total.set(item, (total.get(item) ?? 0) + count);
  return [...total].map(([item, count]) => [item, count, items.get(item)!.name]);
};
export const costsOf = (pieces: Piece[], items: Items): Cost[] =>
  needsOf(pieces, items).map(([item, count]) => ({ item: items.get(item)!, count })).sort((a, b) => b.item.rarity - a.item.rarity);

/** The piece one wears, with its materials to click. */
export function PieceCard({ piece, gender, trees, items }: { piece: Piece; gender: Gender; trees: Tree[]; items: Items }) {
  return (
    <section aria-label={piece.name} className={`rarity-${piece.rarity} hook my-2 p-2.5`}>
      <div className="flex items-start gap-3">
        <GearPicture src={lookOf(piece, gender)} icon={piece.part} rarity={piece.rarity} size={64} />
        <div className="min-w-0 flex-1 leading-tight">
          <p className="flex justify-between gap-2"><Link href={`/armor/${piece.slug}/`} className="link text-lg font-bold">{piece.name}</Link><strong className="numbers text-lg text-note">{piece.defense}</strong></p>
          <p className="numbers flex flex-wrap gap-x-3 text-base text-dust">
            {piece.skills.map(([id, points]) => <span key={id} className={points < 0 ? "text-most" : "text-jade"}>{trees.find((tree) => tree.id === id)?.name} {signed(points)}</span>)}
          </p>
        </div>
      </div>
      {piece.needs.length ? (
        <div className="mt-2 grid items-end gap-x-4 gap-y-2 sm:grid-cols-[1fr_auto]">
          <Costs costs={costsOf([piece], items)} />
          <PlanButton goal={{ key: `piece ${piece.id}`, name: piece.name, note: PARTS[piece.part], path: `/armor/${piece.slug}/`, picture: lookOf(piece, gender), needs: piece.needs.map(([id, count]) => ({ id, count })) }} />
        </div>
      ) : <p className="mt-2 text-base text-dust">The smith doesn't make it.</p>}
    </section>
  );
}

/** For the mouse: what one piece, or a whole set, is made of. */
export function PiecesHint({ name, pieces, trees, items }: { name: string; pieces: Piece[]; trees: Tree[]; items: Items }) {
  const [piece, ...others] = pieces;
  const points = others.length ? [] : piece.skills;
  return (
    <>
      <p className="px-2 pt-1 text-lg font-bold">{name}</p>
      {points.length > 0 && <p className="numbers flex flex-wrap gap-x-3 px-2 text-base">{points.map(([id, n]) => {
        const tree = trees.find((t) => t.id === id)!;
        return <span key={id} className={n < 0 ? "text-most" : "text-jade"}>{skillOf(tree, n) ?? tree.name} {signed(n)}</span>;
      })}</p>}
      <p className="bar-title my-2 text-base">{others.length ? `All ${pieces.length} pieces need` : "It needs"}</p>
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
      <summary className="bar-title">Materials for all, {money(pieces.reduce((sum, p) => sum + p.forge, 0))}</summary>
      <Costs costs={costsOf(pieces, items)} className="px-2" />
    </details>
  );
}
