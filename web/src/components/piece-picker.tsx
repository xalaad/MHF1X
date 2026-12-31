"use client";

import { useDeferredValue, useEffect, useMemo, useRef, useState } from "react";
import { addUp, fits, type Found, goodSkills, type Outfit, pointsFor, rarityOf, skillKey, stageOfAll, TORSO_INC, type Way, type Wish } from "@/lib/armor";
import type { ArmorSet } from "@/lib/data/gear";
import { PART_ORDER, PARTS, signed, STAGES } from "@/lib/labels";
import { setPicture } from "@/lib/paths";
import { asset } from "@/lib/site";
import type { Gender, Hunter, Part, Piece, Tree } from "@/lib/types";
import { Find } from "./find";
import { lookOf } from "./armor-builder";
import { hint } from "./hint";
import { Icon } from "./icons";
import { Pick } from "./pick";
import { type Items, PieceNeeds, PiecesHint, Resistances } from "./piece-card";
import { GearPicture } from "./picture";
import { RarityFilter, RarityMark } from "./rarity";
import words from "#locale/armor.json" with { type: "json" };
import { countOf, fillIn, number } from "@/lib/text";

const texts = words.piecePicker;

const LIST = "max-h-[60dvh] min-h-0 flex-1 overflow-y-auto overscroll-contain lg:max-h-none";
const MIXES = 8;
const SORTS = { defense: texts.defense, rarity: texts.rarity, name: texts.name };
const SET_SORTS = { game: texts.asInTheGame, defense: texts.strongest, rarity: texts.rarest };

interface Props {
  part: Part;
  pieces: Piece[];
  trees: Tree[];
  items: Items;
  gender: Gender;
  outfit: Outfit;
  onChoose: (piece: Piece) => void;
  onPart: (part: Part) => void;
}

/** All pieces for one part of the body. Choosing one puts it on at once. */
export function PiecePicker({ part, pieces, trees, items, gender, outfit, onChoose, onPart }: Props) {
  const [text, setText] = useState("");
  const [sort, setSort] = useState<keyof typeof SORTS>("defense");
  const [rarity, setRarity] = useState<number | null>(null);
  const wanted = useDeferredValue(text).trim().toLowerCase();
  const names = useMemo(() => new Map(trees.map((tree) => [tree.id, tree.name])), [trees]);
  const worn = outfit[part];
  const [open, setOpen] = useState<number | null>(null); // whose materials are shown in the list
  const list = useRef<HTMLUListElement>(null);
  // The list starts at what is worn
  useEffect(() => {
    const row = list.current!.querySelector<HTMLElement>("[data-worn]");
    if (row) list.current!.scrollTo({ top: row.offsetTop - (list.current!.clientHeight - row.offsetHeight) / 2, behavior: "instant" });
  }, []);
  const here = pieces.filter((piece) => piece.part === part);
  const found = here.filter((piece) => (!rarity || piece.rarity === rarity) && (!wanted || piece.name.toLowerCase().includes(wanted) ||
    piece.skills.some(([tree, points]) => points > 0 && names.get(tree)?.toLowerCase().includes(wanted))))
    .sort((a, b) => (sort === "name" ? a.name.localeCompare(b.name) : sort === "rarity" ? b.rarity - a.rarity || b.defense - a.defense : b.defense - a.defense));
  return (
    <>
      <div className="flex gap-px py-2" role="group" aria-label={texts.partOfTheBody}>
        {PART_ORDER.map((name) => (
          <button key={name} type="button" className="choice grid flex-1 place-items-center px-0" aria-pressed={name === part} aria-label={PARTS[name]} title={PARTS[name]} onClick={() => onPart(name)}><Icon name={name} /></button>
        ))}
      </div>
      <div className="flex gap-2 pb-2">
        <Find label={fillIn(texts.findAPieceForThe, { parts: PARTS[part].toLowerCase() })} value={text} onChange={setText} placeholder={texts.nameOrSkill} />
        <Pick label={texts.sortBy} className="w-36 shrink-0" value={sort} onChange={(key) => setSort(key as keyof typeof SORTS)} options={Object.entries(SORTS).map(([value, label]) => ({ value, label }))} />
      </div>
      <RarityFilter of={here.map((piece) => piece.rarity)} value={rarity} onChange={setRarity} />
      <ul ref={list} className={`${LIST} relative`}>
        {found.map((piece) => {
          const more = piece.defense - (worn?.defense ?? 0);
          return (
            <li key={piece.id} data-worn={piece.id === worn?.id || undefined} className="border-b border-weave-light">
              <div className="flex"><button type="button" className="row min-h-16" aria-pressed={piece.id === worn?.id} onClick={() => (piece.id === worn?.id ? setOpen(open === piece.id ? null : piece.id) : onChoose(piece))} {...(open !== piece.id && hint(() => <PiecesHint name={piece.name} pieces={[piece]} trees={trees} items={items} />))}>
                <GearPicture src={lookOf(piece, gender)} icon={part} rarity={piece.rarity} size={52} />
                <span className="min-w-0 flex-1 leading-tight">
                  <strong className="flex flex-wrap items-center gap-x-2">{piece.name}<RarityMark rarity={piece.rarity} /></strong>
                  <span className="numbers flex flex-wrap gap-x-3 text-base text-dust">
                    {piece.skills.map(([tree, points]) => <span key={tree} className={points < 0 ? "text-most" : ""}>{names.get(tree)} {signed(points)}</span>)}
                  </span>
                  <span className="numbers flex flex-wrap gap-x-3 text-base"><Resistances of={piece.resistance} /></span>
                </span>
                <span className="numbers text-right leading-tight">
                  <strong className="block text-xl">{piece.defense}</strong>
                  {worn && more !== 0 && <span className={`text-base ${more > 0 ? "text-jade" : "text-most"}`}>{signed(more)}</span>}
                </span>
              </button>
              <button type="button" className="tool h-auto!" aria-expanded={open === piece.id} aria-controls={`needs-${piece.id}`} aria-label={fillIn(texts.materialsOfName, { name: piece.name })} onClick={() => setOpen(open === piece.id ? null : piece.id)}><Icon name="next" className={`size-5 transition-transform ${open === piece.id ? "-rotate-90" : "rotate-90"}`} /></button></div>
              {open === piece.id && <PieceNeeds piece={piece} gender={gender} items={items} />}
            </li>
          );
        })}
      </ul>
      {!found.length && <p className="p-3">{texts.nothingFitsTryAnotherWord}</p>}
    </>
  );
}

interface SetProps {
  sets: ArmorSet[];
  byId: Map<number, Piece>;
  trees: Tree[];
  items: Items;
  hunter: Hunter;
  gender: Gender;
  outfit: Outfit;
  onChoose: (outfit: Outfit) => void;
  /** To mix pieces of all sets for a skill. */
  onMix: (skill: Wish) => void;
}

/** Hunters who wear each whole set. One is tried on with a touch, and found by its name or a skill it gives. */
export function SetPicker({ sets, byId, trees, items, hunter, gender, outfit, onChoose, onMix }: SetProps) {
  const [text, setText] = useState("");
  const [sort, setSort] = useState<keyof typeof SET_SORTS>("game");
  const [rarity, setRarity] = useState<number | null>(null);
  const wanted = useDeferredValue(text).trim().toLowerCase();
  const all = useMemo(() => sets.flatMap((set) => {
    if (set.hunter !== "both" && set.hunter !== hunter) return [];
    const pieces = set.pieces.flatMap((id) => byId.get(id) ?? []).filter((piece) => fits(piece, hunter, gender));
    if (pieces.length < 2) return [];
    const wear: Outfit = Object.fromEntries(pieces.map((piece) => [piece.part, piece]));
    const totals = addUp(wear, trees);
    return [{ set, pieces, wear, totals, rarity: rarityOf(pieces), stage: stageOfAll(pieces), skills: totals.trees.filter((t) => t.skill && t.good).map((t) => t.skill!) }];
  }), [sets, byId, trees, hunter, gender]);
  const found = all.filter(({ set, skills, rarity: r }) => (!rarity || r === rarity) && [set.name, ...skills].some((name) => name.toLowerCase().includes(wanted)));
  const mixes = wanted.length > 1 ? goodSkills(trees).filter((s) => `${s.name} ${s.of ?? ""}`.toLowerCase().includes(wanted))
    .sort((a, b) => Number(b.name.toLowerCase().includes(wanted)) - Number(a.name.toLowerCase().includes(wanted))).slice(0, MIXES) : [];
  if (sort !== "game") found.sort((a, b) => (sort === "rarity" ? b.rarity - a.rarity : 0) || b.totals.defense - a.totals.defense);
  return (
    <>
      <div className="flex gap-2 py-2">
        <Find label={texts.findASetByIts} value={text} onChange={setText} placeholder={texts.nameOrSkill} />
        <Pick label={texts.sortBy} className="w-40 shrink-0" value={sort} onChange={(key) => setSort(key as keyof typeof SET_SORTS)} options={Object.entries(SET_SORTS).map(([value, label]) => ({ value, label }))} />
      </div>
      <RarityFilter of={all.map((one) => one.rarity)} value={rarity} onChange={setRarity} />
      <p className="sr-only" role="status">{countOf(texts.nSets, found.length)}</p>
      {mixes.length > 0 && (
        <div className="scroll-row mb-2 items-center gap-1" role="group" aria-label={texts.mixSetsForASkill}>
          <span className="shrink-0 text-note">{texts.mixSetsFor}</span>
          {mixes.map((s) => <button key={skillKey(s)} type="button" className="choice m-0! shrink-0" onClick={() => onMix(s)}>{s.name}</button>)}
        </div>
      )}
      <ul className={`${LIST} grid grid-cols-2 content-start gap-2 pt-1 xs:grid-cols-3`}>
        {found.map(({ set, pieces, wear, totals, rarity, stage, skills }) => (
          <li key={set.id} className={`rarity-${rarity} [contain-intrinsic-size:auto_19rem] [content-visibility:auto]`}>
            <button type="button" aria-pressed={pieces.every((piece) => outfit[piece.part]?.id === piece.id)} onClick={() => onChoose(wear)} {...hint(() => <PiecesHint name={set.name} pieces={pieces} trees={trees} items={items} />)}
              className="suit">
              <span className="suit-stage">
                <img src={asset(setPicture(set.slug, gender))} alt="" width={220} height={360} loading="lazy" />
                <RarityMark rarity={rarity} className="absolute top-0 left-0" />
                {pieces.length < 5 && <span className="absolute top-0 right-0 bg-[#1d110acc] px-1.5 text-base">{countOf(texts.nPieces, pieces.length)}</span>}
              </span>
              <span className="suit-text">
                <strong className="block text-lg leading-tight">{set.name}</strong>
                <span className="numbers block text-base"><strong className="text-note">{totals.defense}</strong> <span className="text-dust">{texts.defense}</span></span>
                <span className="suit-stats numbers"><Resistances of={totals.resistance} /></span>
                <span className="block text-base text-jade">{skills.slice(0, 2).join(", ")}{skills.length > 2 && fillIn(texts.andNMore, { n: skills.length - 2 })}</span>
                <span className="block text-base text-dust">{stage === null ? texts.notFromTheSmith : STAGES[stage]}</span>
              </span>
            </button>
          </li>
        ))}
      </ul>
      {!found.length && <p className="p-3">{fillIn(texts.noWholeSetMoreHas, { more: rarity && fillIn(texts.ofRarityRarity, { rarity }), text, more2: mixes.length > 0 && texts.mixOneAbove })}</p>}
    </>
  );
}

interface FoundProps {
  found: Found;
  wishes: Wish[];
  owned: number[];
  trees: Tree[];
  items: Items;
  gender: Gender;
  onChoose: (outfit: Outfit) => void;
}

const AT_ONCE = 30;

/** The ways that a search has found, by where their materials come from. One touch puts a way on, and opens it to swap its pieces. */
export function FoundWays({ found: { ways, options }, owned, ...rest }: FoundProps) {
  const have = new Set(owned);
  const [shown, setShown] = useState(AT_ONCE);
  const [open, setOpen] = useState<string | null>(null);
  return (
    <div className={LIST}>
      {[...Map.groupBy(ways.slice(0, shown), (way) => way.stage)].map(([stage, same]) => (
        <section key={stage} aria-label={STAGES[stage]}>
          <h3 className="bar-title sticky top-0 z-1 text-base">{stage === 0 && owned.length ? texts.whatYouOwnAndVillage : STAGES[stage]}</h3>
          <ul>{same.map((way) => <FoundWay key={way.key} way={way} options={options} have={have} open={open === way.key} onOpen={(on) => setOpen(on ? way.key : null)} {...rest} />)}</ul>
        </section>
      ))}
      {shown < ways.length && <button type="button" className="button my-2 w-full" onClick={() => setShown(shown + 2 * AT_ONCE)}>{fillIn(texts.showMoreOfN, { n: number(ways.length) })}</button>}
    </div>
  );
}

function FoundWay({ way, options, wishes, have, trees, items, gender, open, onOpen, onChoose }: Omit<FoundProps, "found" | "owned"> & { way: Way; options: Found["options"]; have: Set<number>; open: boolean; onOpen: (open: boolean) => void }) {
  const [outfit, setOutfit] = useState(way.outfit);
  const torso = trees.find((tree) => tree.slug === TORSO_INC)!.id;
  const pieces = PART_ORDER.flatMap((part) => outfit[part] ?? []);
  const points = (piece: Piece) => pointsFor(piece, outfit.chest, wishes, torso).map(signed).join(" / ");
  const free = PART_ORDER.filter((part) => !outfit[part]).map((part) => PARTS[part]);
  const mine = pieces.filter((piece) => have.has(piece.id)).length;
  const wanted = wishes.map(({ tree }) => trees.find((t) => t.id === tree)!.name).join(" or ");

  function swap(piece: Piece) {
    const next = { ...outfit, [piece.part]: piece };
    setOutfit(next);
    onChoose(next);
  }

  return (
    <li className="border-b border-weave-light">
      <button type="button" className="row min-h-20 py-1.5" aria-expanded={open} onClick={() => { onOpen(!open); if (!open) onChoose(outfit); }}
        {...(!open && hint(() => <PiecesHint name="What it needs" pieces={mine < pieces.length ? pieces.filter((piece) => !have.has(piece.id)) : pieces} trees={trees} items={items} />))}>
        <span className="min-w-0 flex-1 leading-tight">
          <span className="my-1 flex gap-1">
            {PART_ORDER.map((part) => {
              const piece = outfit[part];
              return piece ? <GearPicture key={part} src={lookOf(piece, gender)} icon={part} rarity={piece.rarity} size={40} />
                : <span key={part} className="any-piece" title={fillIn(texts.partsAnyPiece, { parts: PARTS[part] })}>{texts.any}</span>;
            })}
          </span>
          <span className="numbers block text-base">{pieces.map((piece) => `${piece.name} ${points(piece)}`).join(", ")}</span>
        </span>
        <span className="numbers text-right leading-tight">
          <strong className="block text-2xl text-note">{pieces.length}</strong><span className="block text-base text-dust">{pieces.length === 1 ? texts.piece : texts.pieces}</span>
          {mine > 0 && <span className="block text-base whitespace-nowrap text-jade">{fillIn(texts.mineOwned, { mine })}</span>}
        </span>
      </button>
      {open && (
        <div className="grid gap-1.5 px-2 pb-3">
          {pieces.map(({ part }) => ({ part, all: options(way, outfit, part) })).map(({ part, all }) => (
            <Pick key={part} label={fillIn(texts.partsPiecesThatMore, { parts: PARTS[part], pieces: countOf(texts.nPieces, all.length), more: all.length === 1 ? "fits" : "fit" })} className="w-full" value={String(outfit[part]!.id)} onChange={(id) => swap(all.find((piece) => piece.id === Number(id))!)}
              options={all.map((piece) => ({ value: String(piece.id), label: piece.name, mark: <RarityMark rarity={piece.rarity} />, note: `${points(piece)}, ${have.has(piece.id) ? texts.youOwnIt : fillIn(texts.defenseDefense, { defense: piece.defense })}` }))} />
          ))}
          {free.length > 0 && <p className="text-base text-dust">{fillIn(texts.freeAnyPieceAsLong, { free: free.join(", "), wanted })}</p>}
        </div>
      )}
    </li>
  );
}
